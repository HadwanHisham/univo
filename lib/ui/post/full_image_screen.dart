import 'package:flutter/material.dart';

import '../../core/post_image.dart';

/// A post photo on black, pinch to zoom.
class FullImageScreen extends StatelessWidget {
  const FullImageScreen({super.key, required this.source});
  final String source;

  static Future<void> open(BuildContext context, String source) =>
      Navigator.of(context).push(MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => FullImageScreen(source: source),
      ));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),
      body: InteractiveViewer(
        maxScale: 5,
        child: Center(child: PostImage(source, fit: BoxFit.contain)),
      ),
    );
  }
}
