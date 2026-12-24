import 'dart:async';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';

import '../data/submission.dart';
import '../domain/content.dart';

/// Export the original bytes, including animated GIFs, without sending credentials.
Future<bool> exportImage(String url, {Rect? anchor}) async {
  final client = http.Client();
  final deadline = Timer(const Duration(seconds: 30), client.close);
  const maxBytes = 24 * 1024 * 1024;
  final bytes = BytesBuilder(copy: false);
  try {
    var uri = webUri(url);
    for (var redirects = 0; uri != null && redirects <= 4; redirects++) {
      final response = await client.send(http.Request('GET', uri)..followRedirects = false);
      if (response.isRedirect) {
        final location = response.headers['location'];
        // Cancel instead of buffering a response body that won't be used.
        await response.stream.listen((_) {}).cancel();
        uri = location == null ? null : webUri(uri.resolve(location).toString());
        continue;
      }
      if (response.statusCode != 200 || (response.contentLength ?? 0) > maxBytes) {
        throw const FormatException('Invalid image response');
      }
      await for (final chunk in response.stream) {
        if (bytes.length + chunk.length > maxBytes) {
          throw const FormatException('Image is too large');
        }
        bytes.add(chunk);
      }
      break;
    }
  } finally {
    deadline.cancel();
    client.close();
  }
  final payload = bytes.takeBytes();
  final extension = SelectedMedia.imageExtension(payload);
  if (extension == null) throw const FormatException('Unsupported image format');
  final mime = 'image/${extension == "jpg" ? "jpeg" : extension}';
  final name = 'Sekiya-${DateTime.now().millisecondsSinceEpoch}.$extension';
  final file = XFile.fromData(payload, name: name, mimeType: mime);
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return await const MethodChannel('dev.skono.sekiya/player')
            .invokeMethod<bool>('saveImage', {'name': name, 'bytes': payload, 'mime': mime}) ??
        false;
  }
  if (kIsWeb || defaultTargetPlatform == TargetPlatform.iOS) {
    final result = await SharePlus.instance.share(
      ShareParams(files: [file], fileNameOverrides: [name], sharePositionOrigin: anchor),
    );
    return result.status != ShareResultStatus.dismissed;
  }
  final location = await getSaveLocation(suggestedName: name);
  if (location == null) return false;
  await file.saveTo(location.path);
  return true;
}
