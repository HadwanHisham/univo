import '../../core/appearance.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/post.dart';
import '../../data/models/session.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/post_repository.dart';
import '../widgets/nickname_avatar.dart';
import '../widgets/post_list.dart';
import '../widgets/post_tile.dart';
import '../widgets/states.dart';
import '../widgets/univo_logo.dart';

/// Your nickname, your posts (including ones waiting for review) and saved posts.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          actions: [
            PopupMenuButton<String>(
              tooltip: 'Menu',
              icon: const Icon(Icons.menu_rounded),
              onSelected: (value) => switch (value) {
                'appearance' => showAppearanceSheet(context),
                'about' => _showAbout(context),
                _ => _confirmSignOut(context),
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'appearance', child: Text('Appearance')),
                PopupMenuItem(value: 'about', child: Text('About Univo')),
                PopupMenuItem(value: 'signout', child: Text('Sign out')),
              ],
            ),
          ],
        ),
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            session.nickname,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Your random nickname. Nobody can see your '
                            'email or real name.',
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                          if (session.isAdmin) ...[
                            const SizedBox(height: 10),
                            Chip(
                              avatar:
                                  const Icon(Icons.shield_rounded, size: 16),
                              label: const Text('Moderator'),
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    NicknameAvatar(session.nickname, size: 72),
                  ],
                ),
              ),
            ),
            const SliverToBoxAdapter(
              child: TabBar(tabs: [Tab(text: 'Posts'), Tab(text: 'Saved')]),
            ),
          ],
          body: TabBarView(
            children: [
              _MyPosts(uid: session.uid),
              _SavedPosts(ids: session.savedPostIds),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) await AuthRepository.instance.signOut();
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'Univo',
      applicationVersion: '2.0',
      applicationIcon: const UnivoMark(size: 40),
      children: const [
        Text('An anonymous community for IIUM students: confessions, '
            'questions, campus news, cats and everything in between.'),
        SizedBox(height: 12),
        Text('Univo grew out of Beyond Word, our IIUM final year project. '
            'It is a student project, not an official IIUM app.'),
      ],
    );
  }
}

class _MyPosts extends StatefulWidget {
  const _MyPosts({required this.uid});
  final String uid;

  @override
  State<_MyPosts> createState() => _MyPostsState();
}

class _MyPostsState extends State<_MyPosts> {
  @override
  Widget build(BuildContext context) {
    return PostStreamList(
      load: () => PostRepository.instance.byAuthor(widget.uid),
      empty: const EmptyState(
        icon: Icons.edit_note_rounded,
        title: "You haven't posted yet",
        message:
            'Your posts will show here, including ones waiting for review.',
      ),
    );
  }
}

class _SavedPosts extends StatelessWidget {
  const _SavedPosts({required this.ids});
  final List<String> ids;

  @override
  Widget build(BuildContext context) {
    if (ids.isEmpty) {
      return const EmptyState(
        icon: Icons.bookmark_border_rounded,
        title: 'Nothing saved yet',
        message: 'Tap the bookmark on a post to keep it here.',
      );
    }
    final newestFirst = ids.reversed.toList();
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: newestFirst.length,
      itemBuilder: (_, i) =>
          _LivePost(key: ValueKey(newestFirst[i]), postId: newestFirst[i]),
    );
  }
}

/// One saved post, kept live (likes, replies). Hidden if it was removed.
class _LivePost extends StatefulWidget {
  const _LivePost({super.key, required this.postId});
  final String postId;

  @override
  State<_LivePost> createState() => _LivePostState();
}

class _LivePostState extends State<_LivePost> {
  late final _post = PostRepository.instance.watch(widget.postId);

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Post?>(
      stream: _post,
      builder: (context, snapshot) {
        final post = snapshot.data;
        if (post == null || !post.isApproved) return const SizedBox.shrink();
        return Column(children: [PostTile(post: post), const Divider()]);
      },
    );
  }
}
