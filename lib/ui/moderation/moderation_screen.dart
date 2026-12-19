import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/time_ago.dart';
import '../../data/models/post.dart';
import '../../data/models/report.dart';
import '../../data/models/session.dart';
import '../../data/repositories/moderation_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../widgets/nickname_avatar.dart';
import '../widgets/post_tile.dart';
import '../widgets/states.dart';

/// Admins only: review photo posts, handle reports, manage the moderator team.
class ModerationScreen extends StatelessWidget {
  const ModerationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Moderation'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Review'),
              Tab(text: 'Reports'),
              Tab(text: 'Team')
            ],
          ),
        ),
        body: const TabBarView(
          children: [_ReviewTab(), _ReportsTab(), _TeamTab()],
        ),
      ),
    );
  }
}

class _ReviewTab extends StatefulWidget {
  const _ReviewTab();

  @override
  State<_ReviewTab> createState() => _ReviewTabState();
}

class _ReviewTabState extends State<_ReviewTab> {
  late final _pending = ModerationRepository.instance.pendingPosts();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Post>>(
      stream: _pending,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorState(snapshot.error);
        if (!snapshot.hasData) return const LoadingState();
        final posts = snapshot.data!;
        if (posts.isEmpty) {
          return const EmptyState(
            icon: Icons.task_alt_rounded,
            title: 'All caught up',
            message: 'New posts with photos will wait here for review.',
          );
        }
        return ListView.separated(
          itemCount: posts.length,
          separatorBuilder: (_, __) => const Divider(thickness: 6),
          itemBuilder: (context, i) {
            final post = posts[i];
            return Column(
              children: [
                PostTile(post: post, inThread: true),
                _DecisionRow(
                  approveLabel: 'Approve',
                  rejectLabel: 'Reject',
                  onApprove: () => ModerationRepository.instance
                      .setStatus(post.id, PostStatus.approved),
                  onReject: () => PostRepository.instance.delete(post.id),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ReportsTab extends StatefulWidget {
  const _ReportsTab();

  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  late final _reports = ModerationRepository.instance.openReports();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Report>>(
      stream: _reports,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorState(snapshot.error);
        if (!snapshot.hasData) return const LoadingState();
        // One card per reported post, listing every reason it was reported for.
        final byPost = <String, List<Report>>{};
        for (final report in snapshot.data!) {
          byPost.putIfAbsent(report.postId, () => []).add(report);
        }
        if (byPost.isEmpty) {
          return const EmptyState(
            icon: Icons.verified_user_outlined,
            title: 'No open reports',
            message: 'Reported posts will show here.',
          );
        }
        final entries = byPost.entries.toList();
        return ListView.separated(
          itemCount: entries.length,
          separatorBuilder: (_, __) => const Divider(thickness: 6),
          itemBuilder: (context, i) => _ReportedPost(
            key: ValueKey(entries[i].key),
            postId: entries[i].key,
            reports: entries[i].value,
          ),
        );
      },
    );
  }
}

class _ReportedPost extends StatefulWidget {
  const _ReportedPost({super.key, required this.postId, required this.reports});
  final String postId;
  final List<Report> reports;

  @override
  State<_ReportedPost> createState() => _ReportedPostState();
}

class _ReportedPostState extends State<_ReportedPost> {
  late final _post = PostRepository.instance.watch(widget.postId);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final reasons = <ReportReason, int>{};
    for (final r in widget.reports) {
      reasons[r.reason] = (reasons[r.reason] ?? 0) + 1;
    }
    final latest = widget.reports
        .map((r) => r.createdAt)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return StreamBuilder<Post?>(
      stream: _post,
      builder: (context, snapshot) {
        final post = snapshot.data;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(Icons.flag_rounded, size: 18, color: scheme.error),
                  for (final entry in reasons.entries)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      label: Text(entry.value > 1
                          ? '${entry.key.label} ×${entry.value}'
                          : entry.key.label),
                    ),
                  Text('· ${timeAgo(latest)}',
                      style: TextStyle(color: scheme.onSurfaceVariant)),
                ],
              ),
            ),
            if (post == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  snapshot.connectionState == ConnectionState.waiting
                      ? 'Loading post…'
                      : 'The post was already deleted.',
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              )
            else
              PostTile(post: post, inThread: true),
            _DecisionRow(
              approveLabel: 'Keep post',
              rejectLabel: 'Hide post',
              onApprove: () =>
                  ModerationRepository.instance.dismissReports(widget.postId),
              onReject: post == null
                  ? null
                  : () => ModerationRepository.instance
                      .removeReportedPost(widget.postId),
            ),
          ],
        );
      },
    );
  }
}

class _DecisionRow extends StatelessWidget {
  const _DecisionRow({
    required this.approveLabel,
    required this.rejectLabel,
    required this.onApprove,
    required this.onReject,
  });

  final String approveLabel;
  final String rejectLabel;
  final Future<void> Function() onApprove;
  final Future<void> Function()? onReject;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: onReject == null
                  ? null
                  : () => runGuarded(context, onReject!),
              child: Text(rejectLabel),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              onPressed: () => runGuarded(context, onApprove),
              child: Text(approveLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeamTab extends StatefulWidget {
  const _TeamTab();

  @override
  State<_TeamTab> createState() => _TeamTabState();
}

class _TeamTabState extends State<_TeamTab> {
  final _users = UserRepository.instance;
  late final _admins = _users.admins();
  final _nickname = TextEditingController();

  @override
  void dispose() {
    _nickname.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = _nickname.text.trim();
    if (name.isEmpty) return;
    final uid = await _users.findUidByNickname(name);
    if (!mounted) return;
    if (uid == null) {
      showSnack(context, 'No one is called "$name". Check the exact nickname.');
      return;
    }
    final ok = await runGuarded(context, () => _users.setAdmin(uid, true));
    if (ok && mounted) {
      _nickname.clear();
      showSnack(context, '$name is now a moderator.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<Session>().uid;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Moderators review photo posts and reports. Add someone by their '
          'exact nickname (they can find it on their Profile page).',
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _nickname,
                textCapitalization: TextCapitalization.words,
                decoration:
                    const InputDecoration(hintText: 'e.g. Quiet Owl 27'),
                onSubmitted: (_) => _add(),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(onPressed: _add, child: const Text('Add')),
          ],
        ),
        const SizedBox(height: 20),
        StreamBuilder(
          stream: _admins,
          builder: (context, snapshot) {
            if (snapshot.hasError) return ErrorState(snapshot.error);
            if (!snapshot.hasData) return const LoadingState();
            return Column(
              children: [
                for (final admin in snapshot.data!)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: NicknameAvatar(admin.nickname),
                    title: Text(
                        admin.nickname + (admin.uid == me ? '  (you)' : '')),
                    trailing: admin.uid == me
                        ? null
                        : TextButton(
                            onPressed: () => runGuarded(context,
                                () => _users.setAdmin(admin.uid, false)),
                            child: const Text('Remove'),
                          ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
