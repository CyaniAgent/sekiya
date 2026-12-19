import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sekiya/data/library.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/domain/markdown_edit.dart';
import 'package:sekiya/domain/media_expiry.dart';
import 'package:sekiya/ui/feed_model.dart';

import '../support.dart';

void main() {
  test('选区编辑可反选、切回原文、处理多行和末尾换行', () {
    const input = TextEditingValue(
      text: '前你好后',
      selection: TextSelection(baseOffset: 3, extentOffset: 1),
    );
    final bold = MarkdownEdit.bold.apply(input);
    expect(bold.text, '前**你好**后');
    expect(bold.selection.textInside(bold.text), '你好');
    expect(MarkdownEdit.bold.apply(bold).text, input.text);
    const lines = TextEditingValue(
      text: '甲\n乙\n丙',
      selection: TextSelection(baseOffset: 0, extentOffset: 4),
    );
    final ordered = MarkdownEdit.ordered.apply(lines);
    expect(ordered.text, '1. 甲\n2. 乙\n丙');
    expect(MarkdownEdit.ordered.apply(ordered).text, lines.text);
    final link = MarkdownEdit.link.apply(input);
    expect(link.selection.textInside(link.text), 'https://');
    expect(link.text, '前[你好](https://)后');
    final empty = MarkdownEdit.italic.apply(TextEditingValue.empty);
    expect(empty.selection.baseOffset, 1);
  });

  test('显式到期时间支持秒、毫秒和带签名的资源，未知参数不误判', () {
    final now = DateTime.utc(2026, 1, 2);
    final seconds = now.millisecondsSinceEpoch ~/ 1000;
    bool stale(String query) => needsRenewal(Uri.parse('https://example.org/v?$query'), now: now);
    expect(stale('expires=$seconds'), isTrue);
    expect(stale('deadline=${now.millisecondsSinceEpoch + 29000}'), isTrue);
    expect(stale('X-Amz-Date=20260101T235930Z&X-Amz-Expires=60'), isTrue);
    expect(stale('X-Goog-Date=20260102T000000Z&X-Goog-Expires=80'), isFalse);
    expect(stale('timestamp=123&token=opaque'), isFalse);
    expect(stale('exp=unknown'), isFalse);
  });

  test('重复预取只读一次，翻页复用结果，切换会话及无痕后清空公开首屏', () async {
    final offsets = <int>[];
    final waiting = Completer<http.Response>();
    final api = fakeApi(
      handler: (r) async {
        final offset = int.parse(r.url.queryParameters['offset']!);
        offsets.add(offset);
        if (offset == 1) return waiting.future;
        return response({
          'video_list': [video(1)],
          'total_count': 2,
        });
      },
    );
    addTearDown(api.close);
    final lib = Library(api)..setSession(1, private: false);
    const query = (feed: Feed.latest, argument: '');
    final model = FeedModel(lib, query);
    addTearDown(model.dispose);
    await model.open(cache: true);
    expect(lib.recent(query)!.entries.single.id, '1');
    model.preload();
    model.preload();
    expect(model.items.single.id, '1');
    final pending = model.next();
    waiting.complete(
      response({
        'video_list': [video(2)],
        'total_count': 2,
      }),
    );
    await pending;
    expect(model.items.map((e) => e.id), ['1', '2']);
    expect(offsets, [0, 1]);
    lib.setSession(2, private: false);
    expect(lib.recent(query), isNull);
    lib.setSession(2, private: true);
    await model.refresh();
    expect(lib.recent(query), isNull);
  });

  test('直播源去重，保留多个同名线路、主播、房间标签和备用地址', () async {
    final api = fakeApi(
      handler: (r) async {
        expect(r.url.host, 'otoo.live');
        expect(r.headers.containsKey('authorization'), isFalse);
        if (r.url.path == '/api/live/list') {
          return response({
            'list': [
              {
                'uuid': 'room',
                'owner_uid': 91,
                'owner_name': '测试主播',
                'online': true,
                'viewers': 19,
                'hls': 'https://a.example/abc.m3u8',
                'stream': 'abc',
                'bili_play_url': 'https://d.example/abc.m3u8',
                'tags': [
                  '美食',
                  '美食',
                  {'name': '生活'},
                ],
              },
            ],
          });
        }
        return response({
          'lines': [
            {'name': '线路', 'base': 'https://a.example/'},
            {'name': '线路', 'base': 'https://b.example/'},
            {'name': '线路', 'base': 'https://c.example/live/'},
            {'name': '不可用', 'base': 'http://bad.example'},
          ],
        });
      },
    );
    addTearDown(api.close);
    final data = await Library(api).resolve(const Entry(kind: Kind.live, id: 'room', title: ''));
    expect(data.item.uid, '91');
    expect(data.tags, ['美食', '生活']);
    expect(data.sources.keys, ['默认线路', '线路', '线路 2', '备用线路']);
    expect(data.sources['线路 2'].toString(), 'https://c.example/live/abc.m3u8');
  });
}
