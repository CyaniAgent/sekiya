import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/chat_room.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/about.dart';
import 'package:sekiya/ui/chat_quote.dart';
import 'package:sekiya/ui/chat_room_page.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/saved_images.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../support.dart';

class _Socket extends Fake implements WebSocketChannel, WebSocketSink {
  final incoming = StreamController<Object?>();
  final sent = <Object?>[];
  bool closed = false;
  @override
  Future<void> get ready => Future<void>.value();
  @override
  Stream<Object?> get stream => incoming.stream;
  @override
  WebSocketSink get sink => this;
  @override
  void add(Object? value) => sent.add(jsonDecode(value! as String));
  void emit(Object event) => incoming.add(jsonEncode(event));
  @override
  Future<void> close([int? code, String? reason]) async {
    closed = true;
    if (!incoming.isClosed) unawaited(incoming.close());
  }
}

Map<String, Object> row(int id, {int uid = 2, String? text}) => {
  'type': 'message',
  'id': id,
  'uid': uid,
  'content': text ?? '内容$id',
  'room': 'main',
  'username': '成员$uid',
  'created_at': '2026-01-02 12:12:00',
};

class _Service {
  final sockets = <_Socket>[];
  final requests = <String>[];
  final cursors = <String?>[];
  bool credentialsOk = true;
  Completer<void>? hold;
  List<Object> history = [row(6), row(7, uid: 7), row(8, uid: 3)];
  late final api = OttohubClient(
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 4),
      retryPolicy: const RetryPolicy.none(),
      httpClient: MockClient((r) async {
        final path = r.url.path;
        requests.add('${r.method} $path');
        if (path == '/api/auth/exchange') {
          await hold?.future;
          return response({'chat_token': 'chat-value'});
        }
        if (path == '/api/blocks' || path.startsWith('/api/rooms/')) {
          credentialsOk &= r.headers['Authorization'] == 'Bearer chat-value';
        }
        if (path.startsWith('/api/rooms/')) {
          cursors.add(r.url.queryParameters['before_id']);
          return response({
            'room': 'main',
            'message_list': cursors.last == null ? history : [row(1), row(2), row(3)],
            'pinned_announcement': {'content': '公告测试'},
          });
        }
        return response(switch (path) {
          '/api/auth/login' => {'uid': '7', 'token': 'main-value'},
          '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '成员7'},
          '/api/blocks' => {
            'block_list': [
              {'uid': 3, 'username': '成员3'},
            ],
          },
          _ => <String, Object>{},
        });
      }),
      webSocketConnector: (uri) {
        credentialsOk &=
            uri.scheme == 'wss' &&
            uri.queryParameters['room'] == 'main' &&
            uri.queryParameters['token'] == 'chat-value';
        final socket = _Socket();
        sockets.add(socket);
        socket.emit({'type': 'welcome', 'role': 'member', 'uid': 7});
        return socket;
      },
    ),
  );
}

