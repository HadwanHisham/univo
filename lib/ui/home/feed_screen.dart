import 'package:flutter/material.dart';

import '../../core/topics.dart';
import '../../data/repositories/post_repository.dart';
import '../activity/activity_screen.dart';
import '../widgets/post_list.dart';
import '../widgets/states.dart';
import '../widgets/univo_logo.dart';

/// Home: every approved post, filterable by topic; sorted by latest, hot
/// this week, or most liked. Pull down to refresh. The bell (top right)
/// opens your Activity.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String? _topic;
  FeedSort _sort = FeedSort.latest;

  @override
  Widget build(BuildContext context) {
    final topic = _topic == null ? null : Topics.byId(_topic!);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const UnivoWordmark(size: 26),
        actions: const [ActivityBell(), SizedBox(width: 4)],
      ),
      body: Column(
        children: [
          _TopicBar(
            selected: _topic,
            onSelected: (id) => setState(() => _topic = id),
          ),
          _SortBar(
            sort: _sort,
            onChanged: (sort) => setState(() => _sort = sort),
          ),
          const Divider(),
          Expanded(
            // A new key per topic and sort starts a fresh live query.
            child: PostStreamList(
              key: ValueKey((_topic, _sort)),
              load: () =>
                  PostRepository.instance.feed(topic: _topic, sort: _sort),
              empty: EmptyState(
                icon: _sort == FeedSort.hot
                    ? Icons.local_fire_department_outlined
                    : Icons.forum_outlined,
                title: _sort == FeedSort.hot
                    ? 'Nothing${topic == null ? '' : ' in ${topic.label}'} this week yet'
                    : topic == null
                        ? 'Nothing here yet'
                        : 'No ${topic.label} posts yet',
                message: 'Be the first to post. Tap + below.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _sortIcon(FeedSort sort) => switch (sort) {
      FeedSort.latest => Icons.schedule_rounded,
      FeedSort.hot => Icons.local_fire_department_outlined,
      FeedSort.top => Icons.favorite_border_rounded,
    };

/// Under the topics: how the feed is sorted, and the sort menu on the right.
/// Tapping anywhere on the row opens the menu.
class _SortBar extends StatelessWidget {
  const _SortBar({required this.sort, required this.onChanged});

  final FeedSort sort;
  final ValueChanged<FeedSort> onChanged;

  static String _describe(FeedSort sort) => switch (sort) {
        FeedSort.latest => 'Latest: newest posts first',
        FeedSort.hot => 'Hot this week: the liveliest posts of the last 7 days',
        FeedSort.top => 'Most liked: recent posts with the most likes',
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopupMenuButton<FeedSort>(
      tooltip: 'Sort',
      initialValue: sort,
      onSelected: onChanged,
      position: PopupMenuPosition.under,
      itemBuilder: (_) => [
        for (final option in FeedSort.values)
          PopupMenuItem(
            value: option,
            child: Row(
              children: [
                Icon(_sortIcon(option), size: 20),
                const SizedBox(width: 12),
                Expanded(child: Text(option.label)),
                if (option == sort) const Icon(Icons.check_rounded, size: 18),
              ],
            ),
          ),
      ],
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 12, 6),
        child: Row(
          children: [
            Icon(_sortIcon(sort), size: 17, color: scheme.primary),
            const SizedBox(width: 6),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                layoutBuilder: (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, if (current != null) current],
                ),
                child: Text(
                  _describe(sort),
                  key: ValueKey(sort),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.tune_rounded, size: 22, color: scheme.onSurface),
          ],
        ),
      ),
    );
  }
}

class _TopicBar extends StatelessWidget {
  const _TopicBar({required this.selected, required this.onSelected});

  final String? selected;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          _chip(context, null, 'All', Icons.auto_awesome_outlined),
          for (final t in Topics.all) _chip(context, t.id, t.label, t.icon),
        ],
      ),
    );
  }

  Widget _chip(BuildContext context, String? id, String label, IconData icon) {
    final isSelected = selected == id;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ChoiceChip(
        avatar: Icon(icon, size: 16),
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => onSelected(id),
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
