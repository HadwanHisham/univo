import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme.dart';

/// The Univo mark: a speech bubble whose "u" doubles as a smile.
/// Drawn in code so it is sharp at every size; the same painter also
/// generates the launcher icon (see tool/generate_icons.dart).
class UnivoMarkPainter extends CustomPainter {
  const UnivoMarkPainter({this.inverted = false, this.uProgress = 1});

  /// false: gradient bubble with a white "u". true: white bubble with a gradient "u".
  final bool inverted;

  /// How much of the "u" is drawn, 0 to 1: the intro draws it like a pen.
  final double uProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final rect = Offset.zero & Size(s, s);
    final gradient = Brand.gradient.createShader(rect);

    // Body and tail are merged into one shape so they don't cancel out
    // where they overlap.
    final bubble = Path.combine(
      PathOperation.union,
      Path()
        ..addRRect(RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, s, s * 0.86),
          Radius.circular(s * 0.30),
        )),
      Path()
        ..moveTo(s * 0.18, s * 0.66)
        ..lineTo(s * 0.12, s * 0.99)
        ..lineTo(s * 0.48, s * 0.82)
        ..close(),
    );
    canvas.drawPath(
      bubble,
      Paint()
        ..isAntiAlias = true
        ..color = Colors.white
        ..shader = inverted ? null : gradient,
    );

    final r = s * 0.17;
    final top = s * 0.22;
    final bottom = s * 0.44;
    final u = Path()
      ..moveTo(s * 0.5 - r, top)
      ..lineTo(s * 0.5 - r, bottom)
      ..arcTo(Rect.fromCircle(center: Offset(s * 0.5, bottom), radius: r),
          math.pi, -math.pi, false)
      ..lineTo(s * 0.5 + r, top);
    if (uProgress <= 0) return;
    final stroke = uProgress >= 1
        ? u
        : (() {
            final metric = u.computeMetrics().first;
            return metric.extractPath(0, metric.length * uProgress);
          })();
    canvas.drawPath(
      stroke,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.115
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white
        ..shader = inverted ? gradient : null,
    );
  }

  @override
  bool shouldRepaint(UnivoMarkPainter old) =>
      old.inverted != inverted || old.uProgress != uProgress;
}

class UnivoMark extends StatelessWidget {
  const UnivoMark({super.key, this.size = 32, this.inverted = false});

  final double size;
  final bool inverted;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: UnivoMarkPainter(inverted: inverted),
      );
}

/// Mark plus the lowercase "univo" wordmark.
class UnivoWordmark extends StatelessWidget {
  const UnivoWordmark({super.key, this.size = 28});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        UnivoMark(size: size),
        SizedBox(width: size * 0.3),
        Text(
          'univo',
          style: TextStyle(
            fontSize: size * 0.95,
            fontWeight: FontWeight.w800,
            letterSpacing: -size * 0.04,
            height: 1,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
