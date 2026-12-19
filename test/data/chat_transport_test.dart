import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/chat_room.dart';

import '../support.dart';

void main() {
  test('握手失败会重连，历史请求期间的消息不遗漏，删帖不复现', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final joined = Completer<WebSocket>();
    final snapshot = Completer<void>();
    final received = Completer<void>();
    final ready = Completer<void>();
    final connections = <Uri>[];
    Map<String, Object> message(int id) => {
      'id': id,
      'uid': 10,
      'type': 'message',
      'content': '本地测试 $id',
    };
    final subscription = server.listen((request) async {
      connections.add(request.uri);
      if (connections.length == 1) {
        request.response.statusCode = HttpStatus.serviceUnavailable;
        await request.response.close();
        return;
      }
      final socket = await WebSocketTransformer.upgrade(request);
      socket.listen((frame) {
        final payload = jsonDecode(frame as String);
        if (payload['type'] == 'message') {
          socket.add(jsonEncode({...message(12), 'uid': 7, 'content': payload['content']}));
        }
      });
      joined.complete(socket);
      socket.add(jsonEncode({'type': 'welcome', 'role': 'member', 'uid': 7}));
    });
    final client =
        OttohubClient(
            options: OttohubOptions(
              requestTimeout: const Duration(seconds: 4),
              chatBaseUri: Uri(scheme: 'http', host: server.address.address, port: server.port),
              retryPolicy: const RetryPolicy.none(),
              httpClient: MockClient((r) async {
                if (r.url.path == '/api/blocks') return response({'block_list': <Object>[]});
                if (r.url.path.startsWith('/api/rooms/')) {
                  final socket = await joined.future;
                  socket.add(jsonEncode(message(10)));
                  socket.add(jsonEncode(message(11)));
                  socket.add(jsonEncode({'type': 'message_deleted', 'id': 9}));
                  socket.add(
                    jsonEncode({
                      'type': 'pinned_announcement',
                      'pinned_announcement': {'content': '新公告'},
                    }),
                  );
                  snapshot.complete();
                  await ready.future;
                  return response({
                    'message_list': [message(9), message(10)],
                    'pinned_announcement': {'content': '旧公告'},
                  });
                }
                return response({});
              }),
            ),
          )
          ..token = 'sample'
          ..chatToken = 'loopback';
    final room = ChatRoom(client, '7');
    final states = <RoomState>[];
    final delivered = Completer<void>();
    room.addListener(() {
      states.add(room.state);
      if (room.announcement == '新公告' && !received.isCompleted) received.complete();
      if (room.delivered == 1 && !delivered.isCompleted) delivered.complete();
    });
    try {
      room.setActive(true);
      const timeout = Duration(seconds: 6);
      await snapshot.future.timeout(timeout);
      expect(room.canSend, isFalse);
      ready.complete();
      await received.future.timeout(timeout);
      expect(connections.length, 2);
      expect(connections.last.path, '/ws');
      expect(connections.last.queryParameters, {'room': 'main', 'token': 'loopback'});
      expect(states, contains(RoomState.retrying));
      expect(room.messages.map((e) => e.id), [11, 10]);
      expect(room.send('仅本机回环'), isTrue);
      await delivered.future.timeout(timeout);
      expect(room.messages.first.text, '仅本机回环');
      expect(room.sending, isFalse);
    } finally {
      if (!ready.isCompleted) ready.complete();
      room.dispose();
      if (joined.isCompleted) await (await joined.future).close();
      client.close();
      await subscription.cancel();
      await server.close(force: true);
    }
  });
}
