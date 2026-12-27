import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';

/// Request one user-selected photo. AndroidX falls back to the system
/// document picker on devices without a native or backported Photo Picker.
Future<XFile?> pickDevicePhoto(String label) {
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    final picker = ImagePickerPlatform.instance;
    if (picker is ImagePickerAndroid) {
      picker.useAndroidPhotoPicker = true;
      return picker.getImageFromSource(
        source: ImageSource.gallery,
        options: const ImagePickerOptions(requestFullMetadata: false),
      );
    }
  }
  return openFile(
    acceptedTypeGroups: [
      XTypeGroup(
        label: label,
        extensions: const ['jpg', 'jpeg', 'png', 'webp', 'gif'],
        mimeTypes: const ['image/jpeg', 'image/png', 'image/webp', 'image/gif'],
        uniformTypeIdentifiers: const ['public.image'],
      ),
    ],
  );
}
