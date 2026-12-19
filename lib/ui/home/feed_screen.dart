import 'package:flutter/material.dart';

import '../../core/topics.dart';
import '../../data/models/post.dart';
import '../../data/repositories/post_repository.dart';
import '../widgets/post_list.dart';
import '../widgets/motion.dart';
import '../widgets/states.dart';
import '../widgets/univo_logo.dart';

/// Home: every approved post, filterable by topic, sorted by latest or top.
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
        title: const UnivoWordmark(size: 26),
        actions: [
          PopupMenuButton<FeedSort>(
            tooltip: 'Sort',
            initialValue: _sort,
            icon: const Icon(Icons.tune_rounded),
            onSelected: (sort) => _update(sort: sort),
            itemBuilder: (_) => const [
              PopupMenuItem(value: FeedSort.latest, child: Text('Latest')),
              PopupMenuItem(value: FeedSort.top, child: Text('Most liked')),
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
                return PostListView(
                  posts: snapshot.data!,
                  empty: EmptyState(
                    icon: Icons.forum_outlined,
                    title: _topic == null
                        ? 'Nothing here yet'
                        : 'No ${Topics.byId(_topic!).label} posts yet',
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
