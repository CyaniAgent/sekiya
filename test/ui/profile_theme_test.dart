import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/profile.dart';

import '../support.dart';

const _buttonKey = ValueKey('profile-theme-mode');

Future<void> _openProfile(WidgetTester tester, {bool tv = false}) async {
  await tester.tap(tv ? find.byTooltip('我的').first : find.text('我的'));
  await tester.pumpAndSettle();
}

Preferences _prefs(WidgetTester tester) =>
    tester.element(find.byType(ProfilePage, skipOffstage: false)).read<Preferences>();

IconData _icon(WidgetTester tester) => tester
    .widget<Icon>(find.descendant(of: find.byKey(_buttonKey), matching: find.byType(Icon)).first)
    .icon!;

Future<void> _tapButton(WidgetTester tester) async {
  await tester.tap(find.byKey(_buttonKey));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('主题快捷按钮按三态循环，并保留跟随系统的响应', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await mountApp(tester, values: {'preferences': '{"language":0}'});
    await _openProfile(tester);

    expect(find.byTooltip('主题模式：跟随系统'), findsOneWidget);
    expect(_icon(tester), Icons.brightness_auto_outlined);
    await _tapButton(tester);
    expect(_prefs(tester).theme, ThemeMode.light);
    expect(_icon(tester), Icons.light_mode_outlined);
    expect(find.byTooltip('主题模式：浅色'), findsOneWidget);

    await _tapButton(tester);
    expect(_prefs(tester).theme, ThemeMode.dark);
    expect(_icon(tester), Icons.dark_mode_outlined);
    expect(find.byTooltip('主题模式：深色'), findsOneWidget);

    await _tapButton(tester);
    expect(_prefs(tester).theme, ThemeMode.system);
    expect(_icon(tester), Icons.brightness_auto_outlined);
    expect(find.byTooltip('主题模式：跟随系统'), findsOneWidget);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(ProfilePage, skipOffstage: false))).brightness,
      Brightness.dark,
    );
    expect(_prefs(tester).theme, ThemeMode.system);
    expect(_icon(tester), Icons.brightness_auto_outlined);
  });

  testWidgets('固定主题不随系统明暗变化，切回跟随系统后恢复响应', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await mountApp(tester, values: {'preferences': '{"language":0}'});
    await _openProfile(tester);
    expect(_icon(tester), Icons.brightness_auto_outlined);

    await _tapButton(tester);
    expect(_prefs(tester).theme, ThemeMode.light);
    await _tapButton(tester);
    expect(_prefs(tester).theme, ThemeMode.dark);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(_prefs(tester).theme, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(ProfilePage, skipOffstage: false))).brightness,
      Brightness.dark,
    );

    await _tapButton(tester);
    expect(_prefs(tester).theme, ThemeMode.system);
    expect(
      Theme.of(tester.element(find.byType(ProfilePage, skipOffstage: false))).brightness,
      Brightness.light,
    );

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(_prefs(tester).theme, ThemeMode.system);
    expect(
      Theme.of(tester.element(find.byType(ProfilePage, skipOffstage: false))).brightness,
      Brightness.dark,
    );
  });

  testWidgets('关闭主题快捷按钮后不显示入口', (tester) async {
    await mountApp(tester, values: {'preferences': '{"language":0,"showThemeShortcut":false}'});
    await _openProfile(tester);
    expect(find.byKey(_buttonKey), findsNothing);
    expect(find.byTooltip('主题模式：跟随系统'), findsNothing);
  });

  testWidgets('TV 快捷按钮不冒充跟随系统，并能回到电视默认深色', (tester) async {
    await mountApp(tester, tv: true, values: {'preferences': '{"language":0}'});
    await _openProfile(tester, tv: true);

    expect(find.byKey(_buttonKey), findsOneWidget);
    expect(find.byTooltip('主题模式：电视默认（深色）'), findsOneWidget);
    expect(_icon(tester), Icons.dark_mode_outlined);
    expect(find.byIcon(Icons.brightness_auto_outlined), findsNothing);

    await tester.tap(find.byKey(_buttonKey));
    await tester.pumpAndSettle();
    expect(_prefs(tester).theme, ThemeMode.light);
    expect(find.byTooltip('主题模式：浅色'), findsOneWidget);
    expect(_icon(tester), Icons.light_mode_outlined);

    await tester.tap(find.byKey(_buttonKey));
    await tester.pumpAndSettle();
    expect(_prefs(tester).theme, ThemeMode.system);
    expect(find.byTooltip('主题模式：电视默认（深色）'), findsOneWidget);
    expect(_icon(tester), Icons.dark_mode_outlined);

    _prefs(tester).select(Choice.theme, ThemeMode.dark.index);
    await tester.pumpAndSettle();
    expect(find.byTooltip('主题模式：深色'), findsOneWidget);
    await tester.tap(find.byKey(_buttonKey));
    await tester.pumpAndSettle();
    expect(_prefs(tester).theme, ThemeMode.light);
  });
}
