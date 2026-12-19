import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Post images are stored inside the post document itself, as a data URI
/// (`data:image/jpeg;base64,...`), so the app needs no Firebase Storage
/// (which requires the paid Blaze plan). Older posts that hold a normal web
/// URL still display as before.

/// Largest image accepted after compression. Base64 makes it about a third
/// bigger, which keeps the whole post under Firestore's 1 MiB document limit.
const int maxImageBytes = 700 * 1024;

/// Settings used when picking an image: resize and re-compress on the phone.
const double pickMaxSide = 1080;
const int pickQuality = 60;

String toDataUri(Uint8List jpegBytes) =>
    'data:image/jpeg;base64,${base64Encode(jpegBytes)}';

// Decoding base64 on every rebuild is wasteful, so keep the last few results.
final LinkedHashMap<int, Uint8List> _decoded = LinkedHashMap();
const int _cacheSize = 40;

Uint8List _decode(String dataUri) {
  final key = Object.hash(dataUri.length, dataUri.hashCode);
  final hit = _decoded.remove(key);
  if (hit != null) {
    _decoded[key] = hit; // mark as recently used
    return hit;
  }
  final bytes = base64Decode(dataUri.substring(dataUri.indexOf(',') + 1));
  _decoded[key] = bytes;
  if (_decoded.length > _cacheSize) _decoded.remove(_decoded.keys.first);
  return bytes;
}

/// Shows a post image, whether it is stored in Firestore (data URI) or is a web URL.
/// Takes the same main arguments as [Image.network].
class PostImage extends StatelessWidget {
  final String source;
  final BoxFit? fit;
  final double? width;
  final double? height;
  final ImageErrorWidgetBuilder? errorBuilder;

  const PostImage(
    this.source, {
    super.key,
    this.fit,
    this.width,
    this.height,
    this.errorBuilder,
  });

  @override
  Widget build(BuildContext context) {
    if (!source.startsWith('data:')) {
      return Image.network(source,
          fit: fit, width: width, height: height, errorBuilder: errorBuilder);
    }
    try {
      return Image.memory(_decode(source),
          fit: fit,
          width: width,
          height: height,
          gaplessPlayback: true,
          errorBuilder: errorBuilder);
    } catch (e, st) {
      return errorBuilder?.call(context, e, st) ??
          const Center(child: Text('Failed to load image'));
    }
  }
}
