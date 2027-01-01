import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

http.Response response(Object data) => http.Response.bytes(
  utf8.encode(jsonEncode({'status': 'success', 'data': data})),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Map<String, Object> video(int i) => {
  'vid': '$i',
  'title': '片段 $i',
  'duration': '134',
  'view_count': '45678',
  'like_count': 33,
  'username': '测试作者',
  'uid': '42',
  'intro': '**测试简介**',
  'video_url': 'https://example.org/$i.mp4',
};

OttohubClient fakeApi({Future<http.Response> Function(http.Request)? handler}) {
  final client = MockClient(
    handler ??
        (req) async {
          final uri = req.url;
          if (RegExp(r'^/api/video/\d+$').hasMatch(uri.path)) {
            return response(video(int.parse(uri.pathSegments.last)));
          }
          if (uri.path.startsWith('/api/danmaku/')) return response([]);
          if (uri.path.startsWith('/api/posts/')) {
            return response({
              'post_list': [
                {'bid': '101', 'title': '动态标题', 'content': '正文', 'username': '小明', 'uid': '1'},
              ],
            });
          }
          if (uri.path.startsWith('/api/seiga/')) {
            return response({
              'seiga_list': [
                {'sid': 42, 'title': '静画标题'},
              ],
            });
          }
          if (uri.path.startsWith('/api/comment/')) return response({'comment_list': <Object>[]});
          final offset = int.tryParse(uri.queryParameters['offset'] ?? '') ?? 0;
          return response({
            'video_list': List.generate(24, (i) => video(i + offset + 1)),
            'total_count': 48,
          });
        },
  );
  addTearDown(client.close);
  return OttohubClient(
    options: OttohubOptions(
      requestTimeout: const Duration(seconds: 4),
      retryPolicy: const RetryPolicy.none(),
      httpClient: client,
    ),
  );
}

class TestVideo extends VideoPlayerPlatform {
  Size videoSize = const Size(640, 360);
  final events = <int, StreamController<VideoEvent>>{};
  Duration position = Duration.zero;
  int created = 0, disposed = 0, failedStarts = 0;
  Future<void>? nextCreation;
  final _playingPlayers = <int>{};
  bool get playing => _playingPlayers.isNotEmpty;
  @override
  Future<void> init() async {}
  @override
  Future<void> dispose(int playerId) async {
    disposed++;
    _playingPlayers.remove(playerId);
    await events.remove(playerId)?.close();
  }

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    final id = ++created;
    if (id <= failedStarts) throw StateError('模拟线路不可用');
    final pending = nextCreation;
    nextCreation = null;
    if (pending != null) await pending;
    return id;
  }

  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    final stream = events[playerId] = StreamController<VideoEvent>(onCancel: () async {});
    stream.add(
      VideoEvent(
        eventType: VideoEventType.initialized,
        duration: const Duration(seconds: 134),
        size: videoSize,
      ),
    );
    return stream.stream;
  }

  @override
  Future<void> play(int playerId) async {
    _playingPlayers.add(playerId);
  }

  @override
  Future<void> pause(int playerId) async {
    _playingPlayers.remove(playerId);
  }

  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Future<void> seekTo(int playerId, Duration value) async {
    position = value;
  }

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<Duration> getPosition(int playerId) async => position;
  @override
  Widget buildViewWithOptions(VideoViewOptions options) => const ColoredBox(color: Colors.black);
}

Future<TestVideo> mountApp(
  WidgetTester tester, {
  bool tv = false,
  bool setup = false,
  bool diskImageCache = false,
  Stream<Uri>? links,
  Size? size,
  Map<String, Object> values = const {},
  OttohubClient? client,
}) async {
  final video = TestVideo();
  VideoPlayerPlatform.instance = video;
  final initialValues = Map<String, Object>.of(values);
  if (initialValues['preferences'] case final String raw) {
    try {
      if (jsonDecode(raw) case final Map<String, Object?> preferences) {
        preferences.putIfAbsent('diskImageCache', () => diskImageCache);
        initialValues['preferences'] = jsonEncode(preferences);
      }
    } on FormatException {
      // Keep malformed preference fixtures unchanged.
    }
  } else {
    initialValues['preferences'] = jsonEncode({'diskImageCache': diskImageCache});
  }
  SharedPreferences.setMockInitialValues(initialValues);
  final store = await SharedPreferences.getInstance();
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size ?? (tv ? const Size(1280, 720) : const Size(390, 844));
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Sekiya(
      setup: setup,
      links: links,
      store: store,
      client: client ?? fakeApi(),
      tv: tv,
      restore: false,
      platformPlayer: true,
    ),
  );
  await tester.pumpAndSettle();
  return video;
}
