import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The shapes in Univo's own icon set.
enum LineGlyph {
  heart,
  bubble,
  bookmark,
  home,
  search,
  compose,
  person,
  shield
}

/// Univo's icon set: thin, rounded outlines drawn on a 24 × 24 grid, so every
/// icon shares one stroke weight. [filled] is the active look (liked, saved,
/// selected tab).
class LineIcon extends StatelessWidget {
  const LineIcon(
    this.glyph, {
    super.key,
    this.size = 22,
    this.color,
    this.filled = false,
  });

  final LineGlyph glyph;
  final double size;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    return CustomPaint(
      size: Size.square(size),
      painter: _LineIconPainter(
        glyph,
        color ?? iconTheme.color ?? Theme.of(context).colorScheme.onSurface,
        filled,
      ),
    );
  }
}

class _LineIconPainter extends CustomPainter {
  _LineIconPainter(this.glyph, this.color, this.filled);

  final LineGlyph glyph;
  final Color color;
  final bool filled;

  static const _stroke = 1.75;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    switch (glyph) {
      case LineGlyph.search:
        // No fill for a magnifier: the active look is a bolder line.
        if (filled) line.strokeWidth = 2.5;
        canvas.drawCircle(const Offset(10.5, 10.5), 6.5, line);
        canvas.drawLine(const Offset(15.4, 15.4), const Offset(20, 20), line);
      case LineGlyph.compose:
        final box =
            RRect.fromLTRBR(3.5, 3.5, 20.5, 20.5, const Radius.circular(5.5));
        final plus = Path()
          ..moveTo(12, 8.5)
          ..lineTo(12, 15.5)
          ..moveTo(8.5, 12)
          ..lineTo(15.5, 12);
        if (filled) {
          // Cut the plus out of the filled square.
          canvas.saveLayer(Offset.zero & const Size(24, 24), Paint());
          canvas.drawRRect(box, fill);
          canvas.drawPath(plus, line..blendMode = BlendMode.clear);
          canvas.restore();
        } else {
          canvas.drawRRect(box, line);
          canvas.drawPath(plus, line);
        }
      case LineGlyph.person:
        if (filled) {
          canvas.drawCircle(const Offset(12, 8), 4.1, fill);
          canvas.drawPath(_body()..close(), fill);
          canvas.drawPath(_body()..close(), line);
        } else {
          canvas.drawCircle(const Offset(12, 8), 3.9, line);
          canvas.drawPath(_body(), line);
        }
      default:
        final path = switch (glyph) {
          LineGlyph.heart => _heart(),
          LineGlyph.bubble => _bubble(),
          LineGlyph.bookmark => _bookmark(),
          LineGlyph.home => _home(),
          _ => _shield(),
        };
        if (filled) canvas.drawPath(path, fill);
        canvas.drawPath(path, line);
    }
  }

  static Path _heart() => Path()
    ..moveTo(12, 20)
    ..cubicTo(6.5, 16.2, 3, 12.9, 3, 8.9)
    ..cubicTo(3, 6.1, 5.1, 4, 7.7, 4)
    ..cubicTo(9.5, 4, 11.1, 5, 12, 6.6)
    ..cubicTo(12.9, 5, 14.5, 4, 16.3, 4)
    ..cubicTo(18.9, 4, 21, 6.1, 21, 8.9)
    ..cubicTo(21, 12.9, 17.5, 16.2, 12, 20)
    ..close();

  /// A round speech bubble with its tail at the bottom left.
  static Path _bubble() {
    const center = Offset(12, 11.6);
    const radius = 8.4;
    const start = 160 * math.pi / 180;
    const sweep = 315 * math.pi / 180;
    final from = center + Offset.fromDirection(start, radius);
    return Path()
      ..moveTo(from.dx, from.dy)
      ..arcTo(
          Rect.fromCircle(center: center, radius: radius), start, sweep, false)
      ..lineTo(3.3, 20.6)
      ..close();
  }

  static Path _bookmark() => Path()
    ..moveTo(6, 20.5)
    ..lineTo(6, 5.6)
    ..arcToPoint(const Offset(7.6, 4), radius: const Radius.circular(1.6))
    ..lineTo(16.4, 4)
    ..arcToPoint(const Offset(18, 5.6), radius: const Radius.circular(1.6))
    ..lineTo(18, 20.5)
    ..lineTo(12, 16.3)
    ..close();

  static Path _home() => Path()
    ..moveTo(4, 10.2)
    ..lineTo(12, 3.8)
    ..lineTo(20, 10.2)
    ..lineTo(20, 18.4)
    ..arcToPoint(const Offset(18.4, 20), radius: const Radius.circular(1.6))
    ..lineTo(5.6, 20)
    ..arcToPoint(const Offset(4, 18.4), radius: const Radius.circular(1.6))
    ..close();

  static Path _body() => Path()
    ..moveTo(4.6, 20.2)
    ..cubicTo(5.4, 16.4, 8.4, 14.2, 12, 14.2)
    ..cubicTo(15.6, 14.2, 18.6, 16.4, 19.4, 20.2);

  static Path _shield() => Path()
    ..moveTo(12, 3.5)
    ..lineTo(19, 6.2)
    ..lineTo(19, 11.2)
    ..cubicTo(19, 15.6, 16.1, 19, 12, 20.5)
    ..cubicTo(7.9, 19, 5, 15.6, 5, 11.2)
    ..lineTo(5, 6.2)
    ..close();

  @override
  bool shouldRepaint(_LineIconPainter old) =>
      old.glyph != glyph || old.color != color || old.filled != filled;
}

/// Gives its child a small pop whenever [active] turns on (a like, a save).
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
  late final _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.28), weight: 35),
    TweenSequenceItem(
        tween: Tween(begin: 1.28, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 65),
  ]).animate(_controller);

  @override
  void didUpdateWidget(PopOnActivate old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _controller.forward(from: 0);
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
