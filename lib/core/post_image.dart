import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Post images are stored inside the post document as a data URI
/// (`data:image/jpeg;base64,...`), so Univo needs no Firebase Storage
/// (which requires the paid Blaze plan).
abstract final class PostImages {
  /// Largest image accepted after compression. Base64 adds about a third,
  /// which keeps the whole post well under Firestore's 1 MiB document limit.
  static const maxBytes = 600 * 1024;

  /// Resize and re-compress on the phone when picking.
  static const maxSide = 1080.0;
  static const quality = 60;

  static String toDataUri(Uint8List jpegBytes) =>
      'data:image/jpeg;base64,${base64Encode(jpegBytes)}';
}

// Decoding base64 on every rebuild is wasteful, so keep recent results.
final _cache = <int, Uint8List>{};
const _cacheSize = 40;

Uint8List _decode(String dataUri) {
  final key = Object.hash(dataUri.length, dataUri.hashCode);
  final hit = _cache.remove(key);
  if (hit != null) return _cache[key] = hit; // move to most recent
  final bytes = base64Decode(dataUri.substring(dataUri.indexOf(',') + 1));
  _cache[key] = bytes;
  if (_cache.length > _cacheSize) _cache.remove(_cache.keys.first);
  return bytes;
}

/// Shows a post image stored as a data URI (or, for old data, a web URL).
class PostImage extends StatelessWidget {
  const PostImage(this.source, {super.key, this.fit, this.width, this.height});

  final String source;
  final BoxFit? fit;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    Widget broken(BuildContext context, Object error, StackTrace? stack) =>
        SizedBox(
          height: height ?? 120,
          child: const Center(child: Icon(Icons.broken_image_outlined)),
        );

    if (!source.startsWith('data:')) {
      return Image.network(source,
          fit: fit, width: width, height: height, errorBuilder: broken);
    }
    try {
      return Image.memory(_decode(source),
          fit: fit,
          width: width,
          height: height,
          gaplessPlayback: true,
          errorBuilder: broken);
    } catch (e, st) {
      return broken(context, e, st);
    }
  }
}
