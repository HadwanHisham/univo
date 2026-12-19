import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/post.dart';
import '../../data/models/report.dart';
import '../../data/models/session.dart';
import '../../data/repositories/moderation_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../widgets/states.dart';

enum _PostAction { report, delete, hide }

/// The "⋯" button on a post: report it, delete your own, or (moderators) hide it.
class PostMenuButton extends StatelessWidget {
  const PostMenuButton({super.key, required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final mine = post.isAuthor(session.uid);
    return PopupMenuButton<_PostAction>(
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
      tooltip: 'More',
      padding: EdgeInsets.zero,
      // Compact, so the post header stays one tight line.
      style: const ButtonStyle(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity(horizontal: -4, vertical: -4),
      ),
      onSelected: (action) => switch (action) {
        _PostAction.report => showReportSheet(context, post),
        _PostAction.delete => _confirmDelete(context),
        _PostAction.hide => runGuarded(
            context,
            () => ModerationRepository.instance
                .setStatus(post.id, PostStatus.removed),
          ),
      },
      itemBuilder: (_) => [
        if (!mine)
          const PopupMenuItem(
            value: _PostAction.report,
            child: ListTile(
              leading: Icon(Icons.flag_outlined),
              title: Text('Report'),
            ),
          ),
        if (session.isAdmin && !mine && post.isApproved)
          const PopupMenuItem(
            value: _PostAction.hide,
            child: ListTile(
              leading: Icon(Icons.visibility_off_outlined),
              title: Text('Hide post'),
            ),
          ),
        if (mine || session.isAdmin)
          const PopupMenuItem(
            value: _PostAction.delete,
            child: ListTile(
              leading: Icon(Icons.delete_outline_rounded),
              title: Text('Delete'),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this post?'),
        content:
            const Text('It will be removed for everyone, with its replies.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final deleted = await runGuarded(
        context, () => PostRepository.instance.delete(post.id));
    if (deleted && context.mounted) showSnack(context, 'Post deleted');
  }
}

Future<void> showReportSheet(BuildContext context, Post post) async {
  final session = context.read<Session>();
  final reason = await showModalBottomSheet<ReportReason>(
    context: context,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 4),
            child: Text('Why are you reporting this post?',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child:
                Text("Your report is anonymous. A moderator will review it."),
          ),
          for (final r in ReportReason.values)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: Text(r.label),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => Navigator.pop(context, r),
            ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
  if (reason == null || !context.mounted) return;
  final sent = await runGuarded(
    context,
    () => ModerationRepository.instance
        .report(postId: post.id, reporterId: session.uid, reason: reason),
  );
  if (sent && context.mounted) {
    showSnack(context, 'Thanks. A moderator will take a look.');
  }
}
