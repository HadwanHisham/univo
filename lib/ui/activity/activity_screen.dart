import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../core/time_ago.dart';
import '../../data/models/activity.dart';
import '../../data/models/session.dart';
import '../../data/repositories/activity_repository.dart';
import '../post/post_screen.dart';
import '../widgets/line_icons.dart';
import '../widgets/motion.dart';
import '../widgets/nickname_avatar.dart';
import '../widgets/states.dart';

/// Your inbox: replies, best answers and likes on your posts. Opening it
/// marks everything as read; what was new stays highlighted until you leave.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const ActivityScreen()));

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late final _uid = context.read<Session>().uid;
  late final _items = ActivityRepository.instance.items(_uid);

  /// What was unread when the screen opened, so it stays highlighted.
  Set<String>? _newIds;

  void _markRead(List<ActivityItem> items) {
    if (_newIds != null) return;
    _newIds = {
      for (final i in items)
        if (!i.read) i.id
    };
    if (_newIds!.isEmpty) return;
    ActivityRepository.instance
        .markAllRead(_uid, _newIds!)
        .catchError((_) {}); // the dots just stay until next time
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: StreamBuilder<List<ActivityItem>>(
        stream: _items,
        builder: (context, snapshot) {
          if (snapshot.hasError) return ErrorState(snapshot.error);
          if (!snapshot.hasData) return const LoadingState();
          final items = snapshot.data!;
          _markRead(items);
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'No activity yet',
              message: 'When someone replies to you, likes your post or picks '
                  'your answer, it shows here.',
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: items.length,
            itemBuilder: (context, i) => AppearOnce(
              key: ValueKey(items[i].id),
              id: 'activity_${items[i].id}',
              index: i,
              child: _ActivityTile(
                item: items[i],
                isNew: _newIds?.contains(items[i].id) ?? false,
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.item, required this.isNew});

  final ActivityItem item;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Widget badge, Color badgeColor) = switch (item.type) {
      ActivityType.like => (
          const LineIcon(LineGlyph.heart,
              size: 13, filled: true, color: Colors.white),
          Brand.like
        ),
      ActivityType.best => (
          const Icon(Icons.check_rounded, size: 14, color: Colors.white),
          Colors.green.shade600
        ),
      _ => (
          const LineIcon(LineGlyph.bubble, size: 13, color: Colors.white),
          scheme.primary
        ),
    };

    return Material(
      color: isNew
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : Colors.transparent,
      child: InkWell(
        onTap: () => PostScreen.open(context, item.postId),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 48,
                height: 46,
                child: Stack(
                  children: [
                    NicknameAvatar(item.actorName, size: 42),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 22,
                        height: 22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: badgeColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: Theme.of(context).scaffoldBackgroundColor,
                              width: 2),
                        ),
                        child: badge,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(
                          text: item.actorName,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        TextSpan(text: ' ${item.action}'),
                        TextSpan(
                          text: '  ${timeAgo(item.createdAt)}',
                          style: TextStyle(
                              color: scheme.onSurfaceVariant, fontSize: 13),
                        ),
                      ]),
                      style: const TextStyle(fontSize: 15, height: 1.35),
                    ),
                    if (item.snippet.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.type == ActivityType.like
                            ? item.snippet
                            : '“${item.snippet}”',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, height: 1.35),
                      ),
                    ],
                  ],
                ),
              ),
              if (isNew)
                Padding(
                  padding: const EdgeInsets.only(left: 8, top: 6),
                  child:
                      CircleAvatar(radius: 4, backgroundColor: scheme.primary),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bell in the top bar, with a count of unread activity.
class ActivityBell extends StatefulWidget {
  const ActivityBell({super.key});

  @override
  State<ActivityBell> createState() => _ActivityBellState();
}

class _ActivityBellState extends State<ActivityBell> {
  late final _unread =
      ActivityRepository.instance.unreadCount(context.read<Session>().uid);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<int>(
      stream: _unread,
      builder: (context, snapshot) {
        final unread = snapshot.data ?? 0;
        return IconButton(
          tooltip: unread == 0 ? 'Activity' : 'Activity, $unread new',
          onPressed: () => ActivityScreen.open(context),
          icon: PopOnActivate(
            active: unread > 0,
            child: Badge(
              isLabelVisible: unread > 0,
              backgroundColor: Brand.like,
              label: Text(unread > 9 ? '9+' : '$unread'),
              child: const LineIcon(LineGlyph.bell, size: 25),
            ),
          ),
        );
      },
    );
  }
}
