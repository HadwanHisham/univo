import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/time_ago.dart';
import '../../data/models/post.dart';
import '../../data/models/reply.dart';
import '../../data/models/session.dart';
import '../../data/repositories/post_repository.dart';
import '../widgets/nickname_avatar.dart';
import '../widgets/post_tile.dart';
import '../widgets/motion.dart';
import '../widgets/states.dart';

/// A post with its replies. Anyone can reply to a reply (one level deep).
/// For Q&A posts, replies are answers and the asker can mark one as the best
/// answer, which is pinned to the top.
class PostScreen extends StatefulWidget {
  const PostScreen({super.key, required this.postId, this.focusReply = false});

  final String postId;
  final bool focusReply;

  static Future<void> open(BuildContext context, String postId,
          {bool focusReply = false}) =>
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => PostScreen(postId: postId, focusReply: focusReply),
      ));

  @override
  State<PostScreen> createState() => _PostScreenState();
}

class _PostScreenState extends State<PostScreen> {
  final _repo = PostRepository.instance;
  late final _post = _repo.watch(widget.postId);
  late final _replies = _repo.replies(widget.postId);
  final _replyFocus = FocusNode();

  /// The reply being answered, or null when replying to the post itself.
  Reply? _replyTo;

  void _startReply(Reply reply) {
    setState(() => _replyTo = reply);
    _replyFocus.requestFocus();
  }

  @override
  void initState() {
    super.initState();
    if (widget.focusReply) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _replyFocus.requestFocus());
    }
  }

  @override
  void dispose() {
    _replyFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Post?>(
      stream: _post,
      builder: (context, snapshot) {
        final post = snapshot.data;
        final Widget body;
        if (snapshot.hasError) {
          body = ErrorState(snapshot.error);
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          body = const PostSkeletonList(count: 1);
        } else if (post == null) {
          body = const EmptyState(
            icon: Icons.delete_sweep_outlined,
            title: 'This post is no longer available',
          );
        } else {
          body = Column(
            children: [
              Expanded(child: _thread(post)),
              _ReplyBar(
                post: post,
                focusNode: _replyFocus,
                replyTo: _replyTo,
                onReplyDone: () => setState(() => _replyTo = null),
              ),
            ],
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(post?.isQuestion == true ? 'Question' : 'Thread'),
          ),
          body: body,
        );
      },
    );
  }

  Widget _thread(Post post) {
    return StreamBuilder<List<Reply>>(
      stream: _replies,
      builder: (context, snapshot) {
        final replies = snapshot.data ?? const <Reply>[];
        final threads = buildThreads(replies, bestReplyId: post.bestReplyId);

        final count = replies.length;
        final label = switch ((post.isQuestion, count == 1)) {
          (true, true) => '1 answer',
          (true, false) => '$count answers',
          (false, true) => '1 reply',
          (false, false) => '$count replies',
        };

        final Widget? fill = snapshot.hasError
            ? ErrorState(snapshot.error)
            : !snapshot.hasData
                ? const LoadingState()
                : replies.isEmpty
                    ? EmptyState(
                        icon: post.isQuestion
                            ? Icons.lightbulb_outline_rounded
                            : Icons.chat_bubble_outline_rounded,
                        title: post.isQuestion
                            ? 'No answers yet'
                            : 'No replies yet',
                        message: post.isQuestion
                            ? 'Know the answer? Help a fellow student.'
                            : 'Start the conversation.',
                      )
                    : null;

        return CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: PostTile(post: post, inThread: true)),
            const SliverToBoxAdapter(child: Divider()),
            if (fill != null)
              SliverFillRemaining(hasScrollBody: false, child: fill)
            else
              SliverPadding(
                padding: const EdgeInsets.only(bottom: 16),
                sliver: SliverList.list(children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                    child: Text(label,
                        style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ),
                  for (final thread in threads) ...[
                    _ReplyTile(
                      key: ValueKey(thread.reply.id),
                      post: post,
                      reply: thread.reply,
                      isBest: thread.reply.id == post.bestReplyId,
                      onReply: () => _startReply(thread.reply),
                    ),
                    for (final child in thread.children)
                      _ReplyTile(
                        key: ValueKey(child.id),
                        post: post,
                        reply: child,
                        isBest: false,
                        nested: true,
                        onReply: () => _startReply(child),
                      ),
                  ],
                ]),
              ),
          ],
        );
      },
    );
  }
}

class _ReplyTile extends StatelessWidget {
  const _ReplyTile({
    super.key,
    required this.post,
    required this.reply,
    required this.isBest,
    required this.onReply,
    this.nested = false,
  });

  final Post post;
  final Reply reply;
  final bool isBest;
  final VoidCallback onReply;

