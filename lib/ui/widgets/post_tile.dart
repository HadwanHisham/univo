import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/post_image.dart';
import '../../core/time_ago.dart';
import '../../core/topics.dart';
import '../../data/models/post.dart';
import '../../data/models/session.dart';
import '../../data/repositories/post_repository.dart';
import '../../data/repositories/user_repository.dart';
import '../post/full_image_screen.dart';
import '../post/post_menu.dart';
import '../post/post_screen.dart';
import '../search/place_screen.dart';
import 'line_icons.dart';
import 'motion.dart';
import 'nickname_avatar.dart';
import 'poll_view.dart';
import 'states.dart';

/// One post in a Threads-style list: avatar, nickname, text, photo, actions.
class PostTile extends StatelessWidget {
  const PostTile({super.key, required this.post, this.inThread = false});

  final Post post;

  /// True at the top of the thread screen: no tap-through, larger text.
  final bool inThread;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tile = InkWell(
      onTap: inThread ? null : () => PostScreen.open(context, post.id),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NicknameAvatar(post.authorName, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(post: post),
                  if (post.text.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Text(
                        post.text,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: inThread ? 17 : 15.5,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                  if (post.image != null) ...[
                    const SizedBox(height: 10),
                    _Photo(post: post, doubleTapToLike: !inThread),
                  ],
                  if (post.hasPoll) ...[
                    const SizedBox(height: 10),
                    PollView(post: post),
                  ],
                  _Badges(post: post),
                  _Actions(post: post),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    // In the thread, double-tap anywhere on the post to like it. In lists a
    // single tap opens the thread, so there only the photo takes double-taps.
    if (!inThread) return tile;
    return DoubleTapHeart(
      onDoubleTap: post.isApproved ? () => _setLike(context, post, true) : null,
      child: tile,
    );
  }
}

/// Likes or unlikes [post] for the signed-in user, with a light tap feel.
void _setLike(BuildContext context, Post post, bool like) {
  final session = context.read<Session>();
  final uid = session.uid;
  if (!post.isApproved || post.isLikedBy(uid) == like) return;
  HapticFeedback.lightImpact();
  runGuarded(
    context,
    () => PostRepository.instance
        .setLiked(post, uid: uid, nickname: session.nickname, liked: like),
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final session = context.watch<Session>();
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13.5);
    final topic = Topics.byId(post.topic);
    final place = post.placeTag;
    final tagStyle = TextStyle(
      color: scheme.primary,
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      post.authorName,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                  ),
                  if (post.isAuthor(session.uid)) Text('  you', style: muted),
                  Text('  ·  ${timeAgo(post.createdAt)}', style: muted),
                ],
              ),
            ),
            PostMenuButton(post: post),
          ],
        ),
        Row(
          children: [
            Icon(topic.icon, size: 14, color: scheme.primary),
            const SizedBox(width: 4),
            Text(topic.label, style: tagStyle),
            if (place != null)
              Flexible(
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => PlaceScreen.open(context, place),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('  ·  ', style: muted),
                        Icon(Icons.place_outlined,
                            size: 14, color: scheme.secondary),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            place.short,
                            overflow: TextOverflow.ellipsis,
                            style: tagStyle.copyWith(color: scheme.secondary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Photo extends StatelessWidget {
  const _Photo({required this.post, required this.doubleTapToLike});
  final Post post;
  final bool doubleTapToLike;

  @override
  Widget build(BuildContext context) {
    final source = post.image!;
    final photo = ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 380),
        child: PostImage(source, fit: BoxFit.cover, width: double.infinity),
      ),
    );
    void open() => FullImageScreen.open(context, source);
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: doubleTapToLike && post.isApproved
          ? DoubleTapHeart(
              onTap: open,
              onDoubleTap: () => _setLike(context, post, true),
              child: photo,
            )
          : GestureDetector(onTap: open, child: photo),
    );
  }
}

/// Status labels: answered question, waiting for review, hidden.
class _Badges extends StatelessWidget {
  const _Badges({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final mine = post.isAuthor(context.watch<Session>().uid);
    final (IconData, String, Color)? badge = switch (post) {
      Post(isPending: true) => (
          Icons.schedule_rounded,
          mine
              ? 'Waiting for a moderator. Only you can see it for now.'
              : 'Waiting for review',
          scheme.tertiary
        ),
      Post(isRemoved: true) => (
          Icons.visibility_off_outlined,
          'Hidden by a moderator',
          scheme.error
        ),
      Post(isQuestion: true, bestReplyId: final String _) => (
          Icons.check_circle_rounded,
          'Answered',
          scheme.primary
        ),
      _ => null,
    };
    if (badge == null) return const SizedBox(height: 4);
    final (icon, label, color) = badge;
    return Padding(
      padding: const EdgeInsets.only(top: 8, right: 8),
      child: Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label,
                style: TextStyle(
                    color: color, fontSize: 12.5, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.post});
  final Post post;

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final liked = post.isLikedBy(session.uid);
    final saved = session.hasSaved(post.id);
    final canInteract = post.isApproved;

    return Row(
      children: [
        _ActionButton(
          icon: LikeHeart(liked: liked),
          count: post.likeCount,
          tooltip: liked ? 'Unlike' : 'Like',
          onTap: canInteract ? () => _setLike(context, post, !liked) : null,
        ),
        _ActionButton(
          icon: const LineIcon(LineGlyph.bubble),
          count: post.replyCount,
          tooltip: post.isQuestion ? 'Answer' : 'Reply',
          onTap: () => PostScreen.open(context, post.id, focusReply: true),
        ),
        _ActionButton(
          icon: PopOnActivate(
            active: saved,
            child: LineIcon(LineGlyph.bookmark,
                filled: saved,
                color: saved ? Theme.of(context).colorScheme.primary : null),
          ),
          tooltip: saved ? 'Remove from saved' : 'Save',
          onTap: canInteract
              ? () => runGuarded(
                    context,
                    () => UserRepository.instance
                        .setSaved(session.uid, post.id, !saved),
                  )
              : null,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.tooltip,
    this.count,
    this.onTap,
  });

  final Widget icon;
  final String tooltip;
  final int? count;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onTap,
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(0, 8, 18, 8),
          child: Row(
            children: [
              IconTheme.merge(data: IconThemeData(color: muted), child: icon),
              if (count != null) ...[
                const SizedBox(width: 4),
                RollingCount(count!,
                    style: TextStyle(color: muted, fontSize: 13.5)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
