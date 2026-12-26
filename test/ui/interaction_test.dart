import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/surface.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/comments.dart';
import 'package:sekiya/ui/community.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/creator_editor.dart';
import 'package:sekiya/ui/reading_selection.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

Future<void> tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f.first);
  await t.pumpAndSettle();
  await t.tap(f.first);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('黑名单翻页失败后续读原页，刷新失败后从第一页重试，退出后隐藏名单', (t) async {
    final offsets = <String?>[];
    await login(t, (r) async {
      if (r.url.path != '/api/block/list') return null;
      offsets.add(r.url.queryParameters['offset']);
      if (offsets.length == 2 || offsets.length == 4) {
        return http.Response('{"status":"error","message":"forbidden"}', 403);
      }
      final id = offsets.length == 1
          ? 23
          : offsets.length == 3
          ? 24
          : 25;
      return response({
        'user_list': [
          {'uid': id, 'username': '已屏蔽$id'},
        ],
        'total_count': offsets.length == 1 ? 2 : 1,
      });
    });
    final root = t.element(find.byType(Shell));
    final l = root.l10n;
    openPage<void>(root, const SiteBlocksPage());
    await t.pumpAndSettle();
    await tap(t, find.text(l.loadMore));
    expect(find.text(l.forbidden), findsOneWidget);
    await tap(t, find.text(l.retry));
    expect(find.text('已屏蔽24'), findsOneWidget);
    expect(find.byTooltip(l.refresh), findsNothing);
    await t.drag(find.text('已屏蔽23'), const Offset(0, 420));
    await t.pumpAndSettle();
    expect(find.text('已屏蔽23'), findsOneWidget);
    await tap(t, find.text(l.retry));
    expect(offsets, ['0', '1', '1', '0', '0']);
    expect(find.text('已屏蔽23'), findsNothing);
    expect(find.text('已屏蔽25'), findsOneWidget);
    await root.read<Accounts>().logout(Site.main);
    await t.pumpAndSettle();
    expect(find.text('已屏蔽25'), findsNothing);
    expect(find.text(l.loginExpired), findsOneWidget);
  });

  testWidgets('楼中楼保留主评论滚动位置，切换身份后关闭旧底页', (t) async {
    var roots = 0;
    await login(t, (r) async {
      if (r.url.path != '/api/comment/blogs/9') return null;
      final top = r.url.queryParameters['parent_bcid'] == '0';
      if (top) roots++;
      return response({
        'comment_list': [
          if (top)
            for (var i = 1; i <= 18; i++)
              {'bcid': i, 'uid': 66, 'username': '作者$i', 'content': '评论$i', 'child_comment_num': i}
          else
            {'bcid': 46, 'uid': 67, 'username': '读者', 'content': '楼内内容'},
        ],
      });
    });
    final root = t.element(find.byType(Shell));
    openPage<void>(
      root,
      const Scaffold(
        body: CommentPanel(Entry(kind: Kind.post, id: '9', title: '')),
      ),
    );
    await t.pumpAndSettle();
    final list = find.descendant(
      of: find.byType(CommentPanel),
      matching: find.byType(CustomScrollView),
    );
    final target = find.textContaining('查看 9 条回复');
    await t.dragUntilVisible(target, list, const Offset(0, -320));
    await t.pumpAndSettle();
    final y = t.getTopLeft(target).dy;
    await t.tap(target);
    await t.pumpAndSettle();
    expect(find.text('楼内内容', findRichText: true), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(t.getTopLeft(target).dy, closeTo(y, .5));
    expect(roots, 1);
    await tap(t, target);
    await root.read<Accounts>().logout(Site.main);
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(CommentPanel), findsOneWidget);
  });

  testWidgets('关注全量、指定作者切换，后到响应不回写，退出后不保留私有列表', (t) async {
    final delay = Completer<http.Response>();
    await login(t, (r) async {
      switch (r.url.path) {
        case '/api/following/active/7':
          return response({
            'user_list': [
              {'uid': 42, 'username': '甲'},
              {'uid': 43, 'username': '乙'},
              {'uid': 44, 'username': '第三位'},
            ],
          });
        case '/api/following/timeline':
          return response({
            'timeline_list': [
              {'bid': 7, 'title': '原时间线', 'uid': 42},
            ],
          });
        case '/api/following/timeline/42':
          return delay.future;
        case '/api/following/timeline/43':
          return response({
            'timeline_list': [
              {'content_type': 2, 'bid': 9, 'uid': 43, 'title': '乙的动态', 'experience': 8000},
              {'content_type': 1, 'vid': 22, 'uid': 43, 'title': '乙的视频'},
            ],
          });
      }
      return null;
    });
    await tap(t, find.text('动态'));
    expect(find.text('原时间线'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('creator-42')));
    await t.pump();
    await t.tap(find.byKey(const ValueKey('creator-43')));
    await t.pump();
    delay.complete(
      response({
        'timeline_list': [
          {'uid': 42, 'bid': 90, 'title': '迟到的时间线'},
        ],
      }),
    );
    await t.pumpAndSettle();
    expect(find.text('乙的动态'), findsOneWidget);
    expect(find.text('乙的视频'), findsOneWidget);
    expect(find.text('CINQUE'), findsOneWidget);
    expect(find.text('迟到的时间线'), findsNothing);
    await t.tap(find.byIcon(Icons.expand_more_rounded).hitTestable().first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '第三');
    await t.pumpAndSettle();
    expect(find.text('第三位').hitTestable(), findsOneWidget);
    await t.tap(find.widgetWithText(ListTile, '全部').last);
    await t.pumpAndSettle();
    expect(find.text('原时间线'), findsOneWidget);
    await t.element(find.byType(Shell)).read<Accounts>().logout(Site.main);
    await t.pumpAndSettle();
    expect(find.text('原时间线'), findsNothing);
    expect(find.byKey(const ValueKey('creator-42')), findsNothing);
  });

  testWidgets('卡片点赞读取真实初始状态，防连点，视频评论直达且楼中楼不会覆盖播放器', (t) async {
    final mutation = Completer<http.Response>();
    final reads = <String?>[];
    int writes = 0;
    final engine = await login(t, (r) async {
      switch (r.url.path) {
        case '/api/following/timeline':
          return response({
            'timeline_list': [
              {...video(9), 'content_type': 'video'},
            ],
          });
        case '/api/following/active/7':
          return response({'user_list': <Object>[]});
        case '/api/video/9':
          reads.add(r.url.queryParameters['no_history']);
          return response({...video(9), 'if_like': writes == 0 ? 1 : 0});
        case '/api/video/like/9':
          writes++;
          return mutation.future;
        case '/api/comment/videos/9':
          final root = r.url.queryParameters['parent_vcid'] == '0';
          return response({
            'comment_list': [
              if (root)
                {
                  'vcid': 23,
                  'uid': 52,
                  'username': '云',
                  'content': '原评论',
                  'child_comment_num': 1,
                  'honour': '吉吉国民,画师',
                  'experience': 500,
                }
              else
                {'vcid': 24, 'uid': 53, 'username': '雨', 'content': '楼内回复'},
            ],
          });
      }
      return null;
    });
    await tap(t, find.text('动态'));
    final like = find.byIcon(Icons.thumb_up_alt_outlined);
    await t.tap(like);
    await t.pump();
    await t.tap(like);
    await t.pump();
    expect(reads, ['1']);
    expect(writes, 1);
    expect(engine.created, 0);
    mutation.complete(response({}));
    await t.pumpAndSettle();
    expect(find.text('32'), findsOneWidget);
    await tap(t, find.byIcon(Icons.mode_comment_outlined));
    final p = t.element(find.byType(PlayerSurface)).read<Playback>();
    final controller = p.controller;
    expect(p.ready, isTrue);
    expect(find.text('画师'), findsOneWidget);
    expect(find.text('吉吉国民'), findsNothing);
    expect(find.text('DUE'), findsOneWidget);
    await tap(t, find.textContaining('查看 1 条回复'));
    final pane = find.byKey(const ValueKey('video-reply-pane'));
    expect(pane, findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('全部回复 · 1'), findsOneWidget);
    expect(p.playing, isTrue);
    await tap(t, find.byTooltip('暂停'));
    expect(p.playing, isFalse);
    await tap(t, find.byTooltip('播放'));
    expect(p.playing, isTrue);
    await tap(t, find.byTooltip('全屏'));
    expect(pane, findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(pane, findsOneWidget);
    expect(find.text('楼内回复', findRichText: true), findsWidgets);
    final original = t.view.physicalSize;
    for (final size in [original, const Size(844, 390), const Size(420, 830)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      expect(find.text('楼内回复', findRichText: true), findsWidgets);
      expect(t.getRect(pane).overlaps(t.getRect(find.byType(PlayerSurface))), isFalse);
    }
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('全部评论'), findsOneWidget);
    expect(p.controller, same(controller));
    expect(engine.created, 1);
    p.stop();
  });

  testWidgets('视频楼中楼长主评和回复共用滚动，排序吸顶，关闭复原列表', (t) async {
    final queries = <Map<String, String>>[];
    await login(t, (r) async {
      if (r.url.path != '/api/comment/videos/1') return null;
      final params = r.url.queryParameters;
      queries.add(params);
      final root = params['parent_vcid'] == '0';
      return response({
        'comment_list': [
          for (int i = 1; i <= 12; i++)
            {
              'vcid': root ? i : 100 + i,
              'uid': 13,
              'username': '用户$i',
              'content': root ? '原文$i' * (i == 5 ? 32 : 1) : '子回复$i',
              'child_comment_num': root && i == 5 ? 12 : 0,
            },
        ],
      });
    }, size: const Size(375, 780));
    final shell = t.element(find.byType(Shell));
    const subject = Entry(kind: Kind.video, id: '1', title: '视频');
    openPage<void>(
      shell,
      const Scaffold(
        body: ReplyPane(subject: subject, active: true, child: CommentPanel(subject)),
      ),
    );
    await t.pumpAndSettle();
    final list = find.descendant(
      of: find.byType(CommentPanel),
      matching: find.byType(CustomScrollView),
    );
    final controller = t.widget<CustomScrollView>(list).controller!;
    final target = find.textContaining('查看 12 条回复');
    await t.scrollUntilVisible(
      target,
      220,
      scrollable: find.descendant(of: list, matching: find.byType(Scrollable)).first,
    );
    await t.pumpAndSettle();
    final offset = controller.offset;
    expect(offset, greaterThan(0));
    await t.tap(target);
    await t.pumpAndSettle();
    final pane = find.byKey(const ValueKey('video-reply-pane'));
    final childList = find.descendant(of: pane, matching: find.byType(CustomScrollView));
    expect(childList, findsOneWidget);
    expect(queries.last['parent_vcid'], '5');
    await t.drag(childList, const Offset(0, -590));
    await t.pumpAndSettle();
    final pinned = find.text('全部回复 · 12');
    expect(t.getTopLeft(pinned).dy - t.getTopLeft(childList).dy, inInclusiveRange(0, 48));
    await t.tap(find.text('最新优先').hitTestable());
    await t.pumpAndSettle();
    expect(queries.last['cid_asc'], '1');
    expect(queries.last['parent_vcid'], '5');
    await tap(t, find.byTooltip('关闭面板'));
    expect(controller.offset, closeTo(offset, 1));
    expect(find.text('最新优先'), findsOneWidget);
    expect(target.hitTestable(), findsOneWidget);
  });

  testWidgets('评论更多菜单按权限提供复制、举报，回复留在一级', (t) async {
    await login(t, (r) async {
      if (r.url.path != '/api/comment/blogs/2') return null;
      return response({
        'comment_list': [
          {'bcid': 12, 'uid': 42, 'username': '他人', 'content': '普通评论'},
          {'bcid': 13, 'uid': 7, 'username': '自己', 'content': '我的评论', 'if_my_comment': 1},
          {'bcid': 14, 'uid': 42, 'username': '敏感', 'content': '不要复制', 'is_gore': 1},
        ],
      });
    });
    final shell = t.element(find.byType(Shell));
    final l = shell.l10n;
    openPage<void>(
      shell,
      const Scaffold(
        body: CommentPanel(Entry(kind: Kind.post, id: '2', title: '')),
      ),
    );
    await t.pumpAndSettle();
    final menu = find.descendant(
      of: find.byType(CommentTile),
      matching: find.byTooltip(l.moreActions),
    );
    expect(find.text(l.reply), findsNWidgets(3));
    expect(find.byTooltip(l.copyComment), findsNothing);
    expect(find.byTooltip(l.reportContent), findsNothing);
    await tap(t, menu.at(0));
    expect(find.text(l.copyComment), findsOneWidget);
    await tap(t, find.text(l.reportContent));
    expect(find.textContaining('#12'), findsOneWidget);
    expect(find.textContaining(l.reportPostComment), findsOneWidget);
    await tap(t, find.text(l.cancel));
    await tap(t, menu.at(1));
    expect(find.text(l.reportContent), findsNothing);
    String? copied;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tap(t, find.text(l.copyComment));
    expect(copied, '我的评论');
    expect(find.text(l.commentCopied), findsOneWidget);
    await tap(t, menu.at(2));
    expect(find.text(l.copyComment), findsNothing);
    expect(find.text(l.reportContent), findsOneWidget);
  });

  testWidgets('动态楼中楼从固定底栏回复正确的父评论，返回保持动态详情', (t) async {
    final submitted = <Object?>[];
    await login(t, (r) async {
      if (r.url.path == '/api/blog/2/detail') {
        return response({'bid': 2, 'title': '详情', 'content': '正文'});
      }
      if (r.url.path == '/api/comment/blogs/2') {
        if (r.method == 'POST') {
          submitted.add(jsonDecode(r.body)['parent_bcid']);
          return response({});
        }
        return response({
          'comment_list': [
            if (r.url.queryParameters['parent_bcid'] == '0')
              {'bcid': 13, 'uid': 77, 'username': '小海', 'content': '原文', 'child_comment_num': 2}
            else
              {'bcid': 14, 'uid': 78, 'username': '小月', 'content': '新回复'},
          ],
        });
      }
      return null;
    });
    openPage<void>(
      t.element(find.byType(Shell)),
      const PostPage(Entry(kind: Kind.post, id: '2', title: ''), showComments: true),
    );
    await t.pumpAndSettle();
    await tap(t, find.textContaining('查看 2 条回复'));
    expect(find.byType(BottomSheet), findsNothing);
    final pane = find.byKey(const ValueKey('post-reply-pane'));
    expect(pane, findsOneWidget);
    await tap(t, find.descendant(of: find.byType(TabBar), matching: find.text('动态')));
    expect(find.text('正文', findRichText: true), findsOneWidget);
    await t.fling(
      find.descendant(of: find.byType(PostPage), matching: find.byType(TabBarView)),
      const Offset(-320, 0),
      1200,
    );
    await t.pumpAndSettle();
    expect(pane, findsOneWidget);
    expect(find.text('新回复', findRichText: true), findsOneWidget);
    final narrow = t.view.physicalSize;
    t.view.physicalSize = const Size(1120, 720);
    await t.pumpAndSettle();
    expect(find.text('正文', findRichText: true), findsOneWidget);
    expect(find.text('新回复', findRichText: true), findsOneWidget);
    t.view.physicalSize = narrow;
    await t.pumpAndSettle();
    expect(find.text('全部回复 · 2'), findsOneWidget);
    expect(find.text('新回复', findRichText: true), findsOneWidget);
    await tap(t, find.descendant(of: pane, matching: find.byIcon(Icons.edit_outlined)));
    await t.enterText(find.byType(TextField).last, '回复正文');
    await tap(t, find.text('发送'));
    expect(submitted, [13]);
    expect(find.text('全部回复 · 3'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.textContaining('查看 3 条回复'), findsOneWidget);
    expect(find.text('全部评论'), findsOneWidget);
    expect(find.byType(PostPage), findsOneWidget);

    await tap(t, find.textContaining('查看 3 条回复'));
    await t.fling(pane, const Offset(320, 0), 1200);
    await t.pumpAndSettle();
    expect(find.text('正文', findRichText: true), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(PostPage), findsNothing);
  });

  testWidgets('标题、Markdown 加粗及图片两侧文本一起复制，保留段落', (t) async {
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/blog/4/detail') {
            return response({
              'bid': 4,
              'title': '跨段标题',
              'content': '第一段**加粗**\n\n第二段\n\n![](https://example.org/x.jpg)\n\n第三段',
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    openPage<void>(
      t.element(find.byType(Shell)),
      const PostPage(Entry(kind: Kind.post, id: '4', title: '')),
    );
    await t.pumpAndSettle();
    String? copied;
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    final area = find
        .descendant(of: find.byType(ReadingSelection), matching: find.byType(SelectionArea))
        .first;
    final region = t.state<SelectionAreaState>(area).selectableRegion;
    region.selectAll();
    await t.pump();
    region.contextMenuButtonItems
        .firstWhere((b) => b.type == ContextMenuButtonType.copy)
        .onPressed!();
    await t.pump();
    expect(copied, '跨段标题\n第一段加粗\n第二段\n第三段');
  });

  testWidgets('编辑工具栏修改选区后预览和草稿保持一致', (t) async {
    await login(t, (r) async => null);
    final ctx = t.element(find.byType(Shell));
    openPage<void>(ctx, const CreatorEditor(owner: '7', video: false, cloud: false));
    await t.pumpAndSettle();
    final field = find.byType(TextField).at(1);
    await t.enterText(field, '一段文字');
    final ctrl = t.widget<TextField>(field).controller!;
    ctrl.selection = const TextSelection(baseOffset: 2, extentOffset: 4);
    await tap(t, find.byTooltip('粗体'));
    expect(ctrl.text, '一段**文字**');
    expect(ctx.read<Shelf>().creatorDrafts['studio:post']!.draft.body, ctrl.text);
    await tap(t, find.text('预览'));
    expect(find.text('一段文字', findRichText: true), findsWidgets);
    await tap(t, find.text('编辑'));
    expect(t.widget<TextField>(field).controller!.text, '一段**文字**');
  });
  testWidgets('旧地址在开播前续期，第二次解析不产生观看历史，保留暂停状态', (t) async {
    final reads = <String?>[];
    final platform = await mountApp(
      t,
      values: {'preferences': '{"autoplay":false}'},
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/video/6') {
            reads.add(r.url.queryParameters['no_history']);
            return response({
              ...video(6),
              'video_url': reads.length == 1
                  ? 'https://example.org/6.mp4?expires=1200000000'
                  : 'https://example.org/6.mp4?expires=2100000000',
            });
          }
          if (r.url.path.startsWith('/api/danmaku/')) return response([]);
          return response({
            'video_list': [video(6)],
          });
        },
      ),
    );
    final p = t.element(find.byType(Shell)).read<Playback>();
    unawaited(p.start(const Entry(kind: Kind.video, id: '6', title: '测试续期')));
    await t.pumpAndSettle();
    expect(reads, [null, '1']);
    expect(p.ready, isTrue);
    expect(p.playing, isFalse);
    expect(platform.created, 1);
    expect(p.details!.sources.values.single.queryParameters['expires'], '2100000000');
    p.stop();
  });

  testWidgets('直播首条线路失败后使用备线，重新获取房间保留音量和线路', (t) async {
    var rooms = 0;
    final platform = await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/live/list') {
            rooms++;
            return response({
              'list': [
                {
                  'uuid': 'room',
                  'owner_uid': 77,
                  'online': true,
                  'hls': 'https://example.org/main.m3u8',
                  'stream': 'channel',
                  'viewers': rooms * 80,
                },
              ],
            });
          }
          if (r.url.path == '/api/live/play-lines') {
            return response({
              'lines': [
                {'name': '边缘节点', 'base': 'https://edge.example/'},
              ],
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    platform.failedStarts = 1;
    final p = t.element(find.byType(Shell)).read<Playback>();
    unawaited(p.start(const Entry(kind: Kind.live, id: 'room', title: '直播测试')));
    await t.pumpAndSettle();
    expect(p.ready, isTrue);
    expect(p.line, '边缘节点');
    await p.volume(.35);
    unawaited(p.start(p.item!, refresh: true));
    await t.pumpAndSettle();
    expect(p.line, '边缘节点');
    expect(p.item!.views, 160);
    expect(p.controller!.value.volume, closeTo(.35, .001));
    p.stop();
  });
}
