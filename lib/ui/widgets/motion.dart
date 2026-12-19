import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';
import 'line_icons.dart';

/// True when the phone asks for less motion (Accessibility → Remove
/// animations). Every animation here is skipped in that case.
bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Fades and slides its child up into place once, after [delay].
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 520),
    this.distance = 16,
  });

  final Widget child;
  final Duration delay;
  final Duration duration;

  /// How far below its place the child starts, in logical pixels.
  final double distance;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final _total = widget.delay + widget.duration;
  late final _controller = AnimationController(vsync: this, duration: _total);
  late final _t = CurvedAnimation(
    parent: _controller,
    curve: Interval(
      widget.delay.inMicroseconds / _total.inMicroseconds,
      1,
      curve: Curves.easeOutCubic,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      reduceMotion(context) ? _controller.value = 1 : _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _t,
      builder: (context, child) => Opacity(
        opacity: _t.value,
        child: Transform.translate(
          offset: Offset(0, (1 - _t.value) * widget.distance),
          child: child,
        ),
      ),
      child: widget.child,
    );
  }
}

/// Eases a list item in the first time a post is shown in this session, so
/// scrolling back up doesn't replay it. The first few items are staggered.
class AppearOnce extends StatefulWidget {
  const AppearOnce({
    super.key,
    required this.id,
    required this.index,
    required this.child,
  });

  final String id;
  final int index;
  final Widget child;

  static final _seen = <String>{};

  @override
  State<AppearOnce> createState() => _AppearOnceState();
}

class _AppearOnceState extends State<AppearOnce> {
  late final bool _animate = AppearOnce._seen.add(widget.id);

  @override
  Widget build(BuildContext context) {
    if (!_animate) return widget.child;
    return FadeSlideIn(
      delay: Duration(milliseconds: 45 * math.min(widget.index, 6)),
      duration: const Duration(milliseconds: 420),
      distance: 12,
      child: widget.child,
    );
  }
}

/// Gives its child a small pop whenever [active] turns on (a save, a tab).
class PopOnActivate extends StatefulWidget {
  const PopOnActivate({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<PopOnActivate> createState() => _PopOnActivateState();
}

class _PopOnActivateState extends State<PopOnActivate>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    value: 1,
  );
  late final _scale = _popSequence(1.28).animate(_controller);

  @override
  void didUpdateWidget(PopOnActivate old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _scale, child: widget.child);
}

/// Grow to [peak], then settle back to 1 with a little overshoot.
Animatable<double> _popSequence(double peak) => TweenSequence([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: peak), weight: 35),
      TweenSequenceItem(
        tween: Tween(begin: peak, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65,
      ),
    ]);

/// The like heart: it pops, and a ring of coloured dots bursts out of it
/// when the post is liked.
class LikeHeart extends StatefulWidget {
  const LikeHeart({super.key, required this.liked, this.size = 22});

  final bool liked;
  final double size;

  @override
  State<LikeHeart> createState() => _LikeHeartState();
}

