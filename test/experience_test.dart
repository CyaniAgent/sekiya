import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/discovery.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/timeline.dart';

import 'support.dart';

void main() {
  testWidgets('输入改变立即撤下旧结果，换词保留分类，历史支持删除、取消清空和无痕', (tester) async {
    await mountApp(tester);
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byType(SearchBar));
    final field = find.byType(TextField).last;
    final context = tester.element(find.byType(SearchPage));
    final shelf = context.read<Shelf>();
    final prefs = context.read<Preferences>();
    Future<void> submit(String word) async {
      await tester.enterText(field, word);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    await submit('  初次搜索  ');
    expect(find.byType(VideoTile), findsWidgets);
    await tap(find.text('动态'));
    expect(find.byType(TimelineTile), findsOneWidget);
    await tester.enterText(field, '换词');
    await tester.pumpAndSettle();
    expect(find.byType(TimelineTile), findsNothing);
    await tap(find.byTooltip('搜索'));
    expect(find.byType(TimelineTile), findsOneWidget);
    await tester.enterText(field, '');
    await tester.pumpAndSettle();
    expect(shelf.queries, ['换词', '初次搜索']);
    await tap(find.byTooltip('编辑搜索历史'));
    await tap(find.byTooltip('删除 换词'));
    expect(shelf.queries, ['初次搜索']);
    await tap(find.byTooltip('清除搜索历史'));
    await tap(find.text('取消'));
    expect(shelf.queries, ['初次搜索']);
    prefs.toggle(Option.privateMode, true);
    await tester.pumpAndSettle();
    expect(find.text('初次搜索'), findsNothing);
    await submit('无痕词');
    expect(shelf.queries, ['初次搜索']);
    await tap(find.byTooltip('清空'));
    prefs.toggle(Option.privateMode, false);
    await tester.pumpAndSettle();
    await tap(find.byTooltip('清除搜索历史'));
    await tap(find.text('清除'));
    expect(shelf.queries, isEmpty);
  });

  testWidgets('标签跟手横滑，到边界后继续拖动不会切换主页面', (tester) async {
    await mountApp(tester);
    final prefs = tester.element(find.byType(NavigationBar)).read<Preferences>();
    Future<void> drag(double dx) async {
      await tester.dragFrom(const Offset(190, 330), Offset(dx, 0));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('动态'));
    await tester.pumpAndSettle();
    await drag(-310);
    expect(find.byType(TimelineTile), findsOneWidget);
    await drag(-275);
    expect(find.byType(TimelineTile), findsOneWidget);
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 1);
    prefs.setOrder([0, 1, 3, 2]);
    await tester.pumpAndSettle();
    await drag(-270);
    expect(find.byType(TimelineTile), findsOneWidget);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await drag(255);
    expect(find.text('观看历史'), findsOneWidget);
  });

  testWidgets('宽屏设置双栏，切换分组保留已选项，窄屏返回目录', (tester) async {
    await mountApp(tester, size: const Size(1150, 700));
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    await tap(find.byTooltip('个人中心'));
    await tap(find.byTooltip('设置'));
    expect(
      tester.getTopLeft(find.text('外观')).dx,
      lessThan(tester.getTopLeft(find.text('主题模式')).dx),
    );
    await tap(find.text('播放'));
    await tap(find.text('自动播放'));
    await tap(find.text('滚幕'));
    expect(find.text('自动播放'), findsNothing);
    await tap(find.text('播放'));
    expect(
      tester.widget<SwitchListTile>(find.widgetWithText(SwitchListTile, '自动播放')).value,
      isFalse,
    );
    tester.view.physicalSize = const Size(375, 700);
    await tester.pumpAndSettle();
    expect(find.text('自动播放'), findsNothing);
    await tester.ensureVisible(find.text('搜索'));
    await tester.pumpAndSettle();
    await tap(find.text('搜索'));
    expect(find.text('记录搜索历史'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('外观'), findsOneWidget);
  });

  testWidgets('窄屏深色大字及横屏，长搜索词与静画、动态布局可以操作', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.8;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountApp(
      tester,
      size: const Size(320, 680),
      values: {'preferences': '{"theme":2,"navigation":1}'},
    );
    await tester.tap(find.text('发现'));
    await tester.pumpAndSettle();
    expect(find.byType(DiscoveryTile), findsOneWidget);
    await tester.tap(find.byTooltip('搜索'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '长关键字' * 24);
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('清空'));
    await tester.pumpAndSettle();
    expect(find.text('搜索历史'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('动态'));
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(740, 360);
    await tester.pumpAndSettle();
    expect(find.byType(TimelineTile), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('电视设置可用方向键进入分类并调整选项', (tester) async {
    await mountApp(tester, tv: true);
    await tester.tap(find.byTooltip('设置'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('电视每行卡片数'), findsOneWidget);
  });
  testWidgets('动态点评论直接进评论，正文可左右切回，横屏同时显示两侧', (tester) async {
    await mountApp(tester);
    await tester.tap(find.text('动态'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.mode_comment_outlined));
    await tester.pumpAndSettle();
    expect(find.text('动态详情'), findsOneWidget);
    expect(find.text('前排空着，来坐坐捏'), findsOneWidget);
    await tester.dragFrom(const Offset(80, 330), const Offset(280, 0));
    await tester.pumpAndSettle();
    expect(find.text('动态标题'), findsOneWidget);
    tester.view.physicalSize = const Size(1152, 720);
    await tester.pumpAndSettle();
    expect(
      tester.getCenter(find.text('动态标题')).dx,
      lessThan(tester.getCenter(find.text('前排空着，来坐坐捏')).dx),
    );
  });
}
