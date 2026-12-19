import 'package:flutter_test/flutter_test.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/mapping.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/feed_model.dart';

import '../support.dart';

void main() {
  test('关注、粉丝及活跃作者的备用列表按主站上限分页，尾页停止', () async {
    for (final feed in [Feed.followingUsers, Feed.fans, null]) {
      final calls = <String>[];
      final api = fakeApi(
        handler: (r) async {
          final query = r.url.queryParameters;
          final offset = int.parse(query['offset']!);
          final type = r.url.pathSegments[2];
          calls.add('$type/$offset/${query['num']}');
          if (type == 'active') return response({'content_list': <Object>[]});
          return response({
            'user_list': [
              for (int n = 1; n <= (offset == 0 ? 10 : 2); n++)
                {'uid': offset + n, 'username': '第${offset + n}人'},
            ],
          });
        },
      );
      addTearDown(api.close);
      final library = Library(api);
      final token = OttohubCancellationToken();
      Future<PageData> load(int offset) => feed == null
          ? library.creators('7', offset, token)
          : library.load((feed: feed, argument: '7'), offset, token);
      final first = await load(0);
      expect(first.more, isTrue);
      final last = await load(first.next);
      expect(last.entries.first.id, '11');
      expect(last.next, 12);
      expect(last.more, isFalse);
      final type = feed == Feed.fans ? 'fans' : 'list';
      expect(calls, [
        if (feed == null) 'active/0/24',
        '$type/0/10',
        if (feed == null) 'active/10/24',
        '$type/10/10',
      ]);
    }
  });

  test('关注和全站混排，同号视频和图文均可见，空列表和结构错误分开', () async {
    for (final feed in Feed.timeline) {
      final key = feed == Feed.following ? 'timeline_list' : 'post_list';
      final api = fakeApi(
        handler: (r) async => response({
          key: [
            {'content_type': 'video', 'vid': 9, 'title': '短片'},
            {'content_type': 'blog', 'bid': 9, 'title': '图文'},
          ],
        }),
      );
      addTearDown(api.close);
      final model = FeedModel(Library(api), (feed: feed, argument: ''));
      addTearDown(model.dispose);
      await model.refresh();
      expect(model.items.map((e) => e.key), ['video:9', 'post:9']);
      expect(model.error, isNull);
    }
    for (final valid in [true, false]) {
      final api = fakeApi(handler: (r) async => response({if (valid) 'timeline_list': <Object>[]}));
      addTearDown(api.close);
      final model = FeedModel(Library(api), (feed: Feed.following, argument: ''));
      addTearDown(model.dispose);
      await model.refresh();
      expect(model.items, isEmpty);
      expect(model.error, valid ? isNull : isNotNull);
    }
  });

  test('弹幕支持服务端的数字颜色与位置模式', () {
    final bullets = mapBullets([
      for (final mode in [1, 4, 5])
        Danmaku({'time': mode, 'text': '弹幕', 'mode': mode, 'color': 16711680}),
    ]);
    expect(bullets.map((b) => b.mode), ['scroll', 'bottom', 'top']);
    expect(bullets.first.color, 0xffff0000);
  });
}
