import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/live_chat.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/live_chat_panel.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

http.Response _live(Map<String, Object?> body, [int status = 200]) => http.Response.bytes(
  utf8.encode(jsonEncode({'status': 'success', ...body})),
  status,
  headers: {'content-type': 'application/json'},
);

const _rows = [
  {'bcid': '301', 'username': '一号', 'uid': 33, 'content': '大家好', 'is_pinned': 1},
  {
    'bcid': 305,
    'username': '二号',
    'uid': '88',
    'parent_bcid': '301',
    'content': '早上好 &lt;3',
    'parent': {'username': '一号', 'content': '大家好'},
  },
  {'bcid': '305', 'content': '重复'},
  {'bcid': -1, 'content': '意外行'},
];

void main() {
  testWidgets('直播访客按房间拉取，取消迟到请求，禁用聊天后停止轮询', (tester) async {
    final pending = Completer<http.Response>();
    var count = 0;
    final requests = <http.Request>[];
    final api = fakeApi(
      handler: (request) async {
        requests.add(request);
        if (++count == 1) return pending.future;
        return _live({'bid': count == 2 ? 12 : null, 'list': _rows});
      },
    )..token = 'main-only';
    final chat = Library(api).liveChat('sample', signedIn: false);
    chat.setActive(true);
    await tester.pump(const Duration(milliseconds: 50));
    chat.setActive(false);
    chat.setActive(true);
    await tester.pump(const Duration(milliseconds: 50));
    pending.complete(_live({'list': []}));
    await tester.pump(const Duration(milliseconds: 50));
    expect(count, 2, reason: '第二次激活必须独立完成加载');
    expect(requests.last.url.host, 'otoo.live');
    expect(requests.last.url.path, '/api/live/room/sample/danmaku');
    expect(requests.last.url.queryParameters, {'offset': '0', 'num': '100', 'asc': '0'});
    expect(requests.last.headers['authorization'], isNull);
    expect(chat.readIssue, isNull);
    expect(chat.comments.map((e) => e.id), [305, 301]);
    expect(chat.comments.last.pinned, isTrue);
    expect(chat.comments.first.quote, '一号 · 大家好');
    expect(chat.comments.first.quoteId, 301);
    expect(chat.comments.first.text, '早上好 <3');
    expect(chat.canSend, isFalse);
    expect(await chat.send('访客'), isFalse);
    await tester.pump(const Duration(seconds: 5));
    expect(chat.disabled, isTrue);
    await tester.pump(const Duration(seconds: 16));
    expect(count, 3);
    chat.dispose();
  });

  testWidgets('直播发言只带独立会话，引用根评论，节流且不重发未确认消息', (tester) async {
    var posts = 0;
    final requests = <http.Request>[];
    final api =
        fakeApi(
            handler: (request) async {
              requests.add(request);
              if (request.method == 'POST') {
                posts++;
                if (posts == 2) throw http.ClientException('断线');
                if (posts == 3) return _live({'status': 'error'}, 401);
                return _live({});
              }
              return _live({'list': _rows, 'bid': 23});
            },
          )
          ..token = 'main'
          ..liveToken = 'live-only';
    final chat = Library(api).liveChat('sample', signedIn: true)..setActive(true);
    await tester.pump(const Duration(milliseconds: 50));
    expect(chat.loaded, isTrue, reason: '${chat.readIssue}');
    expect(requests.last.headers['authorization'], 'Bearer live-only');
    expect(chat.canSend, isTrue);
    expect(await chat.send('😀' * 151), isFalse);
    expect(chat.sendIssue, LiveChatIssue.tooLong);
    Future<bool> reply() => chat.send('  早安 & <3  ', reply: chat.comments.first);
    final first = reply();
    expect(await reply(), isFalse);
    expect(await first, isTrue);
    final post = requests.singleWhere((request) => request.method == 'POST');
    expect(post.headers['authorization'], 'Bearer live-only');
    expect(jsonDecode(utf8.decode(post.bodyBytes)), {
      'content': '早安 &amp; &lt;3',
      'parent_bcid': 301,
    });
    expect(chat.cooling, isTrue);
    expect(await reply(), isFalse);
    await tester.pump(const Duration(seconds: 5));
    expect(await reply(), isFalse);
    expect(chat.sendIssue, LiveChatIssue.unconfirmed);
    await tester.pump(const Duration(seconds: 11));
    expect(posts, 2);
    expect(await reply(), isFalse);
    expect(chat.expired, isTrue);
    expect(chat.canSend, isFalse);
    chat.dispose();
  });

  testWidgets('直播站限流后允许手动重试，换账号后丢弃旧请求', (tester) async {
    final pending = Completer<http.Response>();
    var reads = 0, posts = 0;
    final api = fakeApi(
      handler: (request) async {
        if (request.method == 'POST') {
          posts++;
          if (posts == 1) return _live({'status': 'error'}, 429);
          return _live({});
        }
        reads++;
        if (reads == 3) return pending.future;
        return _live({'bid': 23, 'list': _rows});
      },
    )..liveToken = 'live-a';
    final chat = Library(api).liveChat('sample', signedIn: true)..setActive(true);
    addTearDown(chat.dispose);
    await tester.pump(const Duration(milliseconds: 50));
    expect(await chat.send('早上好'), isFalse);
    expect(chat.sendIssue, LiveChatIssue.tooFast);
    await tester.pump(const Duration(seconds: 4));
    expect(await chat.send('早上好'), isFalse);
    await tester.pump(const Duration(seconds: 2));
    expect(posts, 1);
    expect(chat.canSend, isTrue);
    expect(chat.sendIssue, isNull);
    expect(reads, 3);
    api.liveToken = 'live-b';
    pending.complete(_live({'bid': 23, 'list': []}));
    await tester.pump(const Duration(seconds: 1));
    expect(chat.comments, hasLength(2));
    expect(await chat.send('早上好'), isFalse);
    await tester.pump(const Duration(seconds: 10));
    expect(reads, 3);
    expect(posts, 1);
  });

  testWidgets('翻看直播聊天历史时，新快照不跳屏，回到底部后合并', (t) async {
    var latest = 30;
    final client = fakeApi(
      handler: (r) async => r.url.host == 'otoo.live'
          ? _live({
              'bid': 23,
              'list': [
                for (var id = latest; id > 0; id--)
                  {'bcid': id, 'uid': 5, 'username': '观众', 'content': '直播消息 $id'},
              ],
            })
          : response({
              'video_list': [video(1)],
            }),
    );
    await mountApp(t, client: client);
    openPage<void>(
      t.element(find.byType(Shell)),
      const DefaultTabController(
        length: 1,
        child: Scaffold(body: LiveChatPanel(room: 'sample', owner: null, tab: 0)),
      ),
    );
    await t.pumpAndSettle();
    final list = find.descendant(of: find.byType(LiveChatPanel), matching: find.byType(ListView));
    final scroll = find.descendant(of: list, matching: find.byType(Scrollable));
    final position = t.state<ScrollableState>(scroll).position;
    position.jumpTo(580);
    await t.pumpAndSettle();
    final viewport = t.getRect(list).deflate(60);
    final anchor = [
      for (var id = 1; id <= 30; id++)
        if (find.text('直播消息 $id').evaluate().isNotEmpty &&
            viewport.contains(t.getCenter(find.text('直播消息 $id'))))
          find.text('直播消息 $id'),
    ].first;
    final before = t.getCenter(anchor);
    latest = 32;
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('2 条新消息'), findsOneWidget);
    expect(t.getCenter(anchor), before);
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('2 条新消息'), findsOneWidget);
    position.jumpTo(0);
    await t.pumpAndSettle();
    expect(find.text('直播消息 32'), findsOneWidget);
    expect(find.text('2 条新消息'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('直播游客可定位引用，原消息不在快照时保留当前位置', (t) async {
    final client = fakeApi(
      handler: (r) async => r.url.host == 'otoo.live'
          ? _live({
              'bid': 23,
              'list': [
                for (var id = 42; id > 2; id--)
                  {
                    'bcid': id,
                    'uid': 5,
                    'username': '观众',
                    'content': '直播消息 $id',
                    if (id == 42) 'parent_bcid': 2,
                    if (id == 41) ...{
                      'parent_bcid': 3,
                      'parent': {'username': '观众', 'content': '直播消息 3'},
                    },
                  },
              ],
            })
          : response({
              'video_list': [video(1)],
            }),
    );
    await mountApp(t, client: client, size: const Size(390, 820));
    openPage<void>(
      t.element(find.byType(Shell)),
      const DefaultTabController(
        length: 1,
        child: Scaffold(body: LiveChatPanel(room: 'sample', owner: null, tab: 0)),
      ),
    );
    await t.pumpAndSettle();

    final list = find.descendant(of: find.byType(LiveChatPanel), matching: find.byType(ListView));
    final scroll = find.descendant(of: list, matching: find.byType(Scrollable));
    final position = t.state<ScrollableState>(scroll).position;
    await t.tap(find.text('定位引用消息'));
    await t.pumpAndSettle();
    expect(find.text('找不到原消息，可能已撤回或尚未加载'), findsOneWidget);
    expect(position.pixels, 0);

    expect(find.text('直播消息 3'), findsNothing);
    await t.tap(find.text('观众 · 直播消息 3'));
    await t.pumpAndSettle();
    expect(t.getRect(list).contains(t.getCenter(find.text('直播消息 3'))), isTrue);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('直播聊天只在前台选中时刷新，登录、回复与账号切换不重建播放器', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    var gets = 0;
    final posts = <http.Request>[];
    final api = fakeApi(
      handler: (request) async {
        switch (request.url.path) {
          case '/api/auth/login':
            return response({'session_token': 'live'});
          case '/api/auth/me':
            return response({
              'user': {'uid': '88', 'username': '二号'},
            });
          case '/api/live/list':
            return response({
              'list': [
                {
                  'uuid': 'sample',
                  'owner_uid': 8,
                  'title': '测试直播',
                  'online': true,
                  'hls': 'https://example.org/room.m3u8',
                },
              ],
            });
          case '/api/live/room/sample/danmaku':
            if (request.method == 'POST') {
              posts.add(request);
              return _live({'status': 'error'}, 403);
            }
            gets++;
            return _live({'list': _rows, 'bid': 23});
          default:
            return response({
              'video_list': [video(1)],
            });
        }
      },
    );
    await mountApp(tester, client: api, values: {'preferences': '{"language":0,"hideDelay":0}'});
    final shell = tester.element(find.byType(Shell));
    final auth = shell.read<Accounts>();
    unawaited(watch(shell, const Entry(kind: Kind.live, id: 'sample', title: '测试直播')));
    await tester.pumpAndSettle();
    final engine = shell.read<Playback>().controller;
    expect(engine, isNotNull);
    expect(gets, 0);
    await tester.tap(find.text('直播聊天'));
    await tester.pumpAndSettle();
    expect(find.text('早上好 <3'), findsOneWidget);
    expect(find.text('登录 otoo.live 参与聊天'), findsOneWidget);
    await auth.login(Site.live, '88', 'fixture', remember: false);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tester.tap(find.byTooltip('回复').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '草稿');
    await tester.pumpAndSettle();
    expect(find.text('草稿'), findsOneWidget);
    final send = find.byWidgetPredicate((w) => w is IconButton && w.tooltip == '发送');
    expect(tester.widget<IconButton>(send).onPressed, isNotNull);
    tester.view.viewInsets = const FakeViewPadding(bottom: 370);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('草稿'), findsOneWidget);
    expect(tester.widget<IconButton>(send).onPressed, isNotNull);
    await tester.tap(find.byTooltip('发送'));
    await tester.pumpAndSettle();
    expect(posts, hasLength(1));
    expect(posts.single.headers['authorization'], 'Bearer live');
    expect(jsonDecode(utf8.decode(posts.single.bodyBytes))['parent_bcid'], 301);
    expect(find.text('草稿'), findsOneWidget);
    expect(find.text('发送失败，草稿已保留'), findsOneWidget);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    await tester.tap(find.text('直播间').last);
    await tester.pumpAndSettle();
    final before = gets;
    await tester.pump(const Duration(seconds: 11));
    expect(gets, before);
    await tester.tap(find.text('直播聊天'));
    await tester.pumpAndSettle();
    expect(find.text('草稿'), findsOneWidget);
    // A desktop PiP window can stay foregrounded even while the chat is hidden.
    Future<void> pip(bool active) async {
      const channel = MethodChannel('dev.skono.sekiya/system_playback');
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall('pipChanged', active)),
        null,
      );
      await tester.pumpAndSettle();
    }

    await pip(true);
    expect(find.byKey(const ValueKey('system-pip-window')), findsOneWidget);
    final compact = gets;
    await tester.pump(const Duration(seconds: 11));
    expect(gets, compact);
    await pip(false);
    expect(gets, greaterThan(compact));
    expect(find.text('草稿'), findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final hidden = gets;
    await tester.pump(const Duration(seconds: 15));
    expect(gets, hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(gets, greaterThan(hidden));
    await auth.logout(Site.live);
    await tester.pumpAndSettle();
    expect(find.text('草稿'), findsNothing);
    expect(shell.read<Playback>().controller, same(engine));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