  /// A reply to a reply: indented under its top-level reply.
  final bool nested;

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await confirmAction(context, title: 'Delete this reply?');
    if (!ok || !context.mounted) return;
    await runGuarded(
        context, () => PostRepository.instance.deleteReply(post, reply.id));
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    final scheme = Theme.of(context).colorScheme;
    final muted = TextStyle(color: scheme.onSurfaceVariant, fontSize: 13);
    final isAsker = post.isAuthor(session.uid);
    final canDelete =
        reply.authorId == session.uid || isAsker || session.isAdmin;
    final canMarkBest = post.isQuestion &&
        isAsker &&
        reply.authorId != session.uid &&
        reply.isTopLevel;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOut,
      color: isBest
          ? scheme.primaryContainer.withValues(alpha: 0.35)
          : scheme.primaryContainer.withValues(alpha: 0),
      padding: EdgeInsets.fromLTRB(nested ? 58 : 16, nested ? 6 : 12, 4, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NicknameAvatar(reply.authorName, size: nested ? 26 : 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(reply.authorName,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w600, fontSize: 14)),
                          ),
                          if (reply.authorId == post.authorId)
                            Text(post.isQuestion ? '  asker' : '  author',
                                style: muted),
                          Text('  ·  ${timeAgo(reply.createdAt)}',
                              style: muted),
                        ],
                      ),
                    ),
                    if (canDelete)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        iconSize: 17,
                        color: scheme.outline,
                        tooltip: 'Delete reply',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => _confirmDelete(context),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Text.rich(
                    TextSpan(children: [
                      if (reply.replyToName != null)
                        TextSpan(
                          text: '@${reply.replyToName} ',
                          style: TextStyle(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600),
                        ),
                      TextSpan(text: reply.text),
                    ]),
                    style: const TextStyle(fontSize: 15, height: 1.4),
                  ),
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 14,
                  children: [
                    if (post.isApproved)
                      InkWell(
                        onTap: onReply,
                        borderRadius: BorderRadius.circular(20),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text('Reply',
                              style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ),
                      ),
                    if (isBest || canMarkBest)
                      _BestAnswerChip(
                        isBest: isBest,
                        onTap: canMarkBest
                            ? () => runGuarded(
                                  context,
                                  () => PostRepository.instance.setBestReply(
                                      post, isBest ? null : reply,
                                      askerName: session.nickname),
                                )
                            : null,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BestAnswerChip extends StatelessWidget {
  const _BestAnswerChip({required this.isBest, this.onTap});
  final bool isBest;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = isBest ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isBest
                  ? Icons.check_circle_rounded
                  : Icons.check_circle_outline_rounded,
              size: 17,
              color: color,
            ),
            const SizedBox(width: 5),
            Text(
              isBest
                  ? (onTap != null
                      ? 'Best answer · tap to undo'
                      : 'Best answer')
                  : 'Mark as best answer',
              style: TextStyle(
                  color: color, fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplyBar extends StatefulWidget {
  const _ReplyBar({
    required this.post,
    required this.focusNode,
    required this.replyTo,
    required this.onReplyDone,
  });
  final Post post;
  final FocusNode focusNode;

  /// The reply being answered, shown as "Replying to …" above the box.
  final Reply? replyTo;

  /// Called after sending, or when "Replying to" is cancelled.
  final VoidCallback onReplyDone;

  @override
  State<_ReplyBar> createState() => _ReplyBarState();
}

class _ReplyBarState extends State<_ReplyBar> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty) return;
    final session = context.read<Session>();
    // Clear straight away: the reply already shows in the thread from the
    // phone's local copy, long before the server confirms it. Clearing first
    // also stops a quick second tap from sending it twice.
    _text.clear();
    final replyTo = widget.replyTo;
    widget.onReplyDone();
    final ok = await runGuarded(
      context,
      () => PostRepository.instance.addReply(
        post: widget.post,
        authorId: session.uid,
        authorName: session.nickname,
        text: text,
        replyTo: replyTo,
      ),
      failure: "Couldn't send your reply. Please try again.",
    );
    // If it failed, give the words back so nothing typed is lost (unless
    // something new has been typed meanwhile).
    if (!ok && mounted && _text.text.isEmpty) _text.text = text;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (!widget.post.isApproved) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'Replies open once a moderator approves this post.',
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),
        ),
      );
    }
    final session = context.watch<Session>();
    final verb = widget.post.isQuestion ? 'Answer' : 'Reply';
    final replyTo = widget.replyTo;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: scheme.outlineVariant)),
          ),
          padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                child: replyTo == null
                    ? const SizedBox(width: double.infinity, height: 4)
                    : Row(
                        children: [
                          Icon(Icons.subdirectory_arrow_right_rounded,
                              size: 16, color: scheme.onSurfaceVariant),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text.rich(
                              TextSpan(children: [
                                const TextSpan(text: 'Replying to '),
                                TextSpan(
                                  text: replyTo.authorName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600),
                                ),
                              ]),
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  color: scheme.onSurfaceVariant, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            iconSize: 18,
                            tooltip: 'Cancel reply',
                            icon: const Icon(Icons.close_rounded),
                            onPressed: widget.onReplyDone,
                          ),
                        ],
                      ),
              ),
              _inputRow(session, verb, replyTo),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputRow(Session session, String verb, Reply? replyTo) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: NicknameAvatar(session.nickname, size: 32),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: TextField(
            controller: _text,
            focusNode: widget.focusNode,
            minLines: 1,
            maxLines: 5,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: replyTo != null
                  ? 'Reply to ${replyTo.authorName}…'
                  : '$verb as ${session.nickname}…',
              counterText: '',
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(22),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        ValueListenableBuilder(
          valueListenable: _text,
          builder: (context, value, _) => IconButton.filled(
            tooltip: 'Send',
            onPressed: value.text.trim().isEmpty ? null : _send,
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ),
      ],
    );
  }
}
