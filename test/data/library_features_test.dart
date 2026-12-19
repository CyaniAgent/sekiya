import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/mapping.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/domain/inline_images.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('本机记录', () {
    late SharedPreferences store;
    const local = Entry(kind: Kind.video, id: '1', uid: '10', title: 'A B');
    const legacy = Entry(kind: Kind.video, id: '7', title: '旧版记录');
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'shelf.7': jsonEncode({
          'history': [local.summary, legacy.summary],
          'positions': {local.key: 60, legacy.key: 25},
          'watched': {local.key: 1700000000000},
        }),
      });
      store = await SharedPreferences.getInstance();
    });
    test('历史以最后打开时间去重，较新的回看进度优先，云端不写回本机', () {
      final shelf = Shelf(store, '7');
      addTearDown(shelf.dispose);
      Entry remote(int id, int time, int progress) => mapEntry(
        ApiObject({
          'video': {'vid': id, 'title': '远端 $id', 'time': '2021-01-01'},
          'last_opened_at': time,
          'last_watch_second': progress,
        }),
        Feed.cloudHistory,
        0,
      );
      final old = remote(1, 1600000000, 85);
      final recent = remote(1, 1900000000, 15);
      final other = remote(2, 1800000000000, 12);
      expect(shelf.position(old), 60);
      final list = shelf.mergedHistory([recent, other, old]);
      expect(list.map((e) => e.id), ['1', '2', '7']);
      expect(shelf.position(list.first), 15);
      expect(shelf.position(list.last), 25);
      expect(shelf.position(local), 60);
      expect(shelf.history, hasLength(2));
      expect(shelf.position(remote(1, 1900000000, 0)), 0);
      shelf.clearHistory();
      expect(shelf.history, isEmpty);
      expect(shelf.position(recent), 15);
      expect(shelf.mergedHistory([recent, other]), hasLength(2));
      expect(shelf.watchedAt(local), 0);
    });
    test('屏蔽规则按账号持久化、规范化，撤销单条规则不影响其他规则', () {
      final shelf = Shelf(store, '7');
      expect(shelf.changeRule(BlockType.keyword, '  a   B '), isTrue);
      expect(shelf.changeRule(BlockType.keyword, 'A b'), isFalse);
      expect(shelf.changeRule(BlockType.author, 'UID 010', label: '用户'), isTrue);
      expect(shelf.changeRule(BlockType.video, 'OV7'), isTrue);
      expect(shelf.changeRule(BlockType.video, '0'), isFalse);
      expect(shelf.changeRule(BlockType.author, '1.5'), isFalse);
      final next = Shelf(store, '7');
      expect(next.rules.blocks(local), isTrue);
      expect(next.rules.blocks(legacy), isTrue);
      expect(
        next.rules.blocks(const Entry(kind: Kind.post, id: '7', uid: '10', title: 'A B')),
        isFalse,
      );
      next.changeRule(BlockType.author, '10', remove: true);
      expect(next.rules.blocks(local), isTrue);
      next.changeRule(BlockType.keyword, 'a b', remove: true);
      expect(next.rules.blocks(local), isFalse);
      expect(Shelf(store, 'other').rules.count, 0);
    });
  });
  test('图文解析兼容转义语法、带括号的 URL、重复图与不安全协议', () {
    final content = InlineImages(
      r'前![](https://img.example/a(1).jpg)中![图]\(https://img.example/a(1).jpg\)后',
    );
    expect(content.preview(), '前[图片]中[图片]后');
    expect(content.urls, ['https://img.example/a(1).jpg']);
    expect(
      InlineImages('![](file:///demo) ![](http://example.org/) ![](https://user@example.org/z)')
          .hasImages,
      isFalse,
    );
  });
  test('续写频道草稿保护可见范围、转发关系和标签', () {
    final draft = CreatorDraft.fromRecord(
      ApiObject({
        'content': '段落',
        'forward_bid': 7,
        'tag': '["星空","旅行","星空"]',
        'channel_id': 12,
        'channel_section_id': 23,
        'channel_only_visible': 1,
      }),
    );
    expect(draft.fields, containsPair('channel_only_visible', 1));
    expect(draft.fields, containsPair('channel_section_id', 23));
    expect(draft.fields, containsPair('forward_bid', 7));
    expect(draft.fields, containsPair('attached_vid', 0));
    expect(draft.fields, containsPair('tag', '["星空","旅行"]'));
  });
}
