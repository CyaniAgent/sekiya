import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/motion.dart';
import 'package:sekiya/ui/shell.dart';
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
  testWidgets('关掉预测性返回后不跟手预览，提交手势仍正常返回', (t) async {
    await mountApp(t);
    final prefs = t.element(find.byType(Shell)).read<Preferences>();
    expect(prefs.on(Option.predictiveBack), isTrue);
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    final page = find.byType(WatchPage);
    final route = ModalRoute.of(t.element(page))!;
    await sendBackGesture(t, 'startBackGesture');
    await sendBackGesture(t, 'updateBackGestureProgress', progress: .5);
    expect(route.popGestureInProgress, isTrue);
    await sendBackGesture(t, 'cancelBackGesture');
    await t.pumpAndSettle();

    prefs.toggle(Option.predictiveBack, false);
    await t.pumpAndSettle();
    await sendBackGesture(t, 'startBackGesture');
    await sendBackGesture(t, 'updateBackGestureProgress', progress: .5);
    expect(route.popGestureInProgress, isFalse);
    expect(page, findsOneWidget);
    await sendBackGesture(t, 'commitBackGesture');
    await t.pumpAndSettle();
    expect(page, findsNothing);
  });

  testWidgets('标签和长按菜单用不同触感，关闭全局开关后都不触发', (t) async {
    await mountApp(t);
    final feedback = <Object?>[];
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') feedback.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await t.tap(find.text('动态'));
    await t.pumpAndSettle();
    final tabs = find.byType(TabBar);
    final following = find.descendant(of: tabs, matching: find.text('关注'));
    await t.tap(following);
    await t.pumpAndSettle();
    expect(feedback, ['HapticFeedbackType.lightImpact', 'HapticFeedbackType.selectionClick']);
    await t.fling(find.byType(TabBarView), const Offset(-290, 0), 600);
    await t.pumpAndSettle();
    expect(find.text('动态标题'), findsOneWidget);
    expect(feedback, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.selectionClick',
    ]);
    await t.longPress(find.text('动态标题'));
    await t.pumpAndSettle();
    expect(feedback.last, 'HapticFeedbackType.mediumImpact');
    expect(feedback, hasLength(4));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    t.element(find.byType(Shell)).read<Preferences>().toggle(Option.haptics, false);
    await t.pumpAndSettle();
    await t.longPress(find.text('动态标题'));
    await t.pumpAndSettle();
    expect(feedback, hasLength(4));
  });

  for (final tv in [false, true]) {
    testWidgets('连续关闭多层页面只有一次返回触感，电视所有档位静默 tv=$tv', (t) async {
      await mountApp(t, tv: tv);
      final shell = t.element(find.byType(Shell));
      final events = <Object?>[];
      final messenger = t.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') events.add(call.arguments);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
      if (tv) {
        for (final strength in TouchStrength.values) {
          shell.touch(strength);
        }
      }
      openPage<void>(shell, const Scaffold(body: Text('第一层')));
      await t.pumpAndSettle();
      final next = t.element(find.text('第一层'));
      openPage<void>(next, const Scaffold(body: Text('第二层')));
      await t.pumpAndSettle();
      Navigator.of(t.element(find.text('第二层'))).popUntil((route) => route.isFirst);
      await t.pumpAndSettle();
      expect(find.byType(Shell), findsOneWidget);
      expect(events, tv ? isEmpty : ['HapticFeedbackType.selectionClick']);
    });
  }

  testWidgets('动态卡片长按打开操作底页，关闭后根页面返回首页', (t) async {
    await mountApp(t);
    await t.tap(find.text('动态'));
    await t.pumpAndSettle();
    await t.longPress(find.text('动态标题'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('复制正文'), findsOneWidget);
    expect(find.byType(PostPage), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('动态标题'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('片段 1'), findsOneWidget);
    for (final destination in ['发现', '我的']) {
      await t.tap(find.text(destination));
      await t.pumpAndSettle();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('片段 1'), findsOneWidget);
    }
  });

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
    final video = await mountApp(tester, values: {'preferences': '{"back":0}'});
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

  for (final style in [0, 1]) {
    testWidgets('预测性返回样式 $style 预览与取消不影响播放，提交后才进入小窗', (tester) async {
      final video = await mountApp(
        tester,
        values: {'preferences': '{"back":0,"predictiveBackStyle":$style}'},
      );
      final builder = Theme.of(tester.element(find.byType(Shell)))
          .pageTransitionsTheme
          .builders[TargetPlatform.android];
      expect(
        builder,
        style == 0
            ? isA<PredictiveBackPageTransitionsBuilder>()
            : isA<PredictiveBackFullscreenPageTransitionsBuilder>(),
      );
      await tester.tap(find.text('片段 1'));
      await tester.pumpAndSettle();
      expect(video.playing, isTrue);

      await sendBackGesture(tester, 'startBackGesture');
      await sendBackGesture(tester, 'updateBackGestureProgress', progress: 0.38);
      final route = ModalRoute.of(tester.element(find.byType(WatchPage)))!;
      expect(route.popGestureInProgress, isTrue);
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
  }

  testWidgets('默认返回不保留应用内小窗和解码器', (tester) async {
    final video = await mountApp(tester);
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    expect(video.playing, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsNothing);
    expect(video.disposed, 1);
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
