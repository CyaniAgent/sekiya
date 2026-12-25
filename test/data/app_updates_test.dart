import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sekiya/data/app_updates.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('dev.skono.sekiya/updates');
final _digest = 'a' * 64;

Map<String, Object?> _asset(String edition, String abi) => {
  'name': 'Sekiya-$edition-0.10.0-$abi.apk',
  'digest': 'sha256:$_digest',
  'size': 4,
  'state': 'uploaded',
  'browser_download_url': 'https://example.org/untrusted.apk',
};

Map<String, Object?> _release() => {
  'tag_name': 'v0.10.0',
  'prerelease': false,
  'draft': false,
  'body': '  更新内容  ',
  'assets': [
    for (final edition in ['mobile', 'tv'])
      for (final abi in ['arm64-v8a', 'armeabi-v7a', 'universal', 'x86_64']) _asset(edition, abi),
  ],
};

AppRelease? _parse(Map<String, Object?> data, {String current = '0.9.9'}) =>
    AppRelease.fromJson(data, current: current, tv: false, abi: 'arm64-v8a');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('正式版按数字比较版本，只允许同设备类型和相同架构的包', () {
    expect(_parse(_release(), current: '1.0.0'), isNull);
    expect(_parse(_release(), current: '0.10.0'), isNull);
    for (final tv in [true, false]) {
      for (final abi in ['arm64-v8a', 'armeabi-v7a', 'universal', 'x86_64']) {
        final item = AppRelease.fromJson(_release(), current: '0.9.9', tv: tv, abi: abi)!;
        final edition = tv ? 'tv' : 'mobile';
        expect(item.name, 'Sekiya-$edition-0.10.0-$abi.apk');
        expect(item.url.host, 'github.com');
        expect(item.url.path, '/CyaniAgent/sekiya/releases/download/v0.10.0/${item.name}');
        expect(item.notes, '更新内容');
        expect(item.digest, _digest);
      }
    }
  });

  test('非正式版、未知包型、重复或无有效摘要的附件不误报已是最新', () {
    final valid = _asset('mobile', 'arm64-v8a');
    for (final invalid in <Map<String, Object?>>[
      {'prerelease': true},
      {'draft': true},
      {'tag_name': 'v0.10.0-rc1'},
      {'tag_name': 'v0.10.0/../other'},
      {'assets': <Object>[]},
      {
        'assets': [valid, valid],
      },
      {
        'assets': [_asset('mobile', 'universal')],
      },
      {
        'assets': [_asset('tv', 'arm64-v8a')],
      },
      for (final changes in <Map<String, Object?>>[
        {'size': 0},
        {'size': 536870913},
        {'digest': null},
        {'digest': 'sha256:123'},
        {'digest': 'md5:$_digest'},
        {'state': 'uploading'},
      ])
        {
          'assets': [
            {...valid, ...changes},
          ],
        },
    ]) {
      expect(() => _parse({..._release(), ...invalid}), throwsFormatException, reason: '$invalid');
    }
    expect(
      () => AppRelease.fromJson(_release(), current: '0.1.0', tv: true, abi: 'unknown'),
      throwsFormatException,
    );
  });

  test('自动检查按本机限频，禁用和无痕均不记录检查时间，校时后可恢复', () async {
    SharedPreferences.setMockInitialValues({});
    final store = await SharedPreferences.getInstance();
    final prefs = Preferences(store, tv: false);
    addTearDown(prefs.dispose);
    final now = DateTime.utc(2026, 12, 22);
    expect(prefs.canCheckUpdates, isTrue);
    prefs.toggle(Option.privateMode, true);
    expect(prefs.beginUpdateCheck(now), isFalse);
    prefs.toggle(Option.privateMode, false);
    prefs.toggle(Option.autoCheckUpdates, false);
    expect(prefs.beginUpdateCheck(now), isFalse);
    prefs.toggle(Option.autoCheckUpdates, true);
    expect(prefs.beginUpdateCheck(now), isTrue);
    final restored = Preferences(store, tv: false);
    addTearDown(restored.dispose);
    expect(restored.beginUpdateCheck(now.add(const Duration(hours: 23))), isFalse);
    expect(restored.beginUpdateCheck(now.add(const Duration(days: 1))), isTrue);
    expect(restored.beginUpdateCheck(now), isTrue);
  });

  test('检查只取公开元数据，异常响应与没有新版区分开', () async {
    final dir = await Directory.systemTemp.createTemp('sekiya-update-prune-');
    addTearDown(() => dir.delete(recursive: true));
    final folder = await Directory('${dir.path}/updates').create();
    for (final name in ['$_digest.apk', '${'b' * 64}.apk', 'update-123.part', 'unrelated.apk']) {
      await File('${folder.path}/$name').create();
    }
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      expect(call.method, 'info');
      return {'version': '0.3.0', 'tv': true, 'abi': 'universal'};
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    var response = http.Response.bytes(utf8.encode(jsonEncode(_release())), 200);
    final service = AppUpdates(
      cache: () async => dir,
      client: () => MockClient((request) async {
        expect(
          request.url.toString(),
          'https://api.github.com/repos/CyaniAgent/sekiya/releases/latest',
        );
        expect(request.followRedirects, isFalse);
        expect(request.headers.containsKey('authorization'), isFalse);
        expect(request.headers.containsKey('cookie'), isFalse);
        return response;
      }),
    );
    expect((await service.check())!.name, 'Sekiya-tv-0.10.0-universal.apk');
    expect(
      folder.listSync().map((f) => f.uri.pathSegments.last),
      unorderedEquals(['$_digest.apk', 'unrelated.apk']),
    );
    response = http.Response.bytes(
      utf8.encode(jsonEncode({..._release(), 'tag_name': 'v0.3.0'})),
      200,
    );
    expect(await service.check(), isNull);
    expect(folder.listSync().single.uri.pathSegments.last, 'unrelated.apk');
    response = http.Response('[]', 200);
    await expectLater(service.check(), throwsFormatException);
    response = http.Response('bad', 503);
    await expectLater(service.check(), throwsA(isA<HttpException>()));
    response = http.Response('a' * 1048577, 200);
    await expectLater(service.check(), throwsFormatException);
  });

  group('更新文件', () {
    late Directory cache;
    final release = _parse(_release())!;
    setUp(() async {
      cache = await Directory.systemTemp.createTemp('sekiya-update-test-');
      addTearDown(() => cache.delete(recursive: true));
    });
    AppUpdates service(http.Client client) =>
        AppUpdates(client: () => client, cache: () async => cache);

    test('允许 GitHub 附件跳转，完整下载后才保留文件，授权重试不重复下载', () async {
      final requests = <Uri>[];
      final updates = service(
        MockClient((request) async {
          requests.add(request.url);
          if (request.url == release.url) {
            return http.Response(
              '',
              302,
              headers: {'location': 'https://release-assets.githubusercontent.com/binary'},
            );
          }
          return http.Response('data', 200);
        }),
      );
      final progress = <int>[];
      await updates.download(release, progress.add);
      await updates.download(release, progress.add);
      expect(requests, [
        release.url,
        Uri.parse('https://release-assets.githubusercontent.com/binary'),
      ]);
      expect(progress, [4, 4]);
      expect(await File('${cache.path}/updates/$_digest.apk').readAsString(), 'data');
      expect(cache.listSync().whereType<File>(), isEmpty);
    });

    test('拦截非 HTTPS 或非发布站跳转，不保存短文件或超长文件', () async {
      for (final response in [
        for (final location in ['http://github.com/apk', 'https://example.org/apk'])
          http.Response('', 302, headers: {'location': location}),
        http.Response('123', 200),
        http.Response('12345', 200),
      ]) {
        final updates = service(MockClient((_) async => response));
        await expectLater(updates.download(release, (_) {}), throwsA(isA<Exception>()));
        expect(cache.listSync(recursive: true).whereType<File>(), isEmpty);
      }
    });

    test('取消流式下载清理半包，已在写入时拒绝重复请求', () async {
      final started = Completer<void>();
      final data = StreamController<List<int>>();
      final updates = service(
        MockClient.streaming((request, stream) async {
          data.add([1, 2]);
          return http.StreamedResponse(data.stream, 200);
        }),
      );
      final transfer = updates.download(release, (_) => started.complete());
      await started.future;
      await expectLater(updates.download(release, (_) {}), throwsA(isA<HttpException>()));
      updates.cancel();
      final failure = expectLater(transfer, throwsFormatException);
      await data.close();
      await failure;
      expect(cache.listSync(recursive: true).whereType<File>(), isEmpty);
    });
  });
}
