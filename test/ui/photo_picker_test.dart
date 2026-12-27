import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:sekiya/ui/photo_picker.dart';

class _AndroidPicker extends ImagePickerAndroid {
  XFile? selection;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    expect(source, ImageSource.gallery);
    expect(useAndroidPhotoPicker, isTrue);
    expect(options.requestFullMetadata, isFalse);
    return selection;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Android requests one gallery image without full metadata', () async {
    final previousPlatform = debugDefaultTargetPlatformOverride;
    final previousPicker = ImagePickerPlatform.instance;
    final picker = _AndroidPicker();
    addTearDown(() {
      debugDefaultTargetPlatformOverride = previousPlatform;
      ImagePickerPlatform.instance = previousPicker;
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    ImagePickerPlatform.instance = picker;
    expect(await pickDevicePhoto('Cover'), isNull);
    picker.selection = XFile('chosen.png');
    expect(await pickDevicePhoto('Cover'), same(picker.selection));
  });
}
