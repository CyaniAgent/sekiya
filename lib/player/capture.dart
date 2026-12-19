import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Save only the decoded video frame. The user selects the destination using
/// the system picker, so the app needs no shared storage permissions.
Future<bool> saveVideoFrame(Uint8List frame) async {
  final name = 'Sekiya-${DateTime.now().millisecondsSinceEpoch}.jpg';
  if (defaultTargetPlatform == TargetPlatform.android) {
    return await const MethodChannel('dev.skono.sekiya/player')
            .invokeMethod<bool>('saveFrame', {'name': name, 'bytes': frame}) ??
        false;
  }
  final file = await getSaveLocation(
    suggestedName: name,
    acceptedTypeGroups: const [
      XTypeGroup(
        label: 'JPEG',
        extensions: ['jpg', 'jpeg'],
        uniformTypeIdentifiers: ['public.jpeg'],
      ),
    ],
  );
  if (file == null) return false;
  await XFile.fromData(frame, name: name, mimeType: 'image/jpeg').saveTo(file.path);
  return true;
}
