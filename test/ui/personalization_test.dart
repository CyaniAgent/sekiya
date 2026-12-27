import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/personalization.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

void main() {
  test('播放器外观恢复工具栏和全屏控件，保留后台播放偏好', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = Preferences(await SharedPreferences.getInstance(), tv: false);
    const buttons = [
      Option.playerListenButton,
      Option.playerHomeButton,
      Option.playerPipButton,
      Option.playerBulletSettings,
      Option.fullscreenActions,
      Option.fullscreenClock,
      Option.fullscreenCapture,
    ];
    for (final option in buttons) {
      prefs.toggle(option, false);
    }
    prefs.select(Choice.lockPosition, 2);
    prefs.select(Choice.progressHint, 3);
    final saved = prefs.snapshot();
    prefs.applyLook({}, group: LookGroup.player);
    for (final option in buttons) {
      expect(prefs.on(option), isTrue);
    }
    prefs.toggle(Option.backgroundAudio, true);
    prefs.applyLook(saved, group: LookGroup.player);
    for (final option in buttons) {
      expect(prefs.on(option), isFalse);
    }
    expect(prefs.value(Choice.lockPosition), 2);
    expect(prefs.value(Choice.progressHint), 3);
    expect(prefs.on(Option.backgroundAudio), isTrue);
  });

  test('兼容旧版导航偏好，恢复原有设置时保留隐私项和账号数据', () async {
    SharedPreferences.setMockInitialValues({
      'preferences': jsonEncode({
        'labels': false,
        'hideBars': false,
        'looks': {
          '晚间': {
            'labels': false,
            'hideBars': true,
            'customSeed': 0x2468ac,
            'motionSpeed': 140,
            'heroGallery': false,
            'channels': ['latest', 'popular'],
            'startTab': Feed.home.indexOf(Feed.latest),
          },
        },
      }),
    });
    final store = await SharedPreferences.getInstance();
    final prefs = Preferences(store, tv: false);
    prefs.toggle(Option.privateMode, true);
    prefs.setFilter('本机屏蔽词');
    expect(prefs.bottomLabels, NavigationDestinationLabelBehavior.alwaysHide);
    expect(prefs.on(Option.railLabels), isFalse);
    expect(prefs.on(Option.hideBottomBar), isFalse);
    expect(prefs.on(Option.hideSearchBar), isFalse);
    final serialized = jsonEncode(prefs.snapshot());
    expect(serialized, isNot(contains('privateMode')));
    expect(serialized, isNot(contains('本机屏蔽词')));
    prefs.reset();
    final restored = Preferences(store, tv: false);
    expect(restored.savedLooks.keys, ['晚间']);
    restored.toggle(Option.privateMode, true);
    restored.setFilter('本机');
    restored.applyLook({
      ...restored.savedLooks['晚间']!,
      'filter': '',
      'privateMode': false,
      'autoLive': true,
    });
    expect(restored.seed.toARGB32(), 0xff2468ac);
    expect(restored.firstChannel, Feed.latest);
    expect(restored.channels, [Feed.latest, Feed.popular]);
    expect(restored.on(Option.heroGallery), isFalse);
    expect(restored.on(Option.privateMode), isTrue);
    expect(restored.on(Option.autoLive), isFalse);
    expect(restored.filter, '本机');
    restored.applyLook({}, group: LookGroup.movement);
    expect(restored.on(Option.heroGallery), isTrue);
    expect(restored.value(Choice.motionSpeed), 100);
    expect(restored.firstChannel, Feed.latest);
    expect(restored.bottomLabels, NavigationDestinationLabelBehavior.alwaysHide);
    expect(restored.on(Option.hideBottomBar), isTrue);
    restored.select(Choice.bottomLabels, 1);
    restored.toggle(Option.hideSearchBar, false);
    final reopened = Preferences(store, tv: false);
    expect(reopened.bottomLabels, NavigationDestinationLabelBehavior.onlyShowSelected);
    expect(reopened.on(Option.hideSearchBar), isFalse);
    expect(reopened.on(Option.hideBottomBar), isTrue);
  });

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  testWidgets('自定义颜色可直接保存，恢复本页默认值支持撤销', (tester) async {
    await mountApp(tester);
    final shell = tester.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await tap(tester, '外观');
    await tap(tester, '自定义主题色');
    await tester.enterText(find.byType(TextField).last, 'xy');
    await tester.pump();
    expect(find.text('输入 6 位十六进制色值'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, '#2468AC');
    await tester.pump();
    await tap(tester, '应用');
    expect(prefs.seed.toARGB32(), 0xff2468ac);
    expect(prefs.on(Option.dynamicColor), isFalse);
    expect(find.byTooltip('个性化方案'), findsNothing);
    expect(find.text('恢复以前保存的设置'), findsNothing);
    prefs.setChannels([Feed.latest, Feed.recommended]);
    await tap(tester, '恢复本页默认值');
    expect(prefs.channels, [Feed.latest, Feed.recommended]);
    expect(prefs.value(Choice.customSeed), -1);
    await tap(tester, '撤销');
    expect(prefs.seed.toARGB32(), 0xff2468ac);
  });

  testWidgets('底栏文字三种模式可选，底栏和首页搜索栏分别响应滚动', (tester) async {
    await mountApp(tester);
    final shell = tester.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await tap(tester, '导航与首页');
    for (final (label, expected) in [
      ('始终隐藏', NavigationDestinationLabelBehavior.alwaysHide),
      ('始终显示', NavigationDestinationLabelBehavior.alwaysShow),
      ('仅选中时显示', NavigationDestinationLabelBehavior.onlyShowSelected),
    ]) {
      await tap(tester, '底栏文字');
      await tap(tester, label);
      expect(prefs.bottomLabels, expected);
      expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).labelBehavior, expected);
    }
    final preview = find.byType(NavigationDestination).last;
    await tester.ensureVisible(preview);
    await tester.pumpAndSettle();
    await tester.tap(preview);
    await tester.pumpAndSettle();
    expect(tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex, 3);
    await tap(tester, '滚动时隐藏底栏');
    for (var i = 0; i < 2; i++) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    final bar = find.byType(NavigationBar);
    final search = find.byType(SearchBar);
    final list = find.byType(CustomScrollView).first;
    expect(tester.widget<NavigationBar>(bar).selectedIndex, 0);
    expect(
      tester.widget<NavigationBar>(bar).labelBehavior,
      NavigationDestinationLabelBehavior.onlyShowSelected,
    );
    final bottomY = tester.getTopLeft(bar).dy;
    final searchY = tester.getTopLeft(search).dy;
    await tester.drag(list, const Offset(0, -240));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, bottomY);
    expect(tester.getTopLeft(search).dy, lessThan(0));
    await tester.drag(list, const Offset(0, 180));
    await tester.pumpAndSettle();
    prefs.toggle(Option.hideSearchBar, false);
    prefs.toggle(Option.hideBottomBar, true);
    await tester.pumpAndSettle();
    await tester.drag(list, const Offset(0, -260));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(search).dy, searchY);
    expect(tester.getTopLeft(bar).dy, greaterThanOrEqualTo(844));
    prefs.toggle(Option.hideBottomBar, false);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, bottomY);
    expect(tester.getTopLeft(search).dy, searchY);
  });

  testWidgets('首页顶部的收栏距离遵循灵敏度设置，反向滚动恢复两栏', (tester) async {
    await mountApp(tester, values: {'preferences': '{"barThreshold":12,"animateBars":false}'});
    final bar = find.byType(NavigationBar);
    final search = find.byType(SearchBar);
    final scroll = tester.widget<CustomScrollView>(find.byType(CustomScrollView).first).controller!;
    final top = tester.getTopLeft(bar).dy;
    scroll.jumpTo(16);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, greaterThanOrEqualTo(844));
    expect(tester.getTopLeft(search).dy, lessThan(0));
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, top);
    final prefs = tester.element(find.byType(Shell)).read<Preferences>();
    prefs.select(Choice.barThreshold, 80);
    await tester.pumpAndSettle();
    scroll.jumpTo(60);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, top);
    scroll.jumpTo(150);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, greaterThanOrEqualTo(844));
  });

  testWidgets('频道排序和隐藏同步生效，保留最后一个频道且可重新添加', (tester) async {
    await mountApp(tester);
    final shell = tester.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    openPage<void>(shell, const ChannelEditor());
    await tester.pumpAndSettle();
    for (final name in ['上移好活', '隐藏好活', '隐藏新鲜活', '隐藏分区', '隐藏热门整活']) {
      await tester.tap(find.byTooltip(name));
      await tester.pumpAndSettle();
    }
    expect(prefs.channels, [Feed.live]);
    expect(prefs.firstChannel, Feed.live);
    await tester.tap(find.byTooltip('隐藏直播'));
    await tester.pumpAndSettle();
    expect(prefs.channels, [Feed.live]);
    await tap(tester, '分区');
    await tap(tester, '分区');
    expect(prefs.channels, [Feed.live, Feed.sections]);
    expect(prefs.firstChannel, Feed.sections);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('好活'), findsNothing);
    expect(find.text('分区'), findsOneWidget);
  });

  testWidgets('设置按用途分组，消息预览与聊天室在一起，旧快捷短语不可搜索', (t) async {
    await mountApp(
      t,
      values: {'preferences': '{"quickBullets":true,"chatCompact":true,"messagePreview":false}'},
    );
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    openPage<void>(shell, const SettingsPage());
    await t.pumpAndSettle();
    for (final heading in ['界面与导航', '账号与消息', '播放与内容', '系统']) {
      expect(find.text(heading), findsOneWidget);
    }
    await tap(t, '消息与聊天');
    expect(find.text('消息入口角标'), findsOneWidget);
    expect(find.text('聊天室设置'), findsOneWidget);
    await tap(t, '紧凑排列消息');
    expect(prefs.on(Option.chatCompact), isFalse);
    expect(prefs.on(Option.messagePreview), isFalse);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('搜索设置'));
    await t.pumpAndSettle();
    final input = find.byType(TextField).last;
    await t.enterText(input, '紧凑排列');
    await t.pumpAndSettle();
    expect(find.text('消息与聊天 · 聊天室设置'), findsOneWidget);
    expect(find.text('紧凑排列消息'), findsOneWidget);
    await t.enterText(input, '添加账号');
    await t.pumpAndSettle();
    expect(find.text('账号管理 · OTTOhub'), findsOneWidget);
    expect(find.widgetWithText(ListTile, '添加账号'), findsOneWidget);
    await t.enterText(input, '快捷语');
    await t.pumpAndSettle();
    expect(find.text('编辑常用语'), findsNothing);
    expect(find.textContaining('滚幕快捷语'), findsNothing);
    expect(find.byType(SwitchListTile), findsNothing);
    for (final term in ['预加载下一页', '预测性加载']) {
      await t.enterText(input, term);
      await t.pumpAndSettle();
      final toggle = find.widgetWithText(SwitchListTile, '预测性加载');
      expect(toggle, findsOneWidget);
      final before = prefs.on(Option.preloadPage);
      expect(t.widget<SwitchListTile>(toggle).value, before);
      await t.tap(toggle);
      await t.pumpAndSettle();
      expect(prefs.on(Option.preloadPage), !before);
    }
  });

  testWidgets('搜索小窗始终能启用，停用隐藏相关项，重置看图不影响小窗', (t) async {
    await mountApp(t);
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    openPage<void>(shell, const SettingsPage());
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('搜索设置'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '小窗');
    await t.pumpAndSettle();
    expect(find.text('播放 · 播放小窗'), findsOneWidget);
    expect(find.text('小窗宽度'), findsNothing);
    expect(find.text('播放器与小窗'), findsNothing);
    await tap(t, '从播放页返回');
    await tap(t, '始终转为小窗');
    expect(prefs.back, ReturnMode.minimize);
    expect(find.text('播放器与小窗'), findsOneWidget);
    expect(find.text('小窗宽度'), findsOneWidget);
    prefs.select(Choice.miniWidth, 80);
    prefs.applyLook({}, group: LookGroup.viewer);
    expect(prefs.value(Choice.miniWidth), 80);
    await tap(t, '从播放页返回');
    await tap(t, '始终停止播放');
    expect(find.text('小窗宽度'), findsNothing);
    expect(find.text('播放器与小窗'), findsNothing);
    expect(find.text('从播放页返回'), findsOneWidget);
  });

  testWidgets('搜索设置可直接修改开关，切回分组保持一致', (tester) async {
    await mountApp(tester);
    final shell = tester.element(find.byType(Shell));
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('搜索设置'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'hero');
    await tester.pumpAndSettle();
    await tap(tester, '视频封面');
    expect(shell.read<Preferences>().on(Option.heroVideo), isFalse);
    expect(shell.read<Preferences>().on(Option.heroGallery), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, '动效与交互');
    expect(find.text('预览当前页面过渡'), findsOneWidget);
    await tap(tester, '预览封面动效');
    expect(find.text('动效预览'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap(tester, '动效风格');
    await tap(tester, '减少动态效果');
    expect(find.text('已减少动态效果'), findsOneWidget);
    expect(find.text('导航栏收起动画'), findsNothing);
    expect(find.text('视频封面'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('设置'), findsOneWidget);
  });

  testWidgets('高密度深色、大字、横向和桌面缩放，导航选项与卡片无溢出', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountApp(
      tester,
      size: const Size(320, 690),
      values: {
        'preferences': '{"theme":2,"titleLines":3,"density":160,"titleSize":18,"overlayStats":true,"cardRadius":28}',
      },
    );
    final shell = tester.element(find.byType(Shell));
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await tap(tester, '导航与首页');
    for (final size in [const Size(375, 720), const Size(760, 360), const Size(1150, 750)]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
