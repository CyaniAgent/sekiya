import 'dart:async';
import 'dart:convert';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/conversation.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/gallery.dart';
import 'package:sekiya/ui/profile.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/studio.dart';
import 'package:sekiya/domain/content.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

void main() {
  testWidgets('从卡片屏蔽 UP 主会跳过整个第一页，撤销恢复列表与原始分页', (tester) async {
    final offsets = <int>[];
    final client = fakeApi(
      handler: (request) async {
        final offset = int.tryParse(request.url.queryParameters['offset'] ?? '') ?? 0;
        offsets.add(offset);
        return response({
          'video_list': [
            for (int i = 1; i <= 24; i++) {...video(offset + i), 'uid': offset == 0 ? 42 : 88},
          ],
          'total_count': 48,
        });
      },
    );
    await mountApp(tester, client: client);
    final more = find
        .ancestor(of: find.byIcon(Icons.more_vert_rounded).first, matching: find.byType(IconButton))
        .first;
    expect(tester.getSize(more).width, greaterThanOrEqualTo(48));
    final dots = tester.getCenter(find.byIcon(Icons.more_vert_rounded).first);
    final card = tester.getRect(find.byType(VideoTile).first);
    expect(card.right - dots.dx, closeTo(12.5, 1));
    expect(dots.dy, closeTo(tester.getCenter(find.text('测试作者').first).dy, 2));
    await tester.tapAt(tester.getCenter(more) - const Offset(21, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('屏蔽这位 UP 主的视频'));
    await tester.pumpAndSettle();
    expect(find.text('片段 1'), findsNothing);
    expect(find.text('片段 25'), findsOneWidget);
    expect(offsets, contains(24));
    await tester.tap(find.text('撤销'));
    await tester.pumpAndSettle();
    expect(find.text('片段 1'), findsOneWidget);
  });

  testWidgets('云端故障回退本地，重试成功合并，同片只显示一次；清空限本地', (tester) async {
    var unavailable = true;
    await login(tester, (r) async {
      if (r.url.path != '/api/video/history-list') return null;
      if (unavailable) return http.Response('{"status":"error"}', 503);
      return response({
        'video_list': [
          video(1),
          {...video(2), 'last_watch_second': 73},
        ],
      });
    });
    final context = tester.element(find.byType(Shell));
    final shelf = context.read<Shelf>();
    shelf.watch(const Entry(kind: Kind.video, id: '1', title: '片段 1'), 17);
    openPage<void>(context, const LocalPage(LocalList.history));
    await tester.pumpAndSettle();
    expect(find.text('片段 1'), findsOneWidget);
    unavailable = false;
    await tester.tap(find.text('云端历史加载失败 · 重试'));
    await tester.pumpAndSettle();
    expect(find.byType(EntryRow), findsNWidgets(2));
    expect(find.textContaining('看到 00:17'), findsOneWidget);
    expect(find.textContaining('看到 01:13'), findsOneWidget);
    await tester.tap(find.byTooltip('清空本地历史'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('清空'));
    await tester.pumpAndSettle();
    expect(shelf.history, isEmpty);
    expect(find.byType(EntryRow), findsNWidgets(2));
  });

  testWidgets('最新消息靠下，重叠消息只显示一次，拉取最新消息后旧页仍在，图片可以查看', (tester) async {
    final offsets = <int>[];
    var updated = false;
    Map<String, Object> msg(int i) => {
      'msg_id': i,
      'sender': 42,
      'content': i == 4 ? r'前![]\(https://img.example/a.jpg\)后' : '消息 $i',
    };
    await login(tester, (r) async {
      if (!r.url.path.endsWith('/42/messages')) return null;
      final offset = int.parse(r.url.queryParameters['offset']!);
      offsets.add(offset);
      return response(
        offset == 0
            ? {
                'message_list': [if (updated) msg(5), msg(4), msg(3)],
                'has_more': true,
              }
            : {
                'message_list': [msg(3), msg(2), msg(1)],
                'has_more': false,
              },
      );
    }, size: const Size(650, 1100));
    openConversation(tester.element(find.byType(Shell)), '42', '对话方', '');
    await tester.pumpAndSettle();
    expect(find.byType(PhotoLink), findsOneWidget);
    expect(offsets, [0, 2]);
    expect(find.text('消息 3'), findsOneWidget);
    expect(
      tester.getCenter(find.text('消息 1')).dy,
      lessThan(tester.getCenter(find.text('消息 3')).dy),
    );
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    updated = true;
    await tester.pump(const Duration(seconds: 13));
    await tester.pumpAndSettle();
    expect(offsets, [0, 2, 0]);
    expect(find.text('消息 5'), findsOneWidget);
    expect(find.text('消息 1'), findsOneWidget);
    expect(find.text('更早的消息'), findsNothing);
    await tester.tap(find.byType(PhotoLink));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('翻旧私信时轮询提示新消息，不挪动历史位置也不重复计数', (tester) async {
    var latest = 30;
    var unavailable = false;
    var requests = 0, probes = 0;
    await login(tester, (r) async {
      if (r.url.path == '/api/im/conversations') {
        probes++;
        if (unavailable) return http.Response('{"status":"error"}', 503);
        return response({
          'user_list': [
            {'uid': 42, 'new_message_num': latest - 30},
          ],
        });
      }
      if (!r.url.path.endsWith('/42/messages')) return null;
      requests++;
      return response({
        'message_list': [
          for (var i = latest; i >= 1; i--) {'msg_id': i, 'sender': 42, 'content': '私信 $i'},
        ],
        'has_more': false,
      });
    }, size: const Size(390, 840));
    openConversation(tester.element(find.byType(Shell)), '42', '对话方', '');
    await tester.pumpAndSettle();
    final list = find.descendant(of: find.byType(Conversation), matching: find.byType(ListView));
    final scroller = find.descendant(of: list, matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(scroller).position;
    position.jumpTo(650);
    await tester.pumpAndSettle();
    final bounds = tester.getRect(list).deflate(80);
    final anchor = [
      for (var i = 1; i <= 30; i++)
        if (find.text('私信 $i').evaluate().isNotEmpty &&
            bounds.contains(tester.getCenter(find.text('私信 $i'))))
          find.text('私信 $i'),
    ].first;
    final before = tester.getCenter(anchor);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    latest = 31;
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();
    expect(find.text('1 条新消息'), findsOneWidget);
    expect(tester.getCenter(anchor), before);
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();
    expect(requests, 1);
    expect(probes, 2);
    expect(find.text('1 条新消息'), findsOneWidget);
    unavailable = true;
    await tester.pump(const Duration(seconds: 12));
    await tester.pumpAndSettle();
    expect(find.text('1 条新消息'), findsOneWidget);
    expect(tester.getCenter(anchor), before);
    unavailable = false;
    await tester.tap(find.text('1 条新消息'));
    await tester.pumpAndSettle();
    expect(position.pixels, 0);
    expect(find.text('私信 31'), findsOneWidget);
    expect(find.text('1 条新消息'), findsNothing);
    expect(requests, 2);
  });

  testWidgets('接近私信历史顶部自动加载一次，保留当前消息的位置', (t) async {
    final offsets = <int>[];
    final older = Completer<http.Response>();
    Map<String, Object> row(int i) => {'msg_id': i, 'sender': 42, 'content': '消息 $i'};
    await login(t, (request) async {
      if (!request.url.path.endsWith('/42/messages')) return null;
      final offset = int.parse(request.url.queryParameters['offset']!);
      offsets.add(offset);
      if (offset != 0) return older.future;
      return response({
        'message_list': [for (var i = 24; i > 4; i--) row(i)],
        'has_more': true,
      });
    });
    openConversation(t.element(find.byType(Shell)), '42', '对话方', '');
    await t.pumpAndSettle();
    expect(offsets, [0]);
    final chat = find.byWidgetPredicate((widget) => widget is ListView && widget.reverse);
    await t.scrollUntilVisible(
      find.text('消息 6'),
      200,
      scrollable: find.descendant(of: chat, matching: find.byType(Scrollable)),
    );
    await t.pump();
    expect(offsets, [0, 20]);
    final anchor = find.text('消息 6');
    final before = t.getCenter(anchor);
    await t.pump(const Duration(milliseconds: 300));
    expect(offsets, [0, 20]);
    older.complete(
      response({
        'message_list': [row(4), row(3), row(2), row(1)],
        'has_more': false,
      }),
    );
    await t.pumpAndSettle();
    expect(t.getCenter(anchor).dy, closeTo(before.dy, 1));
    expect(offsets, [0, 20]);
  });

  testWidgets('长按和右键共用菜单；只撤回本人同步消息，确认前不写入，失败保留原文', (tester) async {
    final deletes = <http.Request>[];
    final result = Completer<http.Response>();
    final offsets = <int>[];
    await login(tester, (r) async {
      if (r.method == 'DELETE') {
        deletes.add(r);
        if (deletes.length == 1) return http.Response('{"status":"error"}', 403);
        return result.future;
      }
      if (r.url.path.endsWith('/42/messages')) {
        final offset = int.parse(r.url.queryParameters['offset']!);
        offsets.add(offset);
        if (offset == 3) return http.Response('{"status":"error"}', 503);
        return response({
          'message_list': offset == 0
              ? [
                  {'msg_id': 21, 'sender': 7, 'content': '我的消息', 'is_read': true},
                  {'msg_id': 20, 'sender': 42, 'uid': 7, 'content': '对方的消息'},
                  {'id': 15, 'sender': 7, 'content': '缺少编号'},
                ]
              : [
                  {'msg_id': 12, 'sender': 42, 'content': '更早的内容'},
                ],
          'has_more': offset == 0,
        });
      }
      return null;
    }, size: const Size(390, 840));
    final context = tester.element(find.byType(Shell));
    final shelf = context.read<Shelf>();
    openConversation(context, '42', '对话方', '');
    await tester.pumpAndSettle();
    final inboxBeforeRecall = shelf.inboxRevision;
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    expect(find.text('撤回'), findsNothing);
    expect(find.byIcon(Icons.reply_rounded), findsNothing);
    await tap('我的消息');
    expect(find.text('撤回'), findsNothing);
    for (final message in ['对方的消息', '缺少编号']) {
      await tester.longPress(find.text(message));
      await tester.pumpAndSettle();
      expect(find.text('引用回复'), findsOneWidget);
      expect(find.text('复制'), findsOneWidget);
      expect(find.text('撤回'), findsNothing);
      await tester.tapAt(const Offset(20, 100));
      await tester.pumpAndSettle();
    }
    await tester.tap(
      find.text('我的消息'),
      buttons: kSecondaryMouseButton,
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    await tap('撤回');
    await tap('取消');
    expect(deletes, isEmpty);
    for (var attempt = 0; attempt < 2; attempt++) {
      await tester.longPress(find.text('我的消息'));
      await tester.pumpAndSettle();
      await tap('撤回');
      await tap('确认撤回');
      expect(deletes, hasLength(attempt + 1));
      expect(deletes.last.url.path, '/api/im/messages/21');
      expect(find.text('我的消息'), findsOneWidget);
      if (attempt == 0) expect(find.textContaining('撤回失败'), findsOneWidget);
    }
    expect(shelf.inboxRevision, inboxBeforeRecall);
    result.complete(response({}));
    await tester.pumpAndSettle();
    expect(shelf.inboxRevision, inboxBeforeRecall + 1);
    expect(find.text('我的消息'), findsNothing);
    expect(find.text('对方的消息'), findsOneWidget);
    await tester.tap(find.textContaining('重试'));
    await tester.pumpAndSettle();
    expect(offsets, [0, 3, 2]);
    expect(find.text('更早的内容'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 13));
    await tester.pumpAndSettle();
    expect(find.text('我的消息'), findsNothing);
    expect(find.text('更早的内容'), findsOneWidget);
    expect(deletes, hasLength(2));
  });

  testWidgets('手柄确认键可打开私信操作，系统返回先关闭菜单；发送后未同步时不能撤回', (tester) async {
    var synced = false;
    await login(tester, (r) async {
      if (r.url.path == '/api/im/messages') return response({});
      if (!r.url.path.endsWith('/42/messages')) return null;
      return response({
        'message_list': [
          if (synced) {'msg_id': '919', 'sender': 7, 'content': '本机发出'},
          {'msg_id': 10, 'sender': 42, 'content': '来自对方'},
        ],
      });
    }, size: const Size(1280, 720));
    openConversation(tester.element(find.byType(Shell)), '42', '对话方', '');
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '本机发出');
    await tester.pump();
    await tester.tap(find.byTooltip('发送私信'));
    await tester.pumpAndSettle();
    final text = find.text('本机发出');
    await tester.longPress(text);
    await tester.pumpAndSettle();
    expect(find.text('引用回复'), findsOneWidget);
    expect(find.text('撤回'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('引用回复'), findsNothing);
    expect(text, findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    synced = true;
    await tester.pump(const Duration(seconds: 13));
    await tester.pumpAndSettle();
    expect(text, findsOneWidget);
    Focus.of(tester.element(text)).requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(find.text('撤回'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('撤回'), findsNothing);
    expect(text, findsOneWidget);
  });

  testWidgets('图片消息长按可以复制原文，单击仍打开大图', (tester) async {
    const content = r'说明![]\(https://img.example/a.jpg\)';
    await login(tester, (r) async {
      if (!r.url.path.endsWith('/42/messages')) return null;
      return response({
        'message_list': [
          {'msg_id': 3, 'sender': 42, 'content': content},
        ],
      });
    });
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    openConversation(tester.element(find.byType(Shell)), '42', '对话方', '');
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(PhotoLink));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryPage), findsNothing);
    await tester.tap(find.text('复制'));
    await tester.pumpAndSettle();
    expect(copied, content);
    await tester.tap(find.byType(PhotoLink));
    await tester.pumpAndSettle();
    expect(find.byType(GalleryPage), findsOneWidget);
  });

  testWidgets('创作中心保留频道草稿隐私，保存失败可重试，提交前可以取消', (tester) async {
    final writes = <http.Request>[];
    await login(tester, (r) async {
      switch (r.url.path) {
        case '/api/blog/load':
          return response({
            'title': '云端初稿',
            'content': '原文',
            'channel_id': 55,
            'channel_only_visible': 1,
            'tag': '["旅行"]',
            'attached_vid': 10,
          });
        case '/api/blog/save':
        case '/api/blog/submit':
          writes.add(r);
          if (writes.length == 1) return http.Response('{"status":"error"}', 500);
          return response({});
        case '/api/blog/manage-list':
          return response({
            'blog_list': [
              {'bid': 51, 'title': '作品示例', 'audit_status': 0},
            ],
          });
      }
      return null;
    }, size: const Size(390, 850));
    openPage<void>(tester.element(find.byType(Shell)), const StudioPage());
    await tester.pumpAndSettle();
    Future<void> tap(String title) async {
      final target = find.text(title);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tap('动态草稿');
    expect(find.text('云端初稿'), findsOneWidget);
    expect(find.textContaining('仅频道可见'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '一张图![](https://img.example/a.jpg)');
    await tap('预览');
    expect(find.byType(PhotoLink), findsOneWidget);
    await tap('提交动态');
    await tap('取消');
    expect(writes, isEmpty);
    await tap('保存草稿');
    await tap('确认保存');
    expect(find.textContaining('保存失败'), findsOneWidget);
    await tap('保存草稿');
    await tap('确认保存');
    expect(writes, hasLength(2));
    final fields = Uri.splitQueryString(utf8.decode(writes.last.bodyBytes));
    expect(fields['channel_only_visible'], '1');
    expect(fields['attached_vid'], '10');
    expect(fields['content'], contains('一张图'));
    await tap('提交动态');
    await tap('确认提交');
    expect(writes.last.url.path, '/api/blog/submit');
    expect(find.text('作品示例'), findsOneWidget);
    expect(find.textContaining('审核中'), findsOneWidget);
  });
}
