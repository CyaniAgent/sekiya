import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

void main() {
  testWidgets('搜索提交直达用户和视频，纯数字也可主动选择关键词搜索', (t) async {
    await mountApp(t);
    await t.tap(find.byType(SearchBar));
    await t.pumpAndSettle();
    Future<void> submit(String value) async {
      await t.enterText(find.byType(TextField).first, value);
      await t.testTextInput.receiveAction(TextInputAction.search);
      await t.pumpAndSettle();
    }

    await submit('OID42');
    expect(t.widget<MemberPage>(find.byType(MemberPage)).seed.uid, '42');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await submit('OV33');
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '33');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '2026');
    await t.pump();
    expect(find.text('直达视频 OV2026'), findsOneWidget);
    await t.tap(find.textContaining('搜视频  “2026”'));
    await t.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(find.text('片段 1'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '别的关键词');
    await t.pump();
    expect(find.text('片段 1'), findsNothing);
    expect(find.textContaining('别的关键词'), findsWidgets);
  });

  testWidgets('只复制规范网页地址；应用唤起后正确接收后续视频链接', (t) async {
    final links = StreamController<Uri>();
    addTearDown(links.close);
    String? clipboard;
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map<Object?, Object?>)['text'] as String;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    links.add(Uri.parse('sekiya://u/42'));
    await mountApp(t, links: links.stream);
    expect(t.widget<MemberPage>(find.byType(MemberPage)).seed.uid, '42');
    await t.tap(find.byTooltip('更多选项'));
    await t.pumpAndSettle();
    await t.tap(find.text('分享'));
    await t.pumpAndSettle();
    await t.tap(find.text('复制链接'));
    await t.pumpAndSettle();
    expect(clipboard, 'https://www.ottohub.cn/u/42');
    links.add(Uri.parse('https://notottohub.cn/v/9'));
    await t.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    links.add(Uri.parse('https://www.ottohub.cn/v/7?ref=x'));
    await t.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    links.add(Uri.parse('https://ottohub.cn/v/9'));
    await t.pumpAndSettle();
    expect(find.text('片段 9'), findsWidgets);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '7');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(MemberPage), findsOneWidget);
  });

  testWidgets('正文的相对链接打开对应动态，返回后仍可阅读', (t) async {
    await mountApp(t);
    unawaited(
      openPage<void>(
        t.element(find.byType(Shell)),
        const Scaffold(body: BodyText('[相关动态](/b/12)')),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('相关动态', findRichText: true));
    await t.pumpAndSettle();
    expect(t.widget<PostPage>(find.byType(PostPage)).item.id, '12');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('相关动态', findRichText: true), findsOneWidget);
  });
}
