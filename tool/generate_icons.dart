// Generates the launcher icon PNGs from the same painter the app uses.
//
//   flutter test tool/generate_icons.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:univo/core/theme.dart';
import 'package:univo/ui/widgets/univo_logo.dart';

const _size = 1024.0;

Future<void> _export(String path, void Function(Canvas canvas) draw) async {
  final recorder = ui.PictureRecorder();
  draw(Canvas(recorder));
  final image =
      await recorder.endRecording().toImage(_size.toInt(), _size.toInt());
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(png!.buffer.asUint8List());
}

void _mark(Canvas canvas, double scale) {
  final side = _size * scale;
  // Centre the bubble visually (its tail makes it slightly bottom-heavy).
  canvas.save();
  canvas.translate((_size - side) / 2, (_size - side) / 2 + side * 0.03);
  const UnivoMarkPainter(inverted: true).paint(canvas, Size.square(side));
  canvas.restore();
}

void main() {
  test('export launcher icons', () async {
    // Legacy icon: gradient square with the white mark.
    await _export('assets/branding/univo_icon.png', (canvas) {
      const rect = Rect.fromLTWH(0, 0, _size, _size);
      canvas.drawRect(
          rect, Paint()..shader = Brand.gradient.createShader(rect));
      _mark(canvas, 0.58);
    });
    // Adaptive icon background: the brand gradient.
    await _export('assets/branding/univo_icon_background.png', (canvas) {
      const rect = Rect.fromLTWH(0, 0, _size, _size);
      canvas.drawRect(
          rect, Paint()..shader = Brand.gradient.createShader(rect));
    });
    // Adaptive icon foreground: mark only, inside the 66% safe zone.
    await _export('assets/branding/univo_icon_foreground.png', (canvas) {
      _mark(canvas, 0.42);
    });
  });
}
