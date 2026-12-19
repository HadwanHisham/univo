import 'package:flutter/material.dart';

import '../../data/models/post.dart';
import 'post_tile.dart';
import 'states.dart';

/// Builds a scrollable list of posts from a live query, with loading,
/// error and empty states.
class PostStreamList extends StatelessWidget {
  const PostStreamList({
    super.key,
    required this.stream,
    required this.empty,
    this.header,
  });

  final Stream<List<Post>> stream;
  final Widget empty;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Post>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) return ErrorState(snapshot.error);
        if (!snapshot.hasData) return const LoadingState();
        return PostListView(
            posts: snapshot.data!, empty: empty, header: header);
      },
    );
  }
}

class PostListView extends StatelessWidget {
  const PostListView({
    super.key,
    required this.posts,
    required this.empty,
    this.header,
  });

  final List<Post> posts;
  final Widget empty;
  final Widget? header;

  @override
  Widget build(BuildContext context) {
    final extra = header == null ? 0 : 1;
    if (posts.isEmpty) {
      return ListView(children: [if (header != null) header!, empty]);
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: posts.length + extra,
      separatorBuilder: (_, i) =>
          i < extra ? const SizedBox.shrink() : const Divider(),
      itemBuilder: (_, i) => i < extra
          ? header!
          : PostTile(
              key: ValueKey(posts[i - extra].id), post: posts[i - extra]),
    );
  }
}
