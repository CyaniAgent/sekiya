import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/player/watch.dart';

import 'support.dart';

Future<void> sendBackGesture(WidgetTester tester, String method, {double progress = 0}) async {
  final arguments = switch (method) {
    'startBackGesture' || 'updateBackGestureProgress' => <String, Object?>{
      'touchOffset': <double>[progress == 0 ? 5 : 120, 240],
      'progress': progress,
      'swipeEdge': 0,
    },
    _ => null,
  };
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/backgesture',
    const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
    (_) {},
  );
  await tester.pump();
}

void main() {
  testWidgets('首页推荐双列，四个入口切换，游客关注可登录', (tester) async {
    await mountApp(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.getTopLeft(find.text('片段 1')).dy, tester.getTopLeft(find.text('片段 2')).dy);
    expect(
      tester.getTopLeft(find.text('片段 3')).dy,
      greaterThan(tester.getTopLeft(find.text('片段 1')).dy),
    );
    await tester.tap(find.text('动态'));
    await tester.pumpAndSettle();
    expect(find.text('动态标题'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(TabBar), matching: find.text('关注')));
    await tester.pumpAndSettle();
    expect(find.text('登录后查看关注'), findsOneWidget);
    await tester.tap(find.text('发现'));
    await tester.pumpAndSettle();
    expect(find.text('静画标题'), findsOneWidget);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('观看历史'), findsOneWidget);
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    expect(find.text('主题模式'), findsNothing);
    await tester.tap(find.text('外观'));
    await tester.pumpAndSettle();
    expect(find.text('主题模式'), findsOneWidget);
    await tester.tap(find.text('主题模式'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('阴间'));
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(find.text('主题模式'))).brightness, Brightness.dark);
  });

  testWidgets('搜索提交与返回后保留记录', (tester) async {
    await mountApp(tester);
    await tester.tap(find.byType(SearchBar));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '电棍音乐');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.byType(VideoTile), findsWidgets);
    await tester.tap(find.byTooltip('清空'));
    await tester.pumpAndSettle();
    expect(find.text('电棍音乐'), findsOneWidget);
  });

  testWidgets('全屏先回到详情，播放中返回保留同一个小窗，暂停后退出', (tester) async {
    final video = await mountApp(tester);
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(video.playing, isTrue);
    await tester.tap(find.byTooltip('全屏'));
    await tester.pumpAndSettle();
    expect(find.text('简介'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('简介'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    expect(video.playing, isTrue);
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    expect(video.created, 1);
    await tester.tap(find.byTooltip('暂停'));
    await tester.pumpAndSettle();
    expect(video.playing, isFalse);
    expect(video.events[1]?.hasListener, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(video.events[1]?.hasListener ?? false, isFalse);
    expect(video.disposed, 1);
    expect(find.byTooltip('关闭小窗'), findsNothing);
  });

  testWidgets('预测性返回预览与取消不影响播放，提交后才进入小窗', (tester) async {
    final video = await mountApp(tester);
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    expect(video.playing, isTrue);

    await sendBackGesture(tester, 'startBackGesture');
    await sendBackGesture(tester, 'updateBackGestureProgress', progress: 0.38);
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(video.playing, isTrue);
    expect(find.byTooltip('关闭小窗'), findsNothing);

    await sendBackGesture(tester, 'cancelBackGesture');
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(video.playing, isTrue);
    expect(find.byTooltip('关闭小窗'), findsNothing);

    await sendBackGesture(tester, 'startBackGesture');
    await sendBackGesture(tester, 'updateBackGestureProgress', progress: 0.72);
    await tester.pumpAndSettle();
    await sendBackGesture(tester, 'commitBackGesture');
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    expect(video.playing, isTrue);
  });

  testWidgets('TV 遥控器移动、确认、快进与返回焦点', (tester) async {
    final video = await mountApp(tester, tv: true);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.byType(SearchBar), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 1');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 0');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '侧栏 · 首页');
    expect(find.text('首页'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 0');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 1');
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(find.text('简介'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(video.position.inSeconds, 10);
    expect(find.byType(WatchPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(video.events[1]?.hasListener ?? false, isFalse);
    expect(video.playing, isFalse);
    expect(video.disposed, 1);
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 1');
  });
}
