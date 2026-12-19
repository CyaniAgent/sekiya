import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/surface.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/gallery.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/skeleton.dart';

import '../support.dart';

void main() {
  testWidgets('登录后进入关注，展示 SDK 真实结构的图文与视频，点视频仍能进评论', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final queries = <Map<String, String>>[];
    final client = fakeApi(
      handler: (r) async {
        final path = r.url.path;
        if (path == '/api/comment/videos/9') {
          queries.add(r.url.queryParameters);
          return response({
            'comment_list': [
              if (r.url.queryParameters['parent_vcid'] == '0')
                {
                  'vcid': 23,
                  'uid': 14,
                  'content': '视频下的评论',
                  'username': '路人',
                  'child_comment_num': 1,
                }
              else
                {'vcid': 24, 'uid': 13, 'content': '视频下的回复', 'username': '路人乙'},
            ],
          });
        }
        if (path.startsWith('/api/danmaku/')) return response([]);
        if (path == '/api/video/9') return response(video(9));
        return response(switch (path) {
          '/api/auth/login' => {'uid': 7, 'token': 'example'},
          '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '测试用户'},
          '/api/following/timeline' => {
            'timeline_list': [
              {'bid': 9, 'content_type': 'blog', 'title': '关注的图文', 'uid': 8, 'username': '作者甲'},
              {...video(9), 'content_type': 'video'},
            ],
          },
          _ => {
            'video_list': [video(1)],
          },
        });
      },
    );
    await mountApp(tester, client: client, values: const {'preferences': '{"autoplay":false}'});
    await tester
        .element(find.byType(Shell))
        .read<Accounts>()
        .login(Site.main, '7', 'test', remember: false);
    await tester.pumpAndSettle();
    await tester.tap(find.text('动态'));
    await tester.pumpAndSettle();
    expect(find.text('关注的图文'), findsOneWidget);
    expect(find.text('片段 9'), findsOneWidget);
    await tester.tap(find.text('片段 9'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(Tab, '评论'));
    await tester.pumpAndSettle();
    expect(find.text('视频下的评论', findRichText: true), findsWidgets);
    expect(queries.first['parent_vcid'], '0');
    await tester.tap(find.textContaining('查看 1 条回复'));
    await tester.pumpAndSettle();
    expect(queries.last['parent_vcid'], '23');
    expect(find.text('视频下的回复', findRichText: true), findsWidgets);
  });

  testWidgets('停顿不弹重连提示，播放选项可手动切线并保留静音、倍速和进度', (tester) async {
    final platform = await mountApp(
      tester,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/video/9') {
            return response({...video(9), 'video_url_overseas': 'https://example.org/other.mp4'});
          }
          if (r.url.path.startsWith('/api/danmaku/')) return response([]);
          return response({
            'video_list': [video(9)],
          });
        },
      ),
    );
    final player = tester.element(find.byType(Shell)).read<Playback>();
    await tester.tap(find.byType(VideoTile).first);
    await tester.pumpAndSettle();
    await player.seek(const Duration(seconds: 17));
    await player.setRate(1.5);
    await player.volume(0);
    await tester.pump(const Duration(seconds: 7));
    expect(find.textContaining('缓冲较慢'), findsNothing);
    expect(find.byKey(const ValueKey('player-switch-line')), findsNothing);
    expect(platform.created, 1);
    await tester.tap(find.byType(PlayerSurface));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('播放选项'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, '海外线路'));
    await tester.pumpAndSettle();
    expect(player.line, '海外线路');
    expect(player.position.inSeconds, 17);
    expect(player.rate, 1.5);
    expect(player.controller!.value.volume, 0);
    expect(player.playing, isTrue);
    await player.toggle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  });

  testWidgets('首条线路不可用时只切换一次备用视频，保留进度和关闭自动播放的配置', (tester) async {
    final platform = await mountApp(
      tester,
      values: const {'preferences': '{"autoplay":false}'},
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/video/9') {
            return response({
              ...video(9),
              'video_url_overseas': 'https://example.org/second.mp4',
              'audio_url': 'https://example.org/sound.m4a',
              'last_watch_second': 15,
            });
          }
          if (r.url.path.startsWith('/api/danmaku/')) return response([]);
          return response({
            'video_list': [video(9)],
          });
        },
      ),
    );
    final player = tester.element(find.byType(Shell)).read<Playback>();
    platform.failedStarts = 1;
    const clip = Entry(kind: Kind.video, id: '9', title: '测试');
    await player.start(clip);
    expect(player.ready, isTrue);
    expect(player.line, '海外线路');
    expect(platform.position, const Duration(seconds: 15));
    expect(platform.playing, isFalse);
    expect(platform.created, 2);
    player.stop();
    platform.failedStarts = 5;
    await player.start(clip);
    expect(platform.created, 4);
    expect(player.error, isNotNull);
    expect(player.line, isNot('仅音频'));
    player.stop();
    await tester.pumpAndSettle();
  });
  for (final mode in [0, 2]) {
    testWidgets('底栏模式 $mode：收起、显示期间列表高度和导航状态保持不变', (tester) async {
      await mountApp(tester, values: {'preferences': '{"navigation":$mode}'});
      final bar = find.byType(NavigationBar);
      final list = find.byType(CustomScrollView).first;
      final size = tester.getSize(list);
      final original = tester.element(bar);
      final top = tester.getTopLeft(bar).dy;
      await tester.drag(list, const Offset(0, -236));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      expect(tester.getSize(list), size);
      expect(tester.getTopLeft(bar).dy, greaterThan(top));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(bar).dy, greaterThanOrEqualTo(844));
      expect(tester.element(bar), same(original));
      await tester.drag(list, const Offset(0, 130));
      await tester.pumpAndSettle();
      expect(tester.getSize(list), size);
      expect(tester.getTopLeft(bar).dy, closeTo(top, .1));
      expect(tester.element(bar), same(original));
      if (mode == 0) {
        tester.view.physicalSize = const Size(1152, 720);
        await tester.pumpAndSettle();
        expect(find.byType(NavigationRail), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('图集从选中项打开，缩放时锁住页面，复位后可滑动和用键盘翻页', (tester) async {
    await mountApp(tester);
    openPhotos(tester.element(find.byType(Shell)), const [
      'bad',
      'https://example.org/1.png',
      'https://example.org/2.png',
      'https://example.org/3.png',
    ], index: 2);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('放大'));
    await tester.pumpAndSettle();
    final viewer = find.byType(InteractiveViewer).hitTestable().first;
    expect(
      tester.widget<InteractiveViewer>(viewer).transformationController!.value.getMaxScaleOnAxis(),
      2,
    );
    await tester.drag(viewer, const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.byTooltip('适应窗口'));
    await tester.pumpAndSettle();
    await tester.drag(viewer, const Offset(-320, 0));
    await tester.pumpAndSettle();
    expect(find.text('3 / 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.byType(GalleryPage), findsNothing);
  });

  testWidgets('慢请求先展示骨架，响应成功后才展示空状态', (tester) async {
    final wait = Completer<void>();
    await mountApp(
      tester,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path.startsWith('/api/posts/')) {
            await wait.future;
            return response({'post_list': <Object>[]});
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    await tester.tap(find.text('动态'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(FeedSkeleton), findsOneWidget);
    expect(find.text('这里还没人整活捏'), findsNothing);
    wait.complete();
    await tester.pumpAndSettle();
    expect(find.byType(FeedSkeleton), findsNothing);
    expect(find.text('这里还没人整活捏'), findsOneWidget);
  });

  testWidgets('动态详情加载全文，宽屏读评论并按父评论展开、切换顺序', (tester) async {
    final queries = <Map<String, String>>[];
    await mountApp(
      tester,
      size: const Size(1140, 720),
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/blog/2/detail') {
            return response({
              'bid': 2,
              'uid': 7,
              'username': '测试用户',
              'title': '示例标题',
              'content': '这里是全文',
            });
          }
          if (r.url.path == '/api/comment/blogs/2') {
            final query = r.url.queryParameters;
            queries.add(query);
            return response({
              'comment_list': [
                if (query['parent_bcid'] == '0')
                  {
                    'bcid': 17,
                    'uid': 7,
                    'username': '测试用户',
                    'is_pinned': 1,
                    'content': '置顶正文',
                    'child_comment_num': 2,
                    'child_comments': [
                      {'bcid': 18, 'uid': 8, 'username': '小雨', 'content': '回复摘要'},
                    ],
                  }
                else
                  {'bcid': 18, 'uid': 8, 'username': '小雨', 'content': '完整回复'},
              ],
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    openPage<void>(
      tester.element(find.byType(Shell)),
      const PostPage(Entry(kind: Kind.post, id: '2', title: '摘要')),
    );
    await tester.pumpAndSettle();
    expect(find.text('这里是全文', findRichText: true), findsWidgets);
    expect(find.text('置顶'), findsOneWidget);
    expect(find.text('作者'), findsOneWidget);
    expect(queries.first['include_pinned'], '1');
    expect(queries.first['cid_asc'], '0');
    await tester.tap(find.text('最新优先'));
    await tester.pumpAndSettle();
    expect(queries.last['cid_asc'], '1');
    await tester.tap(find.textContaining('查看 2 条回复'));
    await tester.pumpAndSettle();
    expect(queries.last['parent_bcid'], '17');
    expect(queries.last.containsKey('include_pinned'), isFalse);
    expect(find.text('完整回复', findRichText: true), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
