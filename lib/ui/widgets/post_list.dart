import 'dart:async';

import 'package:flutter/material.dart';

import '../../data/models/post.dart';
import 'motion.dart';
import 'post_tile.dart';
import 'states.dart';

/// A live list of posts with loading, error and empty states. Pull down to
/// refresh: the query is opened again and the spinner stays until fresh
/// results arrive.
class PostStreamList extends StatefulWidget {
  const PostStreamList({
    super.key,
    required this.load,
    required this.empty,
    this.header,
  });

  /// Opens the live query (called again on refresh).
  final Stream<List<Post>> Function() load;
  final Widget empty;
  final Widget? header;

  @override
  State<PostStreamList> createState() => _PostStreamListState();
}

class _PostStreamListState extends State<PostStreamList> {
  late Stream<List<Post>> _stream = widget.load();
  Completer<void>? _refreshing;

  Future<void> _refresh() async {
    final done = Completer<void>();
    setState(() {
      _refreshing = done;
      _stream = widget.load();
    });
    await Future.wait([
      // Long enough to see the spinner, short enough not to annoy.
      Future<void>.delayed(const Duration(milliseconds: 600)),
      done.future.timeout(const Duration(seconds: 10), onTimeout: () {}),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Post>>(
      stream: _stream,
      builder: (context, snapshot) {
        // Fresh results (or an error) from the new query end the refresh.
        if (snapshot.connectionState == ConnectionState.active ||
            snapshot.hasError) {
          final done = _refreshing;
          if (done != null && !done.isCompleted) done.complete();
        }
        if (!snapshot.hasData && !snapshot.hasError) {
          return const PostSkeletonList();
        }
        return RefreshIndicator(
          onRefresh: _refresh,
          child: snapshot.hasError && !snapshot.hasData
              ? CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverFillRemaining(
                        hasScrollBody: false,
                        child: ErrorState(snapshot.error)),
                  ],
                )
              : PostListView(
                  posts: snapshot.data!,
                  empty: widget.empty,
                  header: widget.header,
                ),
        );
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
      // Still scrollable (so pull gestures work), with the message centred
      // in whatever space is left.
      return CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (header != null) SliverToBoxAdapter(child: header),
            SliverFillRemaining(hasScrollBody: false, child: empty),
          ]);
    }
    return ListView.separated(
      // Scrollable even when short, so pull-to-refresh always works.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: posts.length + extra,
      separatorBuilder: (_, i) =>
          i < extra ? const SizedBox.shrink() : const Divider(),
      itemBuilder: (_, i) => i < extra
          ? header!
          : AppearOnce(
              key: ValueKey(posts[i - extra].id),
              id: posts[i - extra].id,
              index: i - extra,
              child: PostTile(post: posts[i - extra]),
            ),
    );
  }
}
