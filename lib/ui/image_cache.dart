import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';

import '../domain/image_url.dart';

export '../domain/image_url.dart' show imageCacheKey;

/// Quantize resized image variants so small layout changes keep using the
/// same decoded image. Message rows can be laid out again immediately after
/// sending a message.
int imageCacheWidth(double logicalWidth, double devicePixelRatio) {
  final pixels = (logicalWidth * devicePixelRatio).ceil().clamp(48, 1200);
  if (pixels >= 1200) return 1200;
  return ((pixels / 64).round() * 64).clamp(64, 1152);
}

ImageProvider<Object> networkImageProvider(
  String url, {
  required bool cacheOnDisk,
  int? cacheWidth,
}) {
  final ImageProvider<Object> provider = cacheOnDisk
      ? CachedNetworkImageProvider(url, cacheKey: imageCacheKey(url))
      : _MemoryNetworkImage(url, cacheKey: imageCacheKey(url));
  return cacheWidth == null ? provider : ResizeImage(provider, width: cacheWidth);
}

/// Keeps the framework memory-cache key stable while loading from the current
/// signed URL. The disk-backed provider has the same identity through its
/// `cacheKey`, so both cache modes deduplicate refreshed signatures.
@immutable
class _MemoryNetworkImage extends ImageProvider<_MemoryNetworkImage> {
  const _MemoryNetworkImage(this.url, {required this.cacheKey});

  final String url;
  final String cacheKey;

  @override
  Future<_MemoryNetworkImage> obtainKey(ImageConfiguration configuration) =>
      SynchronousFuture<_MemoryNetworkImage>(this);

  @override
  ImageStreamCompleter loadImage(_MemoryNetworkImage key, ImageDecoderCallback decode) {
    final network = NetworkImage(key.url);
    return network.loadImage(network, decode);
  }

  @override
  bool operator ==(Object other) => other is _MemoryNetworkImage && other.cacheKey == cacheKey;

  @override
  int get hashCode => cacheKey.hashCode;
}
