import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../data/models/post.dart';
import '../../data/models/session.dart';
import '../../data/repositories/post_repository.dart';
import 'motion.dart';
import 'states.dart';

/// A poll under a post. Before you vote: the options as buttons. After:
/// bars that grow to each option's share, with your pick ticked. Votes are
/// anonymous: everyone sees totals, only you know what you picked.
class PollView extends StatefulWidget {
  const PollView({super.key, required this.post});
  final Post post;

  @override
  State<PollView> createState() => _PollViewState();
}

class _PollViewState extends State<PollView> {
  late Stream<int?> _myVote = _watch();

  Stream<int?> _watch() => PostRepository.instance
      .myVote(widget.post.id, context.read<Session>().uid);

  @override
  void didUpdateWidget(PollView old) {
    super.didUpdateWidget(old);
    if (old.post.id != widget.post.id) _myVote = _watch();
  }

  void _vote(int option) {
    HapticFeedback.selectionClick();
    final uid = context.read<Session>().uid;
    runGuarded(
      context,
      () => PostRepository.instance.vote(widget.post.id, uid, option),
      failure: "Couldn't vote. Please try again.",
    );
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final scheme = Theme.of(context).colorScheme;
    return StreamBuilder<int?>(
      stream: _myVote,
      builder: (context, snapshot) {
        final loaded = snapshot.connectionState != ConnectionState.waiting;
        final mine = snapshot.data;
        final showResults = mine != null || !post.isApproved;
        final total = post.totalVotes;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < post.poll!.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: showResults
                      ? _ResultBar(
                          label: post.poll![i],
                          share: total == 0 ? 0 : post.pollVotes[i] / total,
                          mine: mine == i,
                        )
                      : _OptionButton(
                          label: post.poll![i],
                          onTap: loaded ? () => _vote(i) : null,
                        ),
                ),
              Text(
                '${total == 1 ? '1 vote' : '$total votes'}'
                '${mine == null && post.isApproved ? ' · tap to vote' : ''}'
                ' · anonymous',
                style:
                    TextStyle(color: scheme.onSurfaceVariant, fontSize: 12.5),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({required this.label, this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.outlineVariant, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
          ),
        ),
      ),
    );
  }
}

class _ResultBar extends StatelessWidget {
  const _ResultBar({
    required this.label,
    required this.share,
    required this.mine,
  });

  final String label;
  final double share;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final percent = (share * 100).round();
    final weight = mine ? FontWeight.w700 : FontWeight.w500;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          Positioned.fill(
            child: ColoredBox(color: scheme.surfaceContainerHighest),
          ),
          // The bar grows from empty to its share the first time it shows.
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: share),
              duration: reduceMotion(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 650),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: value,
                child: ColoredBox(
                  color: mine
                      ? scheme.primary.withValues(alpha: 0.28)
                      : scheme.primary.withValues(alpha: 0.12),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            child: Row(
              children: [
                Expanded(
                  child: Text(label,
                      style: TextStyle(fontWeight: weight, fontSize: 14.5)),
                ),
                if (mine) ...[
                  Icon(Icons.check_circle_rounded,
                      size: 17, color: scheme.primary),
                  const SizedBox(width: 6),
                ],
                Text('$percent%',
                    style: TextStyle(fontWeight: weight, fontSize: 14.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
