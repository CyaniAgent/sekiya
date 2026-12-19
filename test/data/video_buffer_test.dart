import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sekiya/player/video_buffer.dart';

void main() {
  late HttpServer origin;
  late Uri source;
  late HttpClient reader;
  late VideoBuffer buffer;
  final content = Uint8List.fromList(List.generate(400000, (i) => i % 251));
  setUp(() async {
    origin = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    source = Uri.parse('http://127.0.0.1:${origin.port}/movie.mp4?sign=private');
    reader = HttpClient();
    buffer = VideoBuffer(source);
  });
  tearDown(() async {
    reader.close(force: true);
    buffer.close();
    await origin.close(force: true);
  });
  Future<Uint8List> read(Uri local, int start, int end) async {
    final req = await reader.getUrl(local);
    req.headers.set('range', 'bytes=$start-$end');
    final data = await req.close();
    expect(data.statusCode, 206);
    expect(data.headers.value('content-range'), 'bytes $start-$end/${content.length}');
    return Uint8List.fromList(await data.expand((s) => s).toList());
  }

  test('点播播放中断只补缺失的字节，跳转按需请求、回看命中缓存，结束后清理', () async {
    // The reader may finish before the server's last flush future completes.
    // Wait for accounting before another range can supersede this reader.
    Future<void> expectDelivered(int bytes) async {
      final elapsed = Stopwatch()..start();
      while (buffer.deliveredBytes < bytes && elapsed.elapsed < const Duration(seconds: 2)) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(buffer.deliveredBytes, bytes);
    }

    final ranges = <int>[];
    origin.listen((request) async {
      final res = request.response;
      final header = request.headers.value('range')!;
      final parts = RegExp(r'bytes=(\d+)-(\d+)').firstMatch(header)!;
      final start = int.parse(parts.group(1)!);
      final end = min(int.parse(parts.group(2)!), content.length - 1);
      ranges.add(start);
      res.statusCode = 206;
      res.headers.set('content-range', 'bytes $start-$end/${content.length}');
      res.headers.set('etag', '"rev-1"');
      res.headers.contentType = ContentType('video', 'mp4');
      if (ranges.length == 1) {
        res.add(content.sublist(start, 4096));
      } else {
        res.add(content.sublist(start, end + 1));
      }
      await res.close();
    });
    final url = await buffer.open();
    expect(url, isNot(source));
    expect(url.query, isEmpty);
    expect(url.host, '127.0.0.1');
    expect(buffer.deliveredBytes, 0);
    expect(await read(url, 100, 12000), content.sublist(100, 12001));
    await expectDelivered(11901);
    expect(ranges, [0, 4096]);
    expect(await read(url, 3000, 6500), content.sublist(3000, 6501));
    expect(ranges, hasLength(2));
    await expectDelivered(11901 + 3501);
    expect(await read(url, 250000, 399999), content.sublist(250000));
    expect(ranges, [0, 4096, 256 * 1024]);
    await expectDelivered(11901 + 3501 + 150000);
    final other = await (await reader.getUrl(url.replace(path: '/no-file'))).close();
    expect(other.statusCode, 404);
    await other.drain<void>();
    final bad = await reader.getUrl(url);
    bad.headers.set('range', 'bytes=400000-');
    final result = await bad.close();
    expect(result.statusCode, 416);
    await result.drain<void>();
    buffer.close();
    await expectLater(reader.getUrl(url).then((q) => q.close()), throwsA(isA<IOException>()));
  });

  test('直连不支持 Range 时回退到原生地址', () async {
    origin.listen((req) async {
      req.response.add(content.sublist(0, 32));
      await req.response.close();
    });
    expect(await buffer.open(), source);
  });
}
