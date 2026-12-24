import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/mapping.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/feed_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  test('API 记录映射保留动态字段，并把弹幕排序与过滤', () {
    final item = mapEntry(
      ApiObject({
        'vid': 42,
        'title': '作品',
        'content_type': 'video',
        'view_count': '12345',
        'cover_preview_url': 'https://cdn.example/cover.jpg',
        'username': '作者',
      }),
      Feed.following,
      0,
    );
    expect(item.kind, Kind.video);
    expect(item.id, '42');
    expect(item.views, 12345);
    expect(item.cover, 'https://cdn.example/cover.jpg');

    final bullets = mapBullets([
      Danmaku({'time': 2.4, 'text': ' 后到 ', 'color': '#12abEF', 'mode': 'top'}),
      Danmaku({'time': 0, 'text': '先到'}),
      Danmaku({'time': -1, 'text': '忽略'}),
      Danmaku({'time': double.nan, 'text': '忽略'}),
      Danmaku({'time': 1, 'text': '   '}),
    ]);
    expect(bullets.map((b) => b.text), ['先到', '后到']);
    expect(bullets.last.at, 2400);
    expect(bullets.last.color, 0xff12abef);
    expect(bullets.last.mode, 'top');
  });

  test('动态内嵌视频只在可用时显示，时间跨年也能按昨天显示', () {
    final post = mapEntry(
      ApiObject({
        'bid': '7',
        'attached_vid': 43,
        'attached_video': {'vid': 43, 'title': '内嵌视频', 'is_gore': 1},
      }),
      Feed.posts,
      0,
    );
    expect(post.videoId, '43');
    expect(post.attachedVideo?.title, '内嵌视频');
    expect(post.attachedVideo?.sensitive, isTrue);
    final unavailable = mapEntry(
      ApiObject({
        'bid': 8,
        'attached_vid': 44,
        'attached_video': {'vid': 44, 'is_unavailable': true},
      }),
      Feed.posts,
      1,
    );
    expect(unavailable.videoId, isEmpty);
    expect(timelineDate('2025-12-31 18:04:00', now: DateTime(2026, 1, 1)), '昨天 18:04');
    expect(timelineDate('未知时间'), '未知时间');
  });

  test('安全与摘要格式只保留预期字段', () {
    expect(webUri('https://video.example/watch?id=1')?.host, 'video.example');
    expect(webUri('http://video.example/watch'), isNull);
    expect(webUri('https://user:password@video.example/'), isNull);
    expect(webUri('file:///secret.mp4'), isNull);

    const item = Entry(
      kind: Kind.video,
      id: '42',
      title: '作品',
      cover: 'https://signed.example/image?token=private',
    );
    expect(item.summary.keys, containsAll(['kind', 'id', 'title', 'author', 'uid', 'duration']));
    expect(item.summary.values, isNot(contains(item.cover)));
    expect(durationLabel(3661), '1:01:01');
    expect(compactCount(12345), '1.2万');
  });

  test('本地摘要保留公开封面和变体，读取旧数据时拒绝临时凭据和非法地址', () {
    const public = 'https://cdn.example.org/cover.png?width=640';
    const item = Entry(
      kind: Kind.video,
      id: '3',
      title: '示例',
      cover: '$public#preview',
      views: 34,
      likes: 5,
      when: '2026-05-04',
      sensitive: true,
    );
    final summary = item.summary;
    expect(summary['cover'], public);
    final restored = Entry.fromSummary(summary)!;
    expect(restored.cover, public);
    expect(restored.views, 34);
    expect(restored.likes, 5);
    expect(restored.when, item.when);
    expect(restored.sensitive, isTrue);
    for (final bad in [
      null,
      12,
      'http://example.org/test',
      'https://test@example.org/a',
      '$public&Signature=secret',
      '$public&exp=1800000000',
      '$public&X-Amz-Credential=x',
    ]) {
      expect(Entry.fromSummary({...summary, 'cover': bad})!.cover, isEmpty);
    }
    summary.remove('cover');
    expect(Entry.fromSummary(summary)!.cover, isEmpty);
  });

  test('设置容错回退，观看记录和稍后再看按用户隔离', () async {
    SharedPreferences.setMockInitialValues({
      'preferences': jsonEncode({
        'density': 9999,
        'navigation': 99,
        'order': [1, 1, 3, 2],
      }),
    });
    final store = await SharedPreferences.getInstance();
    final preferences = Preferences(store, tv: false);
    expect(preferences.value(Choice.density), Choice.density.max);
    expect(preferences.value(Choice.navigation), Choice.navigation.max);
    expect(preferences.order, [0, 1, 2, 3]);

    const item = Entry(kind: Kind.video, id: '42', title: '本地记录');
    final guest = Shelf(store, 'guest');
    final account = Shelf(store, '100');
    guest.watch(item, 12);
    guest.toggle(item);
    account.watch(item, 35);
    expect(guest.position(item), 12);
    expect(account.position(item), 35);
    expect(guest.contains(item), isTrue);
    expect(account.contains(item), isFalse);
    expect(account.history.single.title, item.title);
    expect(guest.history, hasLength(1));
    expect(guest.history.single.summary['position'], isNull);

    preferences.dispose();
    guest.dispose();
    account.dispose();
  });

  test('FeedModel 分页可继续加载并在刷新时重置游标', () async {
    final model = FeedModel(Library(fakeApi()), (feed: Feed.recommended, argument: ''));
    addTearDown(model.dispose);

    await model.refresh();
    expect(model.items, hasLength(24));
    expect(model.more, isTrue);
    expect(model.items.first.id, '1');

    await model.next();
    expect(model.items, hasLength(48));
    expect(model.more, isFalse);
    expect(model.items.last.id, '48');

    await model.refresh();
    expect(model.items, hasLength(24));
    expect(model.items.first.id, '1');
    expect(model.more, isTrue);
    expect(model.busy, isFalse);
  });
}
