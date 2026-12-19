import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/welcome.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('升级不打扰老用户，首次设置中途更改语言后退出仍可继续', () async {
    for (final values in [
      {'preferences': '{"autoplay":false}'},
      {'shelf.guest': '{}'},
      {'downloads.99': <String>[]},
    ]) {
      SharedPreferences.setMockInitialValues(values);
      final store = await SharedPreferences.getInstance();
      expect(await Preferences.beginSetup(store), isFalse);
    }
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    expect(await Preferences.beginSetup(store), isTrue);
    final prefs = Preferences(store, tv: false);
    addTearDown(prefs.dispose);
    prefs.select(Choice.language, 2);
    expect(await Preferences.beginSetup(store), isTrue);
    await prefs.finishSetup();
    expect(await Preferences.beginSetup(store), isFalse);
  });

  testWidgets('OOBE 切换语言后设置播放与角标，完成后再打开启动链接', (t) async {
    final links = StreamController<Uri>();
    addTearDown(links.close);
    links.add(Uri.parse('sekiya://v/12'));
    await mountApp(t, setup: true, links: links.stream);
    final prefs = t.element(find.byType(WelcomePage)).read<Preferences>();
    expect(prefs.value(Choice.language), 1);
    expect(find.byType(WatchPage), findsNothing);
    Future<void> tap(Finder target) async {
      await t.ensureVisible(target);
      await t.tap(target);
      await t.pumpAndSettle();
    }

    await tap(find.text('English'));
    await tap(find.text('Next'));
    await tap(find.byType(SwitchListTile).first);
    await tap(find.text('Unread count'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);
    await tap(find.text('Next'));
    await tap(find.text('Get started'));
    expect(find.byType(WelcomePage), findsNothing);
    final store = await SharedPreferences.getInstance();
    expect(await Preferences.beginSetup(store), isFalse);
    final saved = Preferences(store, tv: false);
    addTearDown(saved.dispose);
    expect(saved.value(Choice.language), 2);
    expect(saved.value(Choice.messageBadge), 2);
    expect(saved.on(Option.autoplay), isFalse);
    expect(saved.on(Option.autoplayLive), isTrue);
    final p = t.element(find.byType(WatchPage)).read<Playback>();
    expect(p.item?.id, '12');
    expect(p.ready, isTrue);
    expect(p.playing, isFalse);
  });

  testWidgets('小屏可跳过，TV 可直接用遥控器完成首次设置', (t) async {
    await mountApp(t, setup: true, size: const Size(320, 480));
    await t.tap(find.text('跳过'));
    await t.pumpAndSettle();
    expect(find.byType(Shell), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await mountApp(t, setup: true, tv: true);
    expect(find.text('Sekiya TV'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(find.text('开始使用'), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.select);
    await t.pumpAndSettle();
    expect(find.byType(Shell), findsOneWidget);
  });
}
