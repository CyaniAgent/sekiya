import 'dart:ui' show PointerDeviceKind;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/player/mini.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/player/surface.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/gallery.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/timeline.dart';

import '../navigation_test.dart' show sendBackGesture;
import '../support.dart';

void main() {
  final flight = find.byKey(const ValueKey('shared-flight'));
  Future<void> midway(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('从手机封面展开，手势预览缩至小窗，取消不重复创建播放器', (tester) async {
    final video = await mountApp(tester, values: {'preferences': '{"back":0}'});
    await tester.tap(find.text('片段 1'));
    await midway(tester);
    expect(flight, findsOneWidget);
    final width = tester.getSize(flight).width;
    expect(width, greaterThan(178));
    expect(width, lessThan(390));
    await tester.pumpAndSettle();
    await sendBackGesture(tester, 'startBackGesture');
    await sendBackGesture(tester, 'updateBackGestureProgress', progress: .32);
    await tester.pump();
    expect(flight, findsOneWidget);
    final early = tester.getSize(flight).width;
    await sendBackGesture(tester, 'updateBackGestureProgress', progress: .75);
    await tester.pump();
    expect(tester.getSize(flight).width, lessThan(early));
    await sendBackGesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(flight, findsNothing);
    await tester.binding.handlePopRoute();
    await midway(tester);
    expect(flight, findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    await tester.tap(find.byType(MiniPlayer));
    await midway(tester);
    expect(flight, findsOneWidget);
    await tester.pumpAndSettle();
    expect(video.created, 1);
    expect(video.playing, isTrue);
  });

  testWidgets('短暂缓冲不闪烁，持续缓冲可操作，单线路停滞后自动续播并保留静音、倍速与进度', (tester) async {
    final backend = await mountApp(tester);
    final playback = tester.element(find.byType(Shell)).read<Playback>();
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    await playback.volume(0);
    await playback.setRate(1.5);
    await playback.seek(const Duration(seconds: 19));
    final spinner = find.descendant(
      of: find.byType(PlayerSurface),
      matching: find.byType(LoadingIndicator),
    );
    final events = backend.events.values.single;
    events.add(VideoEvent(eventType: VideoEventType.bufferingStart));
    await tester.pump();
    expect(playback.waitingForMedia, isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(spinner, findsNothing);
    await tester.pump(const Duration(seconds: 6));
    expect(playback.waitingForMedia, isTrue);
    expect(spinner, findsOneWidget);
    final indicator = tester.widget<LoadingIndicator>(spinner);
    final colors = Theme.of(tester.element(spinner)).colorScheme;
    expect(indicator.color, colors.onPrimaryContainer);
    expect(indicator.containerColor, colors.primaryContainer);
    expect(find.textContaining('缓冲较慢'), findsNothing);
    expect(find.byKey(const ValueKey('player-reload')), findsNothing);
    expect(backend.created, 1);
    expect(
      tester.widget<IgnorePointer>(find.byKey(const ValueKey('player-control-panel-top'))).ignoring,
      isTrue,
    );
    final center = tester.getCenter(spinner);
    expect(center, tester.getCenter(find.byType(PlayerSurface)));
    expect(find.ancestor(of: spinner, matching: find.byType(IgnorePointer)), findsWidgets);
    await tester.tap(find.byType(PlayerSurface));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(find.byTooltip('播放选项'), findsOneWidget);
    expect(
      tester.widget<IgnorePointer>(find.byKey(const ValueKey('player-control-panel-top'))).ignoring,
      isFalse,
    );
    events.add(VideoEvent(eventType: VideoEventType.bufferingEnd));
    await tester.pump();
    await tester.pump();
    expect(spinner, findsNothing);
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(backend.created, 2);
    expect(backend.disposed, 1);
    expect(playback.controller!.value.volume, 0);
    expect(playback.rate, 1.5);
    expect(playback.position.inSeconds, 19);
    expect(playback.playing, isTrue);
  });

  testWidgets('播放器控件默认 3 秒收起，暂停常显，30 秒和常驻设置生效', (tester) async {
    await mountApp(tester);
    final playback = tester.element(find.byType(Shell)).read<Playback>();
    final preferences = tester.element(find.byType(Shell)).read<Preferences>();
    final bottomPanel = find.byKey(const ValueKey('player-control-panel-bottom'));

    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isTrue);

    await playback.toggle();
    await tester.pump();
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    await tester.pump(const Duration(seconds: 5));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);

    await playback.toggle();
    await tester.pump();
    preferences.select(Choice.hideDelay, 30);
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);

    preferences.select(Choice.hideDelay, 0);
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
  });

  testWidgets('参考PiliNara：悬停预览常显，拖动结束清预览并恢复自动收起', (tester) async {
    await mountApp(tester);
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();

    final surface = tester.getRect(find.byType(PlayerSurface));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: surface.center);
    await mouse.moveTo(surface.center);
    await tester.pump();
    final bottomPanel = find.byKey(const ValueKey('player-control-panel-bottom'));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isTrue);

    await mouse.moveBy(const Offset(8, 0));
    await tester.pumpAndSettle();
    final timeline = find.byKey(const ValueKey('player-timeline-hover'));
    final timelineRect = tester.getRect(timeline);
    await mouse.moveTo(timelineRect.center);
    await tester.pump();
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    expect(find.byKey(const ValueKey('player-hover-time')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('player-hover-time')),
        matching: find.textContaining(' / '),
      ),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 5));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    expect(find.byKey(const ValueKey('player-hover-time')), findsOneWidget);

    final timelineSlider = tester.getRect(find.byKey(const ValueKey('player-timeline')));
    await mouse.down(timelineSlider.center);
    await mouse.moveTo(
      Offset(timelineSlider.left + timelineSlider.width * .72, timelineSlider.center.dy),
      timeStamp: const Duration(milliseconds: 100),
    );
    await tester.pump();
    expect(find.byKey(const ValueKey('player-hover-time')), findsOneWidget);
    await mouse.up();
    await tester.pump();
    expect(find.byKey(const ValueKey('player-hover-time')), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isTrue);

    await mouse.moveTo(surface.center);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isTrue);

    await mouse.moveTo(timelineRect.center);
    await tester.pump();
    expect(tester.widget<IgnorePointer>(bottomPanel).ignoring, isFalse);
    expect(find.byKey(const ValueKey('player-hover-time')), findsNothing);
    await mouse.moveTo(surface.center);
    await tester.pump();
    await mouse.moveTo(timelineRect.center);
    await tester.pump();
    expect(find.byKey(const ValueKey('player-hover-time')), findsOneWidget);
    await mouse.removePointer();
  });

  testWidgets('关闭播放时回到原封面，停用该场景时只做页面过渡', (tester) async {
    final video = await mountApp(tester, values: {'preferences': '{"back":1}'});
    final prefs = tester.element(find.byType(Shell)).read<Preferences>();
    await tester.tap(find.text('片段 2'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await midway(tester);
    expect(flight, findsOneWidget);
    await tester.pumpAndSettle();
    expect(video.disposed, 1);
    prefs.toggle(Option.heroVideo, false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('片段 2'));
    await midway(tester);
    expect(flight, findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
  });

  Future<void> grid(WidgetTester tester, {int limit = 9}) async {
    await mountApp(tester);
    openPage<void>(
      tester.element(find.byType(Shell)),
      Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: PictureGrid(const [
            'https://example.org/1.jpg',
            'https://example.org/1.jpg',
            'https://example.org/3.jpg',
          ], limit: limit),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('图集重图不串位，第二张返回第二个缩略图', (tester) async {
    await grid(tester);
    await tester.tapAt(const Offset(55, 64));
    await midway(tester);
    expect(flight, findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下一张'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭图片'));
    await midway(tester);
    expect(flight, findsOneWidget);
    expect(tester.getCenter(flight).dx, closeTo(195, 1));
    await tester.pumpAndSettle();
    expect(find.byType(PictureGrid), findsOneWidget);
  });

  testWidgets('无可见缩略图不误飞，放大后下滑只平移，复位后可下滑关闭', (tester) async {
    await grid(tester, limit: 1);
    await tester.tapAt(const Offset(100, 80));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('下一张'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('放大'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(138, 310), const Offset(0, 230));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryPage), findsOneWidget);
    await tester.tap(find.byTooltip('适应窗口'));
    await tester.pumpAndSettle();
    await tester.dragFrom(const Offset(138, 310), const Offset(0, 230));
    await midway(tester);
    expect(flight, findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(GalleryPage), findsNothing);
  });

  testWidgets('系统减少动态效果时，搜索和播放仍可打开、返回', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await mountApp(tester);
    await tester.tap(find.byType(SearchBar));
    await midway(tester);
    expect(flight, findsNothing);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('片段 1'));
    await midway(tester);
    expect(flight, findsNothing);
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsNothing);
  });
}
