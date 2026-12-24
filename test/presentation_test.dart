import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/player/mini.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/video_cover.dart';

import 'support.dart';

void main() {
  testWidgets('从搜索结果返回，小窗避开键盘，恢复及再返回复用播放器', (tester) async {
    final video = await mountApp(tester, values: {'preferences': '{"back":0}'});
    await tester.tap(find.byType(SearchBar));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '片段');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(VideoTile).first);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(find.byType(MiniPlayer)).dy, lessThanOrEqualTo(544));
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.byType(MiniPlayer));
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(video.created, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsNothing);
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭小窗'));
    await tester.pumpAndSettle();
    expect(video.disposed, 1);
  });

  testWidgets('电视方向键进入另一分区，返回首页停在原卡片', (tester) async {
    await mountApp(tester, tv: true);
    Future<void> press(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    String? focus() => FocusManager.instance.primaryFocus?.debugLabel;
    await press(LogicalKeyboardKey.arrowDown);
    expect(focus(), '视频 4');
    await press(LogicalKeyboardKey.arrowLeft);
    expect(focus(), '侧栏 · 首页');
    await press(LogicalKeyboardKey.arrowDown);
    expect(focus(), '侧栏 · 动态');
    await press(LogicalKeyboardKey.arrowRight);
    expect(find.text('动态标题'), findsOneWidget);
    await press(LogicalKeyboardKey.arrowLeft);
    expect(focus(), '侧栏 · 动态');
    await press(LogicalKeyboardKey.arrowUp);
    await press(LogicalKeyboardKey.select);
    expect(focus(), '视频 4');
  });

  testWidgets('窄屏大字播放页可以切换弹幕、加入待看并从个人中心重开', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountApp(
      tester,
      size: const Size(320, 640),
      values: {'preferences': '{"theme":2,"autoplay":false}'},
    );
    await tester.tap(find.byType(VideoTile).first);
    await tester.pumpAndSettle();
    expect(find.byTooltip('发滚幕'), findsOneWidget);
    await tester.tap(find.byTooltip('关闭滚幕'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('开启滚幕'), findsOneWidget);
    await tester.ensureVisible(find.text('稍后再看'));
    await tester.tap(find.text('稍后再看'));
    await tester.pumpAndSettle();
    expect(find.text('已加入'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ListTile, '稍后再看'), findsOneWidget);
    final saved = find.descendant(
      of: find.byKey(const ValueKey('saved:video:1')),
      matching: find.text('片段 1'),
    );
    await tester.ensureVisible(saved);
    await tester.pumpAndSettle();
    await tester.tap(saved);
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(find.byTooltip('开启滚幕'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('手机相关推荐新开播放页，关闭小窗策略下逐级返回原视频和首页', (tester) async {
    final video = await mountApp(tester, values: {'preferences': '{"back":1}'});
    await tester.tap(find.byType(VideoTile).first);
    await tester.pumpAndSettle();
    expect(find.text('相关'), findsNothing);
    final next = find.widgetWithText(VideoTile, '片段 2');
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.textContaining('OV2'), findsOneWidget);
    expect(video.created, 2);
    expect(video.disposed, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(tester.widget<WatchPage>(find.byType(WatchPage)).source?.id, '1');
    expect(find.byTooltip('关闭小窗'), findsNothing);
    expect(video.disposed, 2);
    expect(video.events, hasLength(1));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(find.byType(SearchBar), findsOneWidget);
    expect(find.byTooltip('关闭小窗'), findsNothing);
    expect(video.disposed, 3);
    expect(video.events, isEmpty);
  });

  testWidgets('电视首排可进入频道栏，向下返回内容，首频道向左回侧栏', (tester) async {
    await mountApp(tester, tv: true);
    Future<void> key(LogicalKeyboardKey key) async {
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
    }

    await key(LogicalKeyboardKey.arrowUp);
    expect(
      FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TabBar>(),
      isNotNull,
    );
    await key(LogicalKeyboardKey.arrowDown);
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 0');
    await key(LogicalKeyboardKey.arrowUp);
    for (int i = 0; i < 5 && FocusManager.instance.primaryFocus?.debugLabel != '侧栏 · 首页'; i++) {
      await key(LogicalKeyboardKey.arrowLeft);
    }
    expect(FocusManager.instance.primaryFocus?.debugLabel, '侧栏 · 首页');
  });

  testWidgets('宽屏切换统计区和隐藏模式仍可通过侧栏搜索', (tester) async {
    await mountApp(tester, size: const Size(1120, 720));
    expect(find.byType(NavigationRail), findsOneWidget);
    final tile = find.byType(VideoTile).first;
    final prefs = tester.element(tile).read<Preferences>();
    final counts = find.byType(VideoCounts).first;
    final cover = find.byType(VideoCover).first;
    expect(tester.getTopLeft(counts).dy, greaterThan(tester.getBottomLeft(cover).dy));
    prefs.toggle(Option.overlayStats, true);
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(counts).dy, lessThan(tester.getBottomLeft(cover).dy));
    prefs.toggle(Option.showStats, false);
    await tester.pumpAndSettle();
    expect(find.byType(VideoCounts), findsNothing);
    expect(find.text('02:14'), findsNothing);
    await tester.tap(find.byTooltip('搜索'));
    await tester.pumpAndSettle();
    expect(find.byType(SearchPage), findsOneWidget);
  });
}
