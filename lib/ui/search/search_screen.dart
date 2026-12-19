import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/topics.dart';
import '../../data/models/post.dart';
import '../../data/repositories/post_repository.dart';
import '../post/compose_screen.dart';
import '../widgets/post_list.dart';
import '../widgets/motion.dart';
import '../widgets/states.dart';
import 'place_screen.dart';

/// Search posts by words, or browse a topic.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _query = TextEditingController();
  Future<List<Post>>? _results;
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    super.dispose();
  }

  void _search(String text) {
    _debounce?.cancel();
    // Block body: an arrow body would hand the Future back to setState.
    setState(() {
      _results =
          text.trim().isEmpty ? null : PostRepository.instance.search(text);
    });
  }

  /// Searches as you type, once you pause for a moment.
  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _search(text));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _query,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _search,
              decoration: InputDecoration(
                hintText: 'Search posts',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: ValueListenableBuilder(
                  valueListenable: _query,
                  builder: (context, value, _) => value.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _query.clear();
                            _search('');
                          },
                        ),
                ),
              ),
            ),
          ),
          Expanded(
            child: _results == null ? const _BrowseTopics() : _resultsView(),
          ),
        ],
      ),
    );
  }

  Widget _resultsView() {
    return FutureBuilder<List<Post>>(
      future: _results,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorState(snapshot.error);
        if (snapshot.connectionState != ConnectionState.done) {
          return const PostSkeletonList(count: 3);
        }
        return PostListView(
          posts: snapshot.data!,
          empty: const EmptyState(
            icon: Icons.search_off_rounded,
            title: 'No posts found',
            message: 'Try different or fewer words.',
          ),
        );
      },
    );
  }
}

class _BrowseTopics extends StatelessWidget {
  const _BrowseTopics();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Text('Browse topics',
              style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final topic in Topics.all)
          ListTile(
            leading: CircleAvatar(
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Icon(topic.icon, size: 20),
            ),
            title: Text(topic.label,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => TopicScreen.open(context, topic),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: PlaceChips(
            onSelected: (place) => PlaceScreen.open(context, place),
          ),
        ),
      ],
    );
  }
}

/// All posts in one topic, with a shortcut to post there.
class TopicScreen extends StatefulWidget {
  const TopicScreen({super.key, required this.topic});
  final Topic topic;

  static Future<void> open(BuildContext context, Topic topic) =>
      Navigator.of(context)
          .push(MaterialPageRoute(builder: (_) => TopicScreen(topic: topic)));

  @override
  State<TopicScreen> createState() => _TopicScreenState();
}

class _TopicScreenState extends State<TopicScreen> {
  late final _posts = PostRepository.instance.feed(topic: widget.topic.id);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.topic.label)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => ComposeScreen.open(context, topic: widget.topic.id),
        icon: const Icon(Icons.edit_outlined),
        label: Text(widget.topic.isQuestion ? 'Ask' : 'Post'),
      ),
      body: PostStreamList(
        stream: _posts,
        empty: EmptyState(
          icon: widget.topic.icon,
          title: 'No posts yet',
          message: widget.topic.hint,
        ),
      ),
    );
  }
}