class _LikeHeartState extends State<LikeHeart>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
    value: 1,
  );
  late final _scale = _popSequence(1.35)
      .chain(CurveTween(curve: const Interval(0, 0.7)))
      .animate(_controller);

  @override
  void didUpdateWidget(LikeHeart old) {
    super.didUpdateWidget(old);
    if (widget.liked && !old.liked && !reduceMotion(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _BurstPainter(_controller, widget.size),
      child: ScaleTransition(
        scale: _scale,
        child: LineIcon(
          LineGlyph.heart,
          size: widget.size,
          filled: widget.liked,
          color: widget.liked ? Brand.like : null,
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  _BurstPainter(this.animation, this.iconSize) : super(repaint: animation);

  final Animation<double> animation;
  final double iconSize;

  static const _colors = [Brand.like, Brand.violet, Brand.indigo];

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    if (t <= 0 || t >= 1) return;
    final center = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(t);
    final fade = 1 - Curves.easeIn.transform(t);
    final unit = iconSize / 22;

    // An expanding ring...
    canvas.drawCircle(
      center,
      unit * (6 + 12 * out),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = unit * 2.6 * fade
        ..color = Brand.like.withValues(alpha: 0.5 * fade),
    );
    // ...and seven dots flying outwards.
    for (var i = 0; i < 7; i++) {
      final angle = -math.pi / 2 + i * 2 * math.pi / 7;
      final distance = unit * (9 + 13 * out);
      canvas.drawCircle(
        center + Offset.fromDirection(angle, distance),
        unit * 2.1 * fade,
        Paint()..color = _colors[i % _colors.length].withValues(alpha: fade),
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => false;
}

/// A number that rolls up when it grows and down when it shrinks.
/// Shows nothing for zero.
class RollingCount extends StatefulWidget {
  const RollingCount(this.count, {super.key, this.style});

  final int count;
  final TextStyle? style;

  @override
  State<RollingCount> createState() => _RollingCountState();
}

class _RollingCountState extends State<RollingCount> {
  bool _up = true;

  @override
  void didUpdateWidget(RollingCount old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count) _up = widget.count > old.count;
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.count;
    return ClipRect(
      child: AnimatedSwitcher(
        duration: reduceMotion(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, animation) {
          final incoming = child.key == ValueKey(count);
          final dy = (_up ? 1.0 : -1.0) * (incoming ? 0.9 : -0.9);
          return SlideTransition(
            position: Tween(begin: Offset(0, dy), end: Offset.zero)
                .animate(animation),
            child: FadeTransition(opacity: animation, child: child),
          );
        },
        child: Text(
          count > 0 ? '$count' : '',
          key: ValueKey(count),
          style: widget.style,
        ),
      ),
    );
  }
}

/// Double-tap to like: runs [onDoubleTap] and flashes a big heart over the
/// child, like on photo apps.
class DoubleTapHeart extends StatefulWidget {
  const DoubleTapHeart({
    super.key,
    required this.child,
    required this.onDoubleTap,
    this.onTap,
  });

  final Widget child;
  final VoidCallback? onDoubleTap;
  final VoidCallback? onTap;

  @override
  State<DoubleTapHeart> createState() => _DoubleTapHeartState();
}

class _DoubleTapHeartState extends State<DoubleTapHeart>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 850),
  );
  late final _scale = TweenSequence([
    TweenSequenceItem(
      tween: Tween(begin: 0.2, end: 1.15)
          .chain(CurveTween(curve: Curves.easeOutBack)),
      weight: 30,
    ),
    TweenSequenceItem(tween: Tween(begin: 1.15, end: 1.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 55),
  ]).animate(_controller);
  late final _opacity = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: 1.0), weight: 15),
    TweenSequenceItem(tween: ConstantTween(1.0), weight: 50),
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 0.0), weight: 35),
  ]).animate(_controller);

  void _handleDoubleTap() {
    widget.onDoubleTap!();
    if (!reduceMotion(context)) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onDoubleTap: widget.onDoubleTap == null ? null : _handleDoubleTap,
      child: Stack(
        alignment: Alignment.center,
        children: [
          widget.child,
          IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, child) => _controller.isAnimating
                  ? Opacity(
                      opacity: _opacity.value,
                      child: Transform.scale(scale: _scale.value, child: child),
                    )
                  : const SizedBox.shrink(),
              child: const LineIcon(LineGlyph.heart,
                  size: 96, filled: true, color: Brand.like),
            ),
          ),
        ],
      ),
    );
  }
}

/// A soft light sweeping across placeholder shapes while content loads.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = scheme.surfaceContainerHighest;
    final light = Color.lerp(base, scheme.surface, 0.6)!;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final x = -1.5 + 3 * _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment(x - 1, -0.3),
            end: Alignment(x + 1, 0.3),
            colors: [base, light, base],
            stops: const [0.35, 0.5, 0.65],
          ).createShader(bounds),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Grey outlines of posts, shown while a list loads.
class PostSkeletonList extends StatelessWidget {
  const PostSkeletonList({super.key, this.count = 5});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Shimmer(
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        itemCount: count,
        separatorBuilder: (_, __) => const Divider(),
        itemBuilder: (_, i) => _SkeletonTile(lines: 2 + i % 2),
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile({required this.lines});
  final int lines;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;
    Widget bar(double width, {double height = 12}) => Container(
          width: width,
          height: height,
          margin: const EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(6),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(radius: 20, backgroundColor: color),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(box.maxWidth * 0.42, height: 13),
                  bar(box.maxWidth * 0.22, height: 10),
                  for (var i = 0; i < lines; i++)
                    bar(box.maxWidth * (i == lines - 1 ? 0.6 : 0.95)),
                  const SizedBox(height: 4),
                  bar(box.maxWidth * 0.38, height: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gently floats its child up and down, for the welcome logo.
class Floating extends StatefulWidget {
  const Floating({super.key, required this.child, this.distance = 5});
  final Widget child;
  final double distance;

  @override
  State<Floating> createState() => _FloatingState();
}

class _FloatingState extends State<Floating>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0,
            -widget.distance * Curves.easeInOut.transform(_controller.value)),
        child: child,
      ),
      child: widget.child,
    );
  }
}
