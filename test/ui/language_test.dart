import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/l10n/app_language.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

Future<void> _tap(WidgetTester tester, String text) async {
  final target = find.text(text).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key) async {
  await tester.sendKeyEvent(key);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('英文设置页能用中文找到梗体，切换后搜索框保留原词', (tester) async {
    await mountApp(
      tester,
      values: {
        'preferences': jsonEncode({'language': AppLanguage.english.index}),
      },
    );
    final shell = tester.element(find.byType(Shell));
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '梗体中文');
    await tester.pumpAndSettle();
    await _tap(tester, 'Language');
    await _tap(tester, '梗体中文');
    expect(find.text('界面语言'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).last).controller!.text, '梗体中文');
    expect(shell.l10n.bulletSettings, '滚幕设置');
  });

  testWidgets('手机在外观页切换梗体中文和 English，当前页面即时更新，重开保留选择', (tester) async {
    await mountApp(
      tester,
      values: {
        'preferences': jsonEncode({'language': AppLanguage.simplified.index}),
      },
    );
    final shell = tester.element(find.byType(Shell));
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await _tap(tester, '外观');
    await _tap(tester, '界面语言');
    await _tap(tester, '梗体中文');
    expect(find.text('梗体中文'), findsOneWidget);
    expect(shell.l10n.sendBullet, '发滚幕');
    expect(shell.l10n.clearHistoryQuestion, '清空本机观看历史和进度？');
    final store = await SharedPreferences.getInstance();
    final reopened = Preferences(store, tv: false);
    expect(reopened.value(Choice.language), AppLanguage.meme.index);
    reopened.dispose();
    await _tap(tester, '界面语言');
    await _tap(tester, 'English');
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Theme and colors'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('For you'), findsOneWidget);
    expect(find.text('片段 1'), findsWidgets);
    expect(find.text('测试作者'), findsWidgets);
    expect(find.text('Home'), findsWidgets);
    expect(shell.l10n.showReplies(1), contains('1 reply'));
    expect(shell.l10n.showReplies(2), contains('2 replies'));
    expect(shell.l10n.countText(12345), '12.3K');
    expect(shell.l10n.issue('连接超时，请检查网络后重试'), contains('timed out'));
    expect(shell.l10n.source('默认线路'), 'Default');
    expect(shell.l10n.source('测试线路'), '测试线路');
    expect(tester.takeException(), isNull);
  });

  testWidgets('跟随系统自动切换标准语言，选择梗体中文后独立于设备地区', (tester) async {
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearLocalesTestValue);
    platform.localesTestValue = const [Locale('en', 'US')];
    await mountApp(
      tester,
      values: {
        'preferences': jsonEncode({'language': AppLanguage.system.index}),
      },
    );
    final shell = tester.element(find.byType(Shell));
    expect(find.text('For you'), findsOneWidget);
    platform.localesTestValue = const [Locale('zh', 'CN')];
    await tester.pumpAndSettle();
    expect(find.text('推荐'), findsOneWidget);
    final prefs = shell.read<Preferences>();
    prefs.select(Choice.language, AppLanguage.meme.index);
    await tester.pumpAndSettle();
    expect(find.text('好活'), findsOneWidget);
    platform.localesTestValue = const [Locale('en', 'GB')];
    await tester.pumpAndSettle();
    expect(find.text('好活'), findsOneWidget);
    prefs.select(Choice.language, AppLanguage.simplified.index);
    await tester.pumpAndSettle();
    expect(find.text('推荐'), findsOneWidget);
    expect(find.text('好活'), findsNothing);
  });

  testWidgets('电视遥控器切换梗体中文后保留焦点，切换语言也不重建正在播放的视频', (tester) async {
    final engine = await mountApp(
      tester,
      tv: true,
      size: const Size(960, 540),
      values: {
        'preferences': jsonEncode({'language': AppLanguage.simplified.index}),
      },
    );
    final shell = tester.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    const ok = LogicalKeyboardKey.select;
    await _press(tester, LogicalKeyboardKey.arrowRight);
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await _press(tester, LogicalKeyboardKey.arrowRight);
    await _press(tester, ok);
    expect(find.text('梗体中文'), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.arrowDown);
    await _press(tester, ok);
    expect(prefs.value(Choice.language), AppLanguage.meme.index);
    expect(find.text('滚幕'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 1');
    await _press(tester, ok);
    expect(engine.playing, isTrue);
    expect(find.byTooltip('滚幕设置'), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.arrowRight);
    prefs.select(Choice.language, AppLanguage.english.index);
    await tester.pumpAndSettle();
    expect(engine.created, 1);
    expect(engine.position.inSeconds, 10);
    expect(find.byTooltip('Danmaku settings'), findsOneWidget);
    expect(find.text('片段 2'), findsWidgets);
    await _press(tester, LogicalKeyboardKey.arrowUp);
    expect(find.text('Playback options'), findsWidgets);
    expect(find.text('Default'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(FocusManager.instance.primaryFocus?.debugLabel, '视频 1');
    expect(tester.takeException(), isNull);
  });
}
