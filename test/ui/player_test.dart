import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/controls.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/surface.dart';
import 'package:sekiya/ui/comments.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

void main() {
  Future<void> tap(WidgetTester t, Finder target) async {
    await t.tap(target);
    await t.pumpAndSettle();
  }

  testWidgets('横视频和竖视频按媒体尺寸申请全屏方向，换片、系统返回和手动设置可恢复', (t) async {
    final backend = await mountApp(t);
    final player = t.element(find.byType(Shell)).read<Playback>();
    final orientations = <Object?>[];
    final bars = <Object?>[];
    const channel = MethodChannel('dev.skono.sekiya/player');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') orientations.add(call.arguments);
      return null;
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'fullscreen') bars.add(call.arguments);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(channel, null);
    });
    await tap(t, find.text('片段 1'));
    final surface = t.state(find.byType(PlayerSurface));
    final engine = player.controller;
    await tap(t, find.byTooltip('全屏'));
    const landscape = ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'];
    expect(orientations, [landscape]);
    expect(bars, [true]);
    t.view.physicalSize = const Size(844, 390);
    await t.pumpAndSettle();
    expect(t.state(find.byType(PlayerSurface)), same(surface));
    expect(player.controller, same(engine));
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    await tap(t, find.byTooltip('画面比例'));
    expect(find.byKey(const ValueKey('player-side-sheet')), findsOneWidget);
    await tap(t, find.text('4:3'));
    final frame = t.getSize(find.byKey(const ValueKey('player-picture')));
    expect(frame.aspectRatio, closeTo(4 / 3, .001));
    expect(orientations, [landscape]);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(orientations.last, isEmpty);
    expect(bars.last, false);
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    backend.videoSize = const Size(360, 640);
    await player.start(const Entry(kind: Kind.video, id: '2', title: '竖屏'));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('全屏'));
    expect(orientations.last, ['DeviceOrientation.portraitUp']);
    player.prefs.select(Choice.fullscreenDirection, 2);
    expect(orientations.last, landscape);
    player.prefs.select(Choice.fullscreenDirection, 0);
    expect(orientations.last, ['DeviceOrientation.portraitUp']);
    backend.videoSize = const Size(360, 360);
    await player.start(const Entry(kind: Kind.video, id: '3', title: '方形'));
    await t.pumpAndSettle();
    expect(orientations.last, isEmpty);
    await tap(t, find.byTooltip('退出全屏'));
    expect(bars, [true, false, true, false]);
  });

  testWidgets('暂停后在评论区上滑收起，展开和续播保留阅读位置，播放中保持展开', (t) async {
    final backend = await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path.startsWith('/api/comment/')) {
            return response({
              'comment_list': [
                for (var i = 0; i < 30; i++)
                  {'vcid': 80 + i, 'uid': 15, 'content': '第 $i 条评论', 'username': '路人 $i'},
              ],
            });
          }
          if (path == '/api/video/1') return response(video(1));
          if (path.startsWith('/api/danmaku/')) return response([]);
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    await tap(t, find.text('片段 1'));
    final p = t.element(find.byType(PlayerSurface)).read<Playback>();
    await p.seek(const Duration(seconds: 20));
    await tap(t, find.widgetWithText(Tab, '评论'));
    final list = find.descendant(
      of: find.byType(CommentPanel),
      matching: find.byType(CustomScrollView),
    );
    final initialY = t.getTopLeft(list).dy;
    await t.drag(list, const Offset(0, -240));
    await t.pumpAndSettle();
    expect(t.getTopLeft(list).dy, initialY);
    await tap(t, find.byTooltip('暂停'));
    await t.drag(list, const Offset(0, -200));
    await t.pumpAndSettle();
    expect(find.byTooltip('展开视频'), findsOneWidget);
    expect(t.getTopLeft(list).dy, lessThan(initialY - 100));
    expect(p.playing, isFalse);
    final scroll = t.widget<CustomScrollView>(list).controller!;
    final offset = scroll.offset;
    await tap(t, find.byTooltip('展开视频'));
    expect(scroll.offset, closeTo(offset, .1));
    expect(t.getTopLeft(list).dy, initialY);
    await tap(t, find.byTooltip('全屏'));
    await tap(t, find.byTooltip('退出全屏'));
    expect(t.widget<CustomScrollView>(list).controller, same(scroll));
    expect(scroll.offset, closeTo(offset, .1));
    p.prefs.toggle(Option.foldPaused, false);
    await t.pumpAndSettle();
    await t.drag(list, const Offset(0, -210));
    await t.pumpAndSettle();
    expect(find.byTooltip('展开视频'), findsNothing);
    await tap(t, find.byTooltip('收起视频'));
    await tap(t, find.text('接着冲'));
    expect(p.playing, isTrue);
    expect(p.position.inSeconds, 20);
    expect(backend.created, 1);
    expect(t.getTopLeft(list).dy, initialY);
  });

  testWidgets('窄屏调速、长按还原、锁定阻止跳转，取消静音恢复原音量', (t) async {
    await mountApp(t, size: const Size(320, 700));
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final p = t.element(surface).read<Playback>();
    await tap(t, find.byTooltip('播放速度'));
    expect(find.byKey(const ValueKey('player-bottom-sheet')), findsOneWidget);
    await tap(t, find.text('1.5×'));
    expect(p.rate, 1.5);
    await p.volume(.42);
    await t.pump();
    await tap(t, find.byTooltip('静音'));
    expect(p.controller!.value.volume, 0);
    await tap(t, find.byTooltip('取消静音'));
    expect(p.controller!.value.volume, closeTo(.42, .001));
    await tap(t, find.byTooltip('全屏'));
    final press = await t.startGesture(t.getCenter(surface));
    await t.pump(const Duration(milliseconds: 750));
    expect(p.rate, 2);
    await press.up();
    await t.pumpAndSettle();
    expect(p.rate, 1.5);
    await tap(t, find.byTooltip('锁定'));
    await t.drag(surface, const Offset(120, 0));
    await t.pumpAndSettle();
    expect(p.position, Duration.zero);
    expect(find.byTooltip('解锁'), findsOneWidget);
    await tap(t, find.byTooltip('解锁'));
    await t.drag(surface, const Offset(120, 0));
    await t.pumpAndSettle();
    expect(p.position, greaterThan(Duration.zero));
  });

  testWidgets('切换全屏中断长按后恢复原倍速，锁定后可以唤回解锁按钮', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final p = t.element(surface).read<Playback>();
    await p.setRate(1.25);
    await tap(t, find.byTooltip('全屏'));
    final hold = await t.startGesture(t.getCenter(surface));
    await t.pump(const Duration(milliseconds: 700));
    expect(p.rate, 2);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(p.rate, 1.25);
    await hold.up();
    await t.pumpAndSettle();
    expect(p.rate, 1.25);
    await tap(t, find.byTooltip('全屏'));
    await tap(t, find.byTooltip('锁定'));
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.byTooltip('解锁'), findsNothing);
    await tap(t, surface);
    expect(find.byTooltip('解锁').hitTestable(), findsOneWidget);
    await tap(t, find.byTooltip('解锁'));
    expect(find.byTooltip('退出全屏').hitTestable(), findsOneWidget);
  });

  testWidgets('全屏锁定键可换侧或隐藏，互动按钮与隐藏后的进度条可独立设置', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final prefs = t.element(surface).read<Preferences>();
    await tap(t, find.byTooltip('全屏'));
    expect(t.getCenter(find.byTooltip('锁定')).dx, lessThan(t.getCenter(surface).dx));
    expect(find.byTooltip('点赞'), findsOneWidget);
    prefs.select(Choice.lockPosition, 1);
    prefs.toggle(Option.fullscreenActions, false);
    await t.pumpAndSettle();
    expect(t.getCenter(find.byTooltip('锁定')).dx, greaterThan(t.getCenter(surface).dx));
    expect(find.byTooltip('点赞'), findsNothing);
    await tap(t, find.byTooltip('锁定'));
    prefs.select(Choice.lockPosition, 2);
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('解锁'));
    expect(find.byTooltip('锁定'), findsNothing);
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.byType(PlayerProgressHint), findsOneWidget);
    prefs.select(Choice.progressHint, 1);
    await t.pumpAndSettle();
    expect(find.byType(PlayerProgressHint), findsNothing);
    await tap(t, surface);
    await tap(t, find.byTooltip('退出全屏'));
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.byType(PlayerProgressHint), findsOneWidget);
  });

  testWidgets('鼠标双击切换全屏，键盘退出，画面尺寸变化和大字体下控件仍可用', (t) async {
    final backend = await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final center = t.getCenter(surface);
    await t.tapAt(center, kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 80));
    await t.tapAt(center, kind: PointerDeviceKind.mouse);
    await t.pumpAndSettle();
    expect(backend.playing, isTrue);
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 690), const Size(695, 320), const Size(1160, 680)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      expect(find.byTooltip('退出全屏').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byTooltip('全屏'), findsOneWidget);
    expect(backend.created, 1);
  });
}
