import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/image_cache.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

void main() {
  test('small layout changes share a resize variant', () {
    expect(imageCacheWidth(35, 2), imageCacheWidth(40, 2));
    expect(imageCacheWidth(120, 2), lessThanOrEqualTo(1200));
  });
  test('a bare path and an URL with only validation parameters use the same key', () {
    const plain = 'https://images.example/art.webp';
    expect(imageCacheKey(plain), plain);
    expect(imageCacheKey('$plain?token=temporary#preview'), plain);
  });

  test('cache identity ignores expiring authorization parameters', () {
    const first =
        'https://images.example/art.webp?x-oss-process=image/resize,w_640&token=old&expires=100';
    const refreshed =
        'https://images.example/art.webp?expires=200&token=new&x-oss-process=image/resize,w_640';

    expect(imageCacheKey(first), imageCacheKey(refreshed));
  });

  test('cache identity retains image transformation parameters', () {
    const small = 'https://images.example/art.webp?token=old&x-oss-process=image/resize,w_320';
    const large = 'https://images.example/art.webp?token=new&x-oss-process=image/resize,w_960';

    expect(imageCacheKey(small), isNot(imageCacheKey(large)));
  });

  test('cache identity ignores common cache-busting parameters', () {
    const first =
        'https://images.example/art.webp?cb=100&token=old&x-oss-process=image/resize,w_640';
    const refreshed =
        'https://images.example/art.webp?cache_bust=200&token=new&x-oss-process=image/resize,w_640';

    expect(imageCacheKey(first), imageCacheKey(refreshed));
  });

  test('disk image providers share memory identity across validation tokens', () {
    final first = networkImageProvider(
      'https://images.example/art.webp?signature=old',
      cacheOnDisk: true,
    );
    final refreshed = networkImageProvider(
      'https://images.example/art.webp?signature=new',
      cacheOnDisk: true,
    );

    expect(first, refreshed);
  });

  test('memory-only image providers share identity across validation tokens', () {
    final first = networkImageProvider(
      'https://images.example/art.webp?signature=old',
      cacheOnDisk: false,
    );
    final refreshed = networkImageProvider(
      'https://images.example/art.webp?signature=new',
      cacheOnDisk: false,
    );

    expect(first, refreshed);
  });

  testWidgets('image cache settings change disk policy and memory limit', (tester) async {
    await mountApp(tester, diskImageCache: true);
    final shell = tester.element(find.byType(Shell));
    final preferences = shell.read<Preferences>();
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await tapSetting(tester, '图片与缓存');

    expect(find.text('磁盘缓存'), findsOneWidget);
    expect(preferences.on(Option.diskImageCache), isTrue);
    expect(PaintingBinding.instance.imageCache.maximumSizeBytes, 100 * 1024 * 1024);

    await tester.tap(find.text('磁盘缓存').last);
    await tester.pumpAndSettle();
    expect(preferences.on(Option.diskImageCache), isFalse);

    await tapSetting(tester, '内存缓存上限');
    await tapSetting(tester, '200 MB');
    expect(preferences.value(Choice.imageMemoryMb), 200);
    expect(PaintingBinding.instance.imageCache.maximumSizeBytes, 200 * 1024 * 1024);
  });
}

Future<void> tapSetting(WidgetTester tester, String label) async {
  final target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}
