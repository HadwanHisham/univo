import 'package:flutter/material.dart';

import '../../core/topics.dart';
import '../../data/models/post.dart';
import '../../data/repositories/post_repository.dart';
import '../activity/activity_screen.dart';
import '../widgets/post_list.dart';
import '../widgets/motion.dart';
import '../widgets/states.dart';
import '../widgets/univo_logo.dart';

/// Home: every approved post, filterable by topic; sorted by latest, hot
/// this week, or most liked. The bell opens your Activity.
class FeedScreen extends StatefulWidget {
  const FeedScreen({super.key});

  @override
  State<FeedScreen> createState() => _FeedScreenState();
}

class _FeedScreenState extends State<FeedScreen> {
  String? _topic;
  FeedSort _sort = FeedSort.latest;
  late Stream<List<Post>> _stream = _load();

  Stream<List<Post>> _load() =>
      PostRepository.instance.feed(topic: _topic, sort: _sort);

  void _update({String? topic, FeedSort? sort, bool clearTopic = false}) {
    setState(() {
      if (clearTopic) _topic = null;
      if (topic != null) _topic = topic;
      if (sort != null) _sort = sort;
      _stream = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        leading: const ActivityBell(),
        title: const UnivoWordmark(size: 26),
        actions: [
          PopupMenuButton<FeedSort>(
            tooltip: 'Sort',
            initialValue: _sort,
            icon: const Icon(Icons.tune_rounded),
            onSelected: (sort) => _update(sort: sort),
            itemBuilder: (_) => [
              for (final sort in FeedSort.values)
                PopupMenuItem(
                  value: sort,
                  child: Row(
                    children: [
                      Icon(_sortIcon(sort), size: 20),
                      const SizedBox(width: 12),
                      Expanded(child: Text(sort.label)),
                      if (sort == _sort)
                        const Icon(Icons.check_rounded, size: 18),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          _TopicBar(
            selected: _topic,
            onSelected: (id) =>
                id == null ? _update(clearTopic: true) : _update(topic: id),
          ),
          const Divider(),
          Expanded(
            child: StreamBuilder<List<Post>>(
              stream: _stream,
              builder: (context, snapshot) {
                if (snapshot.hasError) return ErrorState(snapshot.error);
                if (!snapshot.hasData) return const PostSkeletonList();
                final topic = _topic == null ? null : Topics.byId(_topic!);
                return PostListView(
                  posts: snapshot.data!,
                  header: _sort == FeedSort.latest ? null : _SortNote(_sort),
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
                );
              },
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

/// A line above the list saying how it is sorted, when not by latest.
class _SortNote extends StatelessWidget {
  const _SortNote(this.sort);
  final FeedSort sort;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = switch (sort) {
      FeedSort.hot => 'Hot this week: the liveliest posts of the last 7 days',
      _ => 'Most liked recent posts',
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      child: Row(
        children: [
          Icon(_sortIcon(sort), size: 17, color: scheme.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text,
                style: TextStyle(
                    color: scheme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ],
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
