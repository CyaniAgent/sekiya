import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sekiya/player/volume_slide.dart';
import 'package:sekiya/ui/page_deck.dart';

import '../support.dart';

void main() {
  testWidgets('切换时两页边缘相接，快速反向时从当前画面继续移动', (t) async {
    await mountApp(t);
    final deck = find.byType(PageDeck);
    final width = t.getSize(deck).width;
    double left(int index) =>
        t.getTopLeft(find.descendant(of: deck, matching: find.byKey(ValueKey(index))).first).dx;
    // Measure the actual painted child rather than the stationary Offstage.
    double position(int index) {
      final page = find.descendant(of: deck, matching: find.byKey(ValueKey(index))).first;
      final translated = find
          .descendant(of: page, matching: find.byType(FractionalTranslation))
          .first;
      final render = t.renderObject<RenderBox>(translated);
      final translation = t.widget<FractionalTranslation>(translated).translation;
      return left(index) + render.size.width * translation.dx;
    }

    await t.tap(find.text('我的'));
    await t.pump();
    expect(position(3), closeTo(width, 0.01));
    await t.pump(const Duration(milliseconds: 112));
    final mid = position(0);
    expect(mid, inExclusiveRange(-width, 0));
    expect(position(3) - mid, closeTo(width, 0.01));
    await t.tap(find.text('首页'));
    await t.pump();
    expect(position(0), closeTo(mid, 0.01));
    await t.pumpAndSettle();
    expect(position(0), closeTo(0, 0.01));
    expect(find.text('片段 1'), findsOneWidget);
  });

  testWidgets('Android 轻碰不改音量，越过阈值只计算多出的位移，回到原点恢复初始媒体音量', (t) async {
    const channel = MethodChannel('dev.skono.sekiya/media_volume');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final levels = <double>[];
    final hints = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'slide');
      final args = call.arguments as Map<Object?, Object?>;
      expect(args['start'], levels.isEmpty);
      final delta = args['delta']! as double;
      levels.add(delta);
      return 0.5 + delta;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final slide = VolumeSlide(100, 200, 1);
    Future<void> move(double y) =>
        slide.update(y, local: (_) async => fail('不应修改播放器音量'), show: hints.add);
    await move(87);
    await move(111);
    await move(72);
    expect(levels, isEmpty);
    expect(hints, isEmpty);
    await move(62);
    expect(levels.single, closeTo(.05, .001));
    expect(hints.single, '媒体音量 55%');
    await move(100);
    expect(levels.last, 0);
    expect(hints.last, '媒体音量 50%');
  });
}
