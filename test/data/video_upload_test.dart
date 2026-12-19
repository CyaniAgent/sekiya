import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sekiya/data/submission.dart';
import 'package:sekiya/data/video_upload.dart';

import '../support.dart';

class _Storage implements HttpClientAdapter {
  final parts = <String, List<int>>{};
  final calls = <String>[];
  bool omitReceipt = false;
  @override
  Future<ResponseBody> fetch(
    RequestOptions request,
    Stream<Uint8List>? body,
    Future<void>? cancel,
  ) async {
    expect(request.method, 'PUT');
    expect(request.headers.containsKey('Authorization'), isFalse);
    expect(request.headers.containsKey('Cookie'), isFalse);
    expect(request.followRedirects, isFalse);
    final name = request.uri.pathSegments.last;
    calls.add(name);
    final data = BytesBuilder();
    await for (final bytes in body!) {
      data.add(bytes);
    }
    expect(data.length, int.parse(request.headers['content-length'].toString()));
    parts[name] = data.takeBytes();
    return ResponseBody.fromString(
      '',
      200,
      headers: {
        if (!omitReceipt) 'etag': ['"part-$name"'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

XFile _fixture(Uint8List bytes, String name) {
  final dir = Directory.systemTemp.createTempSync('sekiya-staged-video-');
  addTearDown(() => dir.delete(recursive: true));
  final file = File('${dir.path}/$name')..writeAsBytesSync(bytes);
  return XFile(file.path);
}

XFile _movie(int size, {bool long = false}) {
  final bytes = Uint8List(size);
  final data = ByteData.sublistView(bytes);
  final header = long ? 48 : 36;
  final at = size - header;
  data.setUint32(0, at);
  data.setUint32(4, 0x6d646174);
  data.setUint32(at, header);
  data.setUint32(at + 4, 0x6d6f6f76);
  data.setUint32(at + 8, header - 8);
  data.setUint32(at + 12, 0x6d766864);
  if (long) {
    data.setUint8(at + 16, 1);
    data.setUint32(at + 36, 1000);
    data.setUint64(at + 40, 123750);
  } else {
    data.setUint32(at + 28, 1000);
    data.setUint32(at + 32, 12250);
  }
  return _fixture(bytes, 'demo.mp4');
}

void main() {
  test('从文件尾解析视频时长，拒绝伪装为封面或视频的文件', () async {
    final a = await SelectedMedia.read(_movie(128), cover: false);
    final b = await SelectedMedia.read(_movie(512, long: true), cover: false);
    expect(a.duration, 12);
    expect(b.duration, 124);
    for (final cover in [true, false]) {
      final f = _fixture(Uint8List(128), cover ? 'demo.jpg' : 'demo.mp4');
      await expectLater(SelectedMedia.read(f, cover: cover), throwsA(isA<SubmissionIssue>()));
    }
  });

  test('大文件有序流式上传，取得全部回执才合并并使用服务端返回路径', () async {
    final storage = _Storage();
    var completed = 0;
    final api = fakeApi(
      handler: (r) async {
        if (r.url.path.endsWith('video-presigned-multipart')) {
          expect(r.url.queryParameters['part_count'], '2');
          return response({
            'upload_id': 'u1',
            'file_name': 'film.mp4',
            'path': 'slot',
            'part_count': 2,
            'min_part_size': 5 * 1024 * 1024,
            'parts': [
              for (final n in [2, 1]) {'part_number': n, 'url': 'https://example.org/$n'},
            ],
          });
        }
        expect(r.url.path, '/api/video/multipart-complete');
        final json = jsonDecode(utf8.decode(r.bodyBytes));
        expect(json['parts'], [
          {'part_number': 1, 'etag': '"part-1"'},
          {'part_number': 2, 'etag': '"part-2"'},
        ]);
        expect(json['file_name'], 'film.mp4');
        expect(json['upload_id'], 'u1');
        completed++;
        return response({'path': 'cloud/final.mp4'});
      },
    )..token = 'example';
    final task = VideoUpload(api, storage: Dio()..httpClientAdapter = storage);
    addTearDown(task.close);
    final media = await SelectedMedia.read(_movie(5 * 1024 * 1024 + 100), cover: false);
    final steps = <double>[];
    expect(await task.send(media, steps.add), 'cloud/final.mp4');
    expect(steps.last, 1);
    expect(storage.calls, ['1', '2']);
    expect(storage.parts['1']!.length, 5 * 1024 * 1024);
    expect(storage.parts['2']!.length, 100);
    expect(storage.parts['2']!.last, 12250 % 256);
    expect(completed, 1);
    storage.omitReceipt = true;
    await expectLater(task.send(media, steps.add), throwsA(isA<SubmissionIssue>()));
    expect(completed, 1);
    expect(storage.calls, ['1', '2', '1']);
  });

  test('小视频、封面选择不同签名，拒绝非 HTTPS、超限、取消和账号切换', () async {
    final storage = _Storage();
    var secure = true, limit = 1024;
    final api = fakeApi(
      handler: (r) async {
        final cover = r.url.path.endsWith('cover-presigned');
        expect(r.url.queryParameters['extension'], cover ? 'jpg' : 'mp4');
        final name = cover ? 'cover.jpg' : 'clip.mp4';
        return response({
          'url': '${secure ? 'https' : 'http'}://example.org/$name',
          'path': 'cloud/$name',
          'max_file_size': limit,
        });
      },
    )..token = 'test';
    final task = VideoUpload(api, storage: Dio()..httpClientAdapter = storage);
    addTearDown(task.close);
    final movie = await SelectedMedia.read(_movie(128), cover: false);
    final image = await SelectedMedia.read(
      _fixture(Uint8List.fromList([255, 216, 255, ...List.filled(10, 0)]), 'cover.jpeg'),
      cover: true,
    );
    expect(await task.send(movie, (_) {}), 'cloud/clip.mp4');
    expect(await task.send(image, (_) {}), 'cloud/cover.jpg');
    secure = false;
    await expectLater(task.send(movie, (_) {}), throwsA(isA<SubmissionIssue>()));
    secure = true;
    limit = 10;
    await expectLater(task.send(movie, (_) {}), throwsA(isA<SubmissionIssue>()));
    api.token = 'other';
    await expectLater(task.send(movie, (_) {}), throwsA(isA<SubmissionIssue>()));
    task.cancel();
    await expectLater(task.send(movie, (_) {}), throwsA(isA<SubmissionIssue>()));
    expect(storage.calls, ['clip.mp4', 'cover.jpg']);
  });
}