void main() {
  testWidgets('History, quote redaction, delivery, duplicate frames, deletion and reconnection', (
    t,
  ) async {
    final server = _Service()..history = List.generate(50, (i) => row(3 + i));
    final api = server.api..token = 'main-value';
    final room = ChatRoom(api, '7')..setActive(true);
    addTearDown(room.dispose);
    await t.pump();
    expect(server.credentialsOk, isTrue);
    expect(room.state, RoomState.online);
    final socket = server.sockets.single;
    expect(room.messages.first.id, 52);
    expect(room.hasOlder, isTrue);
    await room.earlier();
    expect(server.cursors, [null, '3']);
    expect(room.messages.length, 52);
    expect(room.hasOlder, isFalse);
    socket.incoming.add('not json');
    socket.emit(row(52));
    socket.emit({...row(53), 'room': 'wrong'});
    socket.emit({...row(54), 'reply': row(55, uid: 3)});
    socket.emit(row(55, uid: 3));
    socket.emit({'type': 'online_count', 'count': 15});
    await t.pump();
    expect(room.messages.length, 53);
    expect(room.hidden(room.messages.first.quote!), isTrue);
    expect(room.online, 15);
    expect(room.send('😀' * 151), isFalse);
    expect(room.send('你好', replyTo: 52), isTrue);
    expect(room.send('你好'), isFalse);
    expect(socket.sent.single, {'type': 'message', 'content': '你好', 'reply_to': 52});
    socket.emit({...row(56, uid: 7, text: '你好'), 'reply': row(52)});
    await t.pump();
    expect(room.delivered, 1);
    expect(room.sending, isFalse);
    expect(await room.delete(52), isFalse);
    expect(await room.delete(56), isTrue);
    socket.emit(row(56, uid: 7));
    expect(await room.block('2', '成员2'), isTrue);
    expect(room.messages, isEmpty);
    expect(await room.block('2', '成员2', remove: true), isTrue);
    await t.pump(const Duration(seconds: 25));
    expect(socket.sent.last, {'type': 'ping'});
    expect(
      server.requests,
      containsAllInOrder(['DELETE /api/messages/56', 'POST /api/blocks', 'DELETE /api/blocks/2']),
    );
    expect(room.send('疑似已发送'), isTrue);
    await socket.incoming.close();
    await t.pump();
    expect(room.issue, SendIssue.uncertain);
    await t.pump(const Duration(seconds: 1));
    expect(server.sockets.length, 2);
    expect(server.sockets.last.sent, isEmpty);
    expect(room.state, RoomState.online);
    server.sockets.last.emit({'type': 'muted', 'uid': 7, 'reason': '禁言测试'});
    await t.pump();
    expect(room.canSend, isFalse);
    expect(room.muteReason, '禁言测试');
    room.setActive(false);
    expect(server.sockets.last.closed, isTrue);
  });

  testWidgets('A late exchange cannot replace a different account credential', (t) async {
    final server = _Service()..hold = Completer<void>();
    final api = server.api..token = 'one';
    final room = ChatRoom(api, '7')..setActive(true);
    await t.pump();
    expect(server.requests, contains('POST /api/auth/exchange'));
    api
      ..token = 'two'
      ..chatToken = 'two-chat';
    server.hold!.complete();
    await t.pump();
    expect(api.chatToken, 'two-chat');
    expect(server.sockets, isEmpty);
    expect(room.canSend, isFalse);
    room.dispose();
  });

  testWidgets('翻看公共聊天室历史时，重复推送不跳屏，点提示返回最新', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final server = _Service()..history = List.generate(30, (i) => row(i + 5));
    await mountApp(t, client: server.api, size: const Size(390, 820));
    final shell = t.element(find.byType(Shell));
    await shell.read<Accounts>().login(Site.main, '7', 'test', remember: false);
    await t.pumpAndSettle();
    openPage<void>(shell, const Scaffold(body: ChatRoomPage(owner: '7')));
    await t.pumpAndSettle();
    final list = find.descendant(of: find.byType(ChatRoomPage), matching: find.byType(ListView));
    final scroll = find.descendant(of: list, matching: find.byType(Scrollable));
    final position = t.state<ScrollableState>(scroll).position;
    position.jumpTo(580);
    await t.pumpAndSettle();
    final viewport = t.getRect(list).deflate(30);
    final anchor = [
      for (var id = 5; id <= 34; id++)
        if (find.text('内容$id').evaluate().isNotEmpty &&
            t.getCenter(find.text('内容$id')).dy > viewport.top &&
            t.getCenter(find.text('内容$id')).dy < viewport.bottom)
          find.text('内容$id'),
    ].first;
    final before = t.getCenter(anchor);
    await t.pump();
    server.sockets.last
      ..emit(row(35))
      ..emit(row(35))
      ..emit(row(36, uid: 3));
    await t.pumpAndSettle();
    expect(find.text('1 条新消息'), findsOneWidget);
    expect(t.getCenter(anchor), before);
    await t.tap(find.text('1 条新消息'));
    await t.pumpAndSettle();
    expect(position.pixels, 0);
    expect(find.text('内容35'), findsOneWidget);
    expect(find.text('内容36'), findsNothing);
    final reconnect = find.byTooltip(shell.l10n.chatReconnect);
    expect(reconnect, findsNothing);
    await server.sockets.last.close();
    await t.pump();
    expect(reconnect, findsOneWidget);
    await t.tap(reconnect);
    await t.pumpAndSettle();
    expect(server.sockets.length, 2);
    expect(reconnect, findsNothing);
  });

  testWidgets('公共聊天室可插表情，返回先收面板，不切到首页、不主动发送', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final server = _Service();
    await mountApp(
      t,
      client: server.api,
      size: const Size(320, 568),
      values: {
        'preferences': '{"startDestination":2,"tabs.explore":["chat","images"],"discoverTab":3}',
      },
    );
    final shell = t.element(find.byType(Shell));
    await shell.read<Accounts>().login(Site.main, '7', 'test', remember: false);
    await t.pumpAndSettle();
    const sticker = 'https://img.test/emoji.png';
    shell.read<Shelf>().toggleImage(sticker, sticker: true);
    final room = find.byType(ChatRoomPage);
    final field = find.descendant(of: room, matching: find.byType(TextField));
    final l = shell.l10n;
    expect(find.byTooltip(l.switchAccount), findsNothing);
    expect(find.byTooltip(l.insertImage).hitTestable(), findsOneWidget);
    await t.enterText(field, '你好');
    await t.tap(find.byTooltip(l.stickers));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(StickerPicker), matching: find.byType(Photo)));
    await t.pumpAndSettle();
    expect(t.widget<TextField>(field).controller!.text, '你好![]($sticker)');
    expect(server.sockets.single.sent, isEmpty);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(room, findsOneWidget);
    expect(find.byType(StickerPicker), findsNothing);
    expect(server.sockets.single.closed, isFalse);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(room, findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('公共聊天室引用可加载旧页定位，删除和屏蔽的引用不可点', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final server = _Service()..history = List.generate(50, (i) => row(i + 4));
    await mountApp(t, client: server.api, size: const Size(390, 820));
    final shell = t.element(find.byType(Shell));
    await shell.read<Accounts>().login(Site.main, '7', 'test', remember: false);
    await t.pumpAndSettle();
    openPage<void>(shell, const Scaffold(body: ChatRoomPage(owner: '7')));
    await t.pumpAndSettle();
    server.sockets.last
      ..emit({...row(54), 'reply': row(1)})
      ..emit({...row(55), 'reply': row(3, uid: 3)})
      ..emit({
        ...row(56),
        'reply': {...row(2), 'deleted': true},
      });
    await t.pumpAndSettle();

    final hidden = t.widgetList<ChatQuotePreview>(
      find.widgetWithText(ChatQuotePreview, '原消息已删除或被屏蔽'),
    );
    expect(hidden, hasLength(2));
    expect(hidden.every((preview) => preview.onTap == null), isTrue);
    expect(find.text('内容1'), findsNothing);
    await t.tap(find.text('成员2 · 内容1'));
    await t.pumpAndSettle();

    expect(server.cursors, [null, '4']);
    final list = find.descendant(of: find.byType(ChatRoomPage), matching: find.byType(ListView));
    expect(t.getRect(list).contains(t.getCenter(find.text('内容1'))), isTrue);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'Public room preserves failed drafts, suspends behind pages, signs out and forgets text',
    (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      final server = _Service();
      await mountApp(
        t,
        client: server.api,
        size: const Size(340, 690),
        values: {
          'preferences': jsonEncode({
            'startDestination': 2,
            'tabs.explore': ['chat', 'images'],
            'discoverTab': 3,
          }),
        },
      );
      expect(server.sockets, isEmpty);
      final accounts = t.element(find.byType(Shell)).read<Accounts>();
      await accounts.login(Site.main, '7', 'test', remember: false);
      await t.pumpAndSettle();
      expect(find.text('公告测试'), findsOneWidget);
      expect(find.text('内容8'), findsNothing);
      final field = find.descendant(
        of: find.byType(ChatRoomPage),
        matching: find.byType(TextField),
      );
      await t.enterText(field, '临时草稿');
      await t.pump();
      await t.tap(find.byTooltip('发送'));
      await t.pump();
      server.sockets.single.emit({'type': 'error', 'code': 'rate_limited'});
      await t.pumpAndSettle();
      expect(find.text('临时草稿'), findsOneWidget);
      expect(find.textContaining('发送太频繁'), findsOneWidget);
      await t.tap(find.text('内容6'));
      await t.pumpAndSettle();
      await t.tap(find.text('回复'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('发送'));
      await t.pump();
      final first = server.sockets.single;
      expect(first.sent.last, {'type': 'message', 'content': '临时草稿', 'reply_to': 6});
      first.emit({...row(10, uid: 7, text: '临时草稿'), 'reply': row(6)});
      await t.pumpAndSettle();
      expect(t.widget<TextField>(field).controller!.text, isEmpty);
      await t.enterText(field, '离开时的草稿');
      await t.pump();
      unawaited(openPage<void>(t.element(field), const AboutSekiya()));
      await t.pumpAndSettle();
      expect(first.closed, isTrue);
      Navigator.pop(t.element(find.byType(AboutSekiya)));
      await t.pumpAndSettle();
      expect(server.sockets.length, 2);
      expect(find.text('离开时的草稿'), findsOneWidget);
      await t.tap(find.text('静画'));
      await t.pumpAndSettle();
      expect(server.sockets.last.closed, isTrue);
      await t.tap(find.text('聊天室'));
      await t.pumpAndSettle();
      expect(server.sockets.last.closed, isFalse);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await t.pump();
      expect(server.sockets.last.closed, isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await t.pumpAndSettle();
      expect(server.sockets.last.closed, isFalse);
      await accounts.logout(Site.main);
      await t.pumpAndSettle();
      expect(server.sockets.last.closed, isTrue);
      expect(find.byType(ChatRoomPage), findsNothing);
      expect(t.element(find.byType(Shell)).read<Shelf>().draft('chat:main'), isEmpty);
      final store = await SharedPreferences.getInstance();
      for (final key in store.getKeys()) {
        expect(store.get(key).toString(), isNot(contains('草稿')));
        expect(store.get(key).toString(), isNot(contains('chat-value')));
      }
    },
  );
}
