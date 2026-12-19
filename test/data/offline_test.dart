import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';

import 'dart:typed_data';

import 'package:sekiya/data/offline.dart';
import 'package:sekiya/domain/content.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Server implements HttpClientAdapter {
  _Server(this.onRequest);
  final Future<ResponseBody> Function(RequestOptions request) onRequest;

  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? body,
    Future<void>? cancelFuture,
  ) => onRequest(request);
  @override
  void close({bool force = false}) {}
}

void main() {
  group('离线缓存', () {
    const item = Entry(kind: Kind.video, id: '81', title: '测试片段');
    final url = Uri.parse('https://example.org/video.mp4?sign=private');
    const bytes = [0, 0, 0, 12, 102, 116, 121, 112, 109, 112, 52, 50];
    late Directory dir;
    late SharedPreferences store;
    late Downloads downloads;
    late Future<ResponseBody> Function(RequestOptions) send;
    late File file;
    setUp(() async {
      dir = await Directory.systemTemp.createTemp('sekiya-cache-test-');
      SharedPreferences.setMockInitialValues({});
      store = await SharedPreferences.getInstance();
      downloads = Downloads(
        store,
        '42',
        directory: () async => dir,
        createClient: () => Dio()..httpClientAdapter = _Server(send),
      );
      file = File('${dir.path}/offline/42/81.mp4');
      await downloads.init();
    });
    tearDown(() async {
      downloads.dispose();
      await dir.delete(recursive: true);
    });

    ResponseBody response({
      int status = 206,
      String? range = 'bytes 0-11/12',
      String type = 'video/mp4',
      int? length = 12,
      List<int> body = bytes,
      String? etag,
    }) => ResponseBody(
      Stream.value(Uint8List.fromList(body)),
      status,
      headers: {
        'content-type': [type],
        if (etag != null) 'etag': [etag],
        if (range != null) 'content-range': [range],
        if (length != null) 'content-length': ['$length'],
      },
    );

    test('整文件 206 正确落盘，重启可播放，账号隔离且索引不记录签名 URL', () async {
      send = (_) async => response();
      await downloads.download(item, url);
      expect(downloads.issue(item), isNull);
      expect(downloads.has(item), isTrue);
      expect(await file.readAsBytes(), bytes);
      expect(store.getStringList('downloads.42')!.single, isNot(contains('private')));
      final restored = Downloads(store, '42', directory: () async => dir);
      final guest = Downloads(store, 'guest', directory: () async => dir);
      addTearDown(restored.dispose);
      addTearDown(guest.dispose);
      await restored.init();
      await guest.init();
      expect(restored.has(item), isTrue);
      expect(guest.files, isEmpty);
      expect((await restored.controller(item)).dataSource, file.uri.toString());
      await restored.remove(item);
      expect(await file.exists(), isFalse);
      expect(store.getStringList('downloads.42'), isEmpty);
    });

    test('仅导出当前账号的完整视频，选择目标后再次验证，取消不改文件', () async {
      send = (_) async => response();
      const movie = Entry(kind: Kind.video, id: '81', title: '../片段: 夏夜? ** 演示');
      final output = File('${dir.path}/saved.mp4');
      Future<bool> save() => downloads.exportVideo(
        movie,
        pickPath: (name) async {
          expect(name, 'OV81 片段 夏夜 演示.mp4');
          return output.path;
        },
      );
      await expectLater(save(), throwsStateError);
      await downloads.download(movie, url);
      expect(await downloads.exportVideo(movie, pickPath: (_) async => null), isFalse);
      expect(await output.exists(), isFalse);
      expect(await save(), isTrue);
      expect(await output.readAsBytes(), bytes);
      expect(await file.readAsBytes(), bytes);
      await expectLater(
        downloads.exportVideo(movie, pickPath: (_) async => file.path),
        throwsArgumentError,
      );
      await expectLater(
        downloads.exportVideo(
          movie,
          pickPath: (_) async {
            await file.writeAsBytes([0]);
            return output.path;
          },
        ),
        throwsStateError,
      );
      expect(await output.readAsBytes(), bytes);
      expect(await dir.list().where((e) => e.path.contains('.sekiya-')).isEmpty, isTrue);
    });

    test('200 无长度和完整 206 均支持，恢复时不展示损坏文件', () async {
      send = (_) async => response(status: 200, range: null, length: null);
      await downloads.download(item, url);
      expect(downloads.has(item), isTrue);
      await file.writeAsBytes(bytes.take(3).toList());
      final restored = Downloads(store, '42', directory: () async => dir);
      addTearDown(restored.dispose);
      await restored.init();
      expect(restored.files, isEmpty);
    });

    test('拒绝尾段、缺失范围、错误长度、播放列表和错误页；可重新解析后重试', () async {
      for (final bad in [
        response(range: 'bytes 10-21/22'),
        response(range: null),
        response(body: [35, 69, 88, 84, 77, 51, 85]),
        response(body: [32, 60, 104, 116, 109, 108]),
        response(length: 10),
        response(type: 'application/vnd.apple.mpegurl'),
        response(status: 200, range: null, type: 'text/html'),
        response(status: 403),
      ]) {
        send = (_) async => bad;
        await downloads.download(item, url);
        expect(downloads.issue(item), isNotEmpty);
        expect(downloads.items.single, item);
        expect(downloads.has(item), isFalse);
        expect(await file.exists(), isFalse);
        expect(await File('${file.path}.part').exists(), isFalse);
      }
      send = (request) async {
        expect(request.uri.path, '/updated.mp4');
        return response();
      };
      await downloads.download(item, null, resolve: () async => url.resolve('/updated.mp4'));
      expect(downloads.issue(item), isNull);
      expect(downloads.files.single, item);
      expect(downloads.items, hasLength(1));
    });

    test('下载中重复点击不会发出第二次请求，取消不报失败且无残留', () async {
      final received = Completer<void>();
      final finish = Completer<void>();
      downloads.addListener(() {
        if (!received.isCompleted && downloads.transferred(item) >= 6) received.complete();
      });
      var requests = 0;
      send = (request) async {
        requests++;
        Stream<List<int>> parts() async* {
          yield bytes.take(6).toList();
          await finish.future;
          yield bytes.skip(6).toList();
        }

        return ResponseBody(
          parts().map(Uint8List.fromList),
          200,
          headers: {
            'content-length': ['12'],
          },
        );
      };
      final future = downloads.download(item, url);
      await received.future.timeout(const Duration(seconds: 4));
      expect(downloads.progress(item), .5);
      await downloads.download(item, url);
      expect(requests, 1);
      downloads.cancel(item);
      finish.complete();
      await future;
      expect(downloads.issue(item), isNull);
      expect(downloads.items, isEmpty);
      expect(await file.exists(), isFalse);
      expect(await File('${file.path}.part').exists(), isFalse);
    });

    Future<void> pauseAtHalf({String? etag = '"part"'}) async {
      send = (_) async => response(body: bytes.sublist(0, 6), etag: etag);
      void pause() {
        if (downloads.transferred(item) == 6) downloads.pause(item);
      }

      downloads.addListener(pause);
      await downloads.download(item, url);
      downloads.removeListener(pause);
      expect(downloads.has(item), isFalse);
      expect(downloads.paused(item), isTrue);
      expect(downloads.transferred(item), 6);
      expect(downloads.total(item), 12);
      expect(await File('${file.path}.part').readAsBytes(), bytes.take(6));
    }

    test('分段响应可拼接，签名过期时重新解析并发送 If-Range', () async {
      var calls = 0, renewals = 0;
      send = (r) async {
        expect(r.headers.containsKey('Authorization'), isFalse);
        if (++calls == 1) {
          return response(
            range: 'bytes 0-5/12',
            length: 6,
            body: bytes.sublist(0, 6),
            etag: '"v1"',
          );
        }
        expect(r.headers['Range'], 'bytes=6-');
        expect(r.headers['If-Range'], '"v1"');
        if (calls == 2) return response(status: 403);
        expect(r.uri.path, '/new.mp4');
        return response(range: 'bytes 6-11/12', length: 6, body: bytes.sublist(6), etag: '"v1"');
      };
      await downloads.download(
        item,
        url,
        resolve: () async {
          renewals++;
          return url.resolve('/new.mp4');
        },
      );
      expect(renewals, 1);
      expect(calls, 3);
      expect(await file.readAsBytes(), bytes);
      expect(await File('${file.path}.part.json').exists(), isFalse);
    });

    test('暂停后重启可续传，保存记录无签名，其他用户不可见', () async {
      await pauseAtHalf();
      final meta = File('${file.path}.part.json');
      expect(await meta.readAsString(), isNot(contains('private')));
      final guest = Downloads(store, 'guest', directory: () async => dir);
      addTearDown(guest.dispose);
      await guest.init();
      expect(guest.items, isEmpty);
      downloads.dispose();
      send = (r) async {
        expect(r.headers['Range'], 'bytes=6-');
        expect(r.headers['If-Range'], '"part"');
        return response(range: 'bytes 6-11/12', length: 6, body: bytes.sublist(6), etag: '"part"');
      };
      downloads = Downloads(
        store,
        '42',
        directory: () async => dir,
        createClient: () => Dio()..httpClientAdapter = _Server(send),
      );
      await downloads.init();
      expect(downloads.items.single.id, item.id);
      expect(downloads.paused(item), isTrue);
      await downloads.download(item, null, resolve: () async => url);
      expect(await file.readAsBytes(), bytes);
      expect(await meta.exists(), isFalse);
    });

    test('截断会重试，支持续传时只取剩余内容', () async {
      var calls = 0;
      send = (r) async {
        if (++calls == 1) return response(body: bytes.sublist(0, 4), etag: '"abc"');
        expect(r.headers['Range'], 'bytes=4-');
        return response(range: 'bytes 4-11/12', body: bytes.sublist(4), length: 8, etag: '"abc"');
      };
      await downloads.download(item, url);
      expect(calls, 2);
      expect(await file.readAsBytes(), bytes);
    });

    for (final status in [200, 206, 416]) {
      test('服务器忽略 Range 或内容变化 ($status)，丢弃旧片段重新写入', () async {
        await pauseAtHalf();
        final different = [...bytes]..[3] = 33;
        var calls = 0;
        send = (r) async {
          if (++calls == 1) {
            expect(r.headers['Range'], 'bytes=6-');
            if (status != 200) {
              return response(
                status: status,
                range: 'bytes 6-11/12',
                length: 6,
                body: different.sublist(6),
                etag: '"other"',
              );
            }
          } else {
            expect(r.headers.containsKey('Range'), isFalse);
          }
          return response(status: 200, range: null, body: different);
        };
        await downloads.download(item, url);
        expect(await file.readAsBytes(), different);
        expect(calls, status == 200 ? 1 : 2);
      });
    }

    test('未提供验证器会比对重叠字节，移除暂停任务清理本地片段', () async {
      await pauseAtHalf(etag: null);
      var calls = 0;
      send = (r) async {
        if (++calls == 1) {
          expect(r.headers['Range'], 'bytes=0-');
          return response(body: [0, 1, ...bytes.skip(2)]);
        }
        return response(status: 403);
      };
      await downloads.download(item, url);
      expect(downloads.has(item), isFalse);
      expect(calls, 2);
      await pauseAtHalf();
      await downloads.dismiss(item);
      expect(await File('${file.path}.part').exists(), isFalse);
      expect(await File('${file.path}.part.json').exists(), isFalse);
      expect(downloads.items, isEmpty);
    });

    test('优先当前直连线路，HLS 和音频不能误存为视频', () {
      final hls = Uri.parse('https://example.org/a.m3u8?signature=1');
      final alt = url.resolve('/alt.mp4');
      final playable = Playable(item, {'默认线路': url, '海外线路': alt, 'HLS': hls});
      expect(playable.downloadSource('海外线路'), alt);
      expect(playable.downloadSource('HLS'), url);
      expect(Playable(item, {'默认线路': hls, '仅音频': url}).downloadSource(), isNull);
    });
  });
}
