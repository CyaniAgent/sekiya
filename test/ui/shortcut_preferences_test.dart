import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/app_language.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/feeds.dart';
import 'package:sekiya/ui/main_navigation.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/shortcut_editor.dart';
import 'package:sekiya/ui/video_cover.dart';
import 'package:sekiya/ui/video_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

Future<void> _tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  test('移除视频屏蔽快捷入口时保留当前排序和旧外观方案的隐藏选择', () async {
    SharedPreferences.setMockInitialValues({
      'preferences': jsonEncode({
        'profileShortcuts': ['studio', 'filters', 'search'],
        'looks': {
          '极简': {
            'profileShortcuts': ['filters', 'messages'],
          },
        },
      }),
    });
    final prefs = Preferences(await SharedPreferences.getInstance(), tv: false);
    addTearDown(prefs.dispose);
    expect(prefs.profileShortcuts, [ProfileShortcut.studio, ProfileShortcut.search]);
    prefs.applyLook(prefs.savedLooks['极简']!);
    expect(prefs.profileShortcuts, isEmpty);
    expect(prefs.snapshot()['profileShortcuts'], isEmpty);
  });

  testWidgets('我的和快捷入口不再显示视频屏蔽，设置中仍能管理原有规则', (t) async {
    await mountApp(
      t,
      size: const Size(1024, 800),
      values: {
        'preferences': '{"startDestination":3,"profileShortcuts":["filters"],"showStudio":false}',
      },
    );
    final shell = t.element(find.byType(Shell));
    final l = shell.l10n;
    expect(shell.read<Preferences>().profileShortcuts, isEmpty);
    expect(find.text(l.videoFilters), findsNothing);
    expect(find.byKey(const ValueKey(Choice.profileSplit)), findsNothing);
    shell.read<Shelf>().changeRule(BlockType.keyword, '已保存的关键词');
    await _tap(t, find.byTooltip(l.settings));
    await _tap(t, find.text(l.privacy));
    expect(find.text(l.videoFilters), findsOneWidget);
    expect(find.text(l.localRules(1)), findsOneWidget);
    await _tap(t, find.text(l.videoRules));
    expect(find.byType(VideoRulesPage), findsOneWidget);
    expect(find.text('已保存的关键词'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await _tap(t, find.text(l.profileShortcuts));
    expect(find.byType(ShortcutPage), findsOneWidget);
    expect(find.text(l.videoFilters), findsNothing);
  });

  test('升级移除个人中心的消息按钮时不恢复用户已隐藏的其它快捷入口', () async {
    SharedPreferences.setMockInitialValues({'preferences': '{"profileShortcuts":["messages"]}'});
    final prefs = Preferences(await SharedPreferences.getInstance(), tv: false);
    addTearDown(prefs.dispose);
    expect(prefs.profileShortcuts, isEmpty);
  });

  test('升级时保留旧隐藏状态，电视侧栏与个人入口从此独立，非法列表自动回退', () async {
    SharedPreferences.setMockInitialValues({
      'preferences': jsonEncode({
        'showHistory': false,
        'showSaved': false,
        'order': [0, 1],
        'fullscreenShortcuts': ['like', 'like', 'obsolete', 3, 'watchLater'],
      }),
    });
    final store = await SharedPreferences.getInstance();
    final old = Preferences(store, tv: true);
    expect(old.order, [3, 0, 1, 2]);
    expect(old.profileShortcuts, [ProfileShortcut.offline, ProfileShortcut.favorites]);
    expect(old.on(Option.showHistoryPreview), isFalse);
    expect(old.on(Option.showSavedPreview), isFalse);
    expect(old.on(Option.tvHistory), isFalse);
    expect(old.fullscreenShortcuts, [FullscreenShortcut.like, FullscreenShortcut.watchLater]);
    old.setProfileShortcuts(ProfileShortcut.defaults);
    old.toggle(Option.tvSaved, true);
    final updated = Preferences(store, tv: true);
    expect(updated.profileShortcuts, ProfileShortcut.defaults);
    expect(updated.on(Option.tvHistory), isFalse);
    expect(updated.on(Option.tvSaved), isTrue);
    expect(updated.on(Option.showSavedPreview), isFalse);
    updated.setProfileShortcuts([]);
    updated.setOrder([1, 3]);
    updated.select(Choice.startDestination, Preferences.lastPage);
    updated.rememberDestination(3);
    expect(updated.initialDestination, 3);
    updated.toggle(Option.privateMode, true);
    expect(updated.initialDestination, 1);
    updated.rememberDestination(1);
    updated.toggle(Option.privateMode, false);
    final reopened = Preferences(store, tv: true);
    expect(reopened.initialDestination, 3);
    expect(reopened.profileShortcuts, isEmpty);
    reopened.reset();
    expect(reopened.order, [3, 0, 1, 2]);
    expect(reopened.profileShortcuts, ProfileShortcut.defaults);
    expect(reopened.value(Choice.language), AppLanguage.meme.index);
  });

  testWidgets('隐藏启动页后回到可见页，横滑停留在当前页，底栏可以切换', (t) async {
    await mountApp(t, values: {'preferences': '{"startDestination":1,"timelineTab":1}'});
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    expect(find.text('动态标题'), findsOneWidget);
    openPage<void>(shell, const ShortcutPage(ShortcutArea.navigation));
    await t.pumpAndSettle();
    await _tap(t, find.byTooltip('隐藏动态'));
    await _tap(t, find.byTooltip('隐藏发现'));
    expect(prefs.order, [0, 3]);
    expect(prefs.startDestination, 0);
    final bar = t.widget<MainBottomBar>(find.byType(MainBottomBar));
    expect(bar.selected, 0);
    expect(
      t
          .widget<IconButton>(find.byWidgetPredicate((w) => w is IconButton && w.tooltip == '隐藏我的'))
          .onPressed,
      isNull,
    );
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(NavigationDestination), findsNWidgets(2));
    expect(find.text('片段 1'), findsOneWidget);
    await _tap(t, find.text('我的'));
    await t.dragFrom(const Offset(55, 620), const Offset(260, 0));
    await t.pumpAndSettle();
    expect(find.text('片段 1'), findsNothing);
    expect(t.widget<MainBottomBar>(find.byType(MainBottomBar)).selected, 3);
    await _tap(t, find.byType(NavigationDestination).first);
    expect(find.text('片段 1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('个人页自选冷藏、搜索、稍后再看入口，隐藏快捷区不会删除预览和待看记录', (t) async {
    await mountApp(t, values: {'preferences': '{"startDestination":3,"profileColumns":2}'});
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    final shelf = shell.read<Shelf>();
    shelf.toggle(const Entry(kind: Kind.video, id: '55', title: '排队中'));
    prefs.setProfileShortcuts([
      ProfileShortcut.favorites,
      ProfileShortcut.search,
      ProfileShortcut.saved,
    ]);
    await t.pumpAndSettle();
    expect(t.getCenter(find.text('我的冷藏')).dx, lessThan(t.getCenter(find.text('搜索')).dx));
    final shortcut = find.widgetWithText(IconAction, '稍后再看');
    expect(t.getCenter(find.text('我的冷藏')).dy, lessThan(t.getCenter(shortcut).dy));
    await _tap(t, find.text('搜索'));
    expect(find.byType(SearchPage), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    prefs.setProfileShortcuts([]);
    await t.pumpAndSettle();
    expect(find.text('我的冷藏'), findsNothing);
    expect(find.text('排队中'), findsOneWidget);
    expect(find.byTooltip('设置'), findsOneWidget);
    prefs.toggle(Option.privateMode, true);
    await t.pumpAndSettle();
    expect(find.text('排队中'), findsNothing);
    expect(shelf.saved.single.title, '排队中');
  });

  testWidgets('全屏互动保留指定顺序，稍后再看可以来回切换', (t) async {
    await mountApp(
      t,
      values: {'preferences': '{"fullscreenShortcuts":["watchLater","favorite"],"hideDelay":0}'},
    );
    final shell = t.element(find.byType(Shell));
    await _tap(t, find.text('片段 1'));
    await _tap(t, find.byTooltip('全屏'));
    expect(find.byTooltip('点赞'), findsNothing);
    final save = find.byTooltip(shell.l10n.saveForLater);
    expect(t.getCenter(save).dx, lessThan(t.getCenter(find.byTooltip('冷藏')).dx));
    await _tap(t, save);
    expect(shell.read<Shelf>().saved.single.id, '1');
    await _tap(t, find.byTooltip(shell.l10n.removeSaved));
    expect(shell.read<Shelf>().saved, isEmpty);
  });

  testWidgets('搜索默认栏目对历史与自动聚焦各自生效，视频卡片可以只保留时长', (t) async {
    await mountApp(
      t,
      values: {
        'preferences': '{"showViews":false,"showLikes":false,"showDate":false,"searchTab":3,"searchFocus":false,"showSearchHistory":false}',
      },
    );
    final shell = t.element(find.byType(Shell));
    shell.read<Shelf>().search('原来的搜索词');
    expect(find.byType(VideoCounts), findsNothing);
    expect(find.text('02:14'), findsWidgets);
    shell.read<Preferences>().toggle(Option.showDuration, false);
    await t.pumpAndSettle();
    expect(find.text('02:14'), findsNothing);
    openPage<void>(shell, const SearchPage());
    await t.pumpAndSettle();
    final field = t.widget<TextField>(find.byType(TextField).last);
    expect(field.focusNode!.hasFocus, isFalse);
    expect(field.decoration!.hintText, contains('用户'));
    expect(find.text('原来的搜索词'), findsNothing);
    expect(shell.read<Shelf>().queries, ['原来的搜索词']);
    shell.read<Preferences>().toggle(Option.showSearchHistory, true);
    await t.pumpAndSettle();
    expect(find.text('原来的搜索词'), findsOneWidget);
  });

  testWidgets('重复点当前导航仅影响眼前频道，顶端刷新可选', (t) async {
    final calls = <String>[];
    await mountApp(
      t,
      values: {'preferences': '{"hideBottomBar":false,"retapAction":0}'},
      client: fakeApi(
        handler: (r) async {
          calls.add(r.url.path);
          return response({
            'video_list': List.generate(20, (i) => video(i + 1)),
            'total_count': 20,
          });
        },
      ),
    );
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    final bar = find.byType(NavigationDestination).first;
    final list = find.byType(CustomScrollView).first;
    double offset() => t.widget<CustomScrollView>(list).controller!.offset;
    await t.drag(list, const Offset(0, -300));
    await t.pumpAndSettle();
    final original = offset();
    expect(original, greaterThan(150));
    await _tap(t, bar);
    expect(offset(), original);
    prefs.select(Choice.retapAction, 2);
    await _tap(t, find.text('热门整活'));
    await t.drag(list, const Offset(0, -240));
    await t.pumpAndSettle();
    expect(offset(), greaterThan(100));
    final before = calls.length;
    await _tap(t, bar);
    expect(offset(), 0);
    expect(calls.length, before);
    await _tap(t, bar);
    expect(calls.length, before + 1);
    expect(calls.last, contains('popular'));
    await _tap(t, find.text('好活'));
    expect(offset(), original);
  });

  testWidgets('电视遥控器可连续排序、移除、找回快捷入口，焦点始终留在编辑器', (t) async {
    await mountApp(t, tv: true);
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    openPage<void>(shell, const ShortcutPage(ShortcutArea.profile));
    await t.pumpAndSettle();
    Future<void> key(LogicalKeyboardKey k) async {
      await t.sendKeyEvent(k);
      await t.pumpAndSettle();
    }

    await key(LogicalKeyboardKey.select);
    expect(prefs.profileShortcuts[1], ProfileShortcut.history);
    await key(LogicalKeyboardKey.select);
    expect(prefs.profileShortcuts[2], ProfileShortcut.history);
    await key(LogicalKeyboardKey.arrowRight);
    await key(LogicalKeyboardKey.select);
    expect(prefs.profileShortcuts, isNot(contains(ProfileShortcut.history)));
    expect(
      FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ShortcutPage>(),
      isNotNull,
    );
    await key(LogicalKeyboardKey.select);
    expect(prefs.profileShortcuts.last, ProfileShortcut.history);
    expect(t.takeException(), isNull);
  });

  testWidgets('电视只显示自选冷藏入口，游客可用频道键切换并从原处登录', (t) async {
    await mountApp(
      t,
      tv: true,
      values: {
        'preferences': '{"tvHistory":false,"tvSaved":false,"tvFavorites":true,"favoriteTab":1}',
      },
    );
    expect(find.byTooltip('我的冷藏'), findsOneWidget);
    expect(find.byTooltip('离线缓存'), findsNothing);
    await _tap(t, find.byTooltip('我的冷藏'));
    expect(find.text('登录后查看冷藏动态'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.channelDown, platform: 'android');
    await t.pumpAndSettle();
    expect(find.text('登录后查看冷藏视频'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    await t.pumpAndSettle();
    expect(find.text('不是好汉？点我注册'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('登录后查看冷藏视频'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('电视缩短侧栏，在默认动态页退回侧栏后仍能访问设置', (t) async {
    await mountApp(
      t,
      tv: true,
      values: {
        'preferences': '{"order":[1,3],"startDestination":1,"timelineTab":1,"tvHistory":false,"tvSaved":false}',
      },
    );
    expect(t.widget<FeedView>(find.byType(FeedView).first).feed, Feed.posts);
    expect(find.byTooltip('首页'), findsNothing);
    expect(find.byTooltip('观看历史'), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '侧栏 · 动态');
    for (var i = 0; i < 2; i++) {
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await t.pumpAndSettle();
    }
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(find.byType(SettingsPage), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
