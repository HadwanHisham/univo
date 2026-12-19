import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The four-colour Google "G" for the sign-in button, drawn in code.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key, this.size = 20});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GooglePainter());
}

class _GooglePainter extends CustomPainter {
  static const _blue = Color(0xFF4285F4);
  static const _green = Color(0xFF34A853);
  static const _yellow = Color(0xFFFBBC05);
  static const _red = Color(0xFFEA4335);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final stroke = s * 0.2;
    final rect =
        Rect.fromCircle(center: Offset(s / 2, s / 2), radius: (s - stroke) / 2);
    double rad(double degrees) => degrees * math.pi / 180;

    void arc(Color color, double from, double sweep) => canvas.drawArc(
          rect,
          rad(from),
          rad(sweep),
          false,
          Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke,
        );

    // Angles are clockwise from 3 o'clock; the gap is at the upper right.
    arc(_red, 218, 102);
    arc(_yellow, 142, 78);
    arc(_green, 42, 102);
    arc(_blue, 0, 44);
    // The bar of the G.
    canvas.drawRect(
      Rect.fromLTWH(s / 2, s / 2 - stroke / 2, s / 2, stroke),
      Paint()..color = _blue,
    );
  }

  @override
  bool shouldRepaint(_GooglePainter old) => false;
}
