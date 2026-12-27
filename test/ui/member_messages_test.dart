import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/gallery.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/timeline.dart';

import '../support.dart';

void main() {
  group('个人主页', () {
    const seed = Member(uid: '42', name: '作者');
    Future<void> open(WidgetTester tester) async {
      final context = tester.element(find.byType(Shell));
      openPage<void>(context, const MemberPage(seed));
      await tester.pumpAndSettle();
    }

    testWidgets('从粉丝数字进列表、切换关注，点成员可进入对应主页', (t) async {
      final paths = <String>[];
      await mountApp(
        t,
        client: fakeApi(
          handler: (r) async {
            final path = r.url.path;
            paths.add(path);
            if (path.startsWith('/api/user/')) {
              return response({
                'uid': r.url.pathSegments.last,
                'username': '山月',
                'fans_count': 2,
                'followings_count': 1,
                'video_num': 0,
                'blog_num': 0,
                'seiga_num': 0,
                'media_num': 0,
              });
            }
            if (path == '/api/following/fans/42') {
              return response({
                'user_list': [
                  {'uid': 91, 'username': '清风'},
                ],
              });
            }
            if (path == '/api/following/list/42') {
              return response({
                'user_list': [
                  {'uid': 92, 'username': '流水'},
                ],
              });
            }
            return response({
              'video_list': [video(1)],
            });
          },
        ),
      );
      await open(t);
      await t.tap(find.text('粉丝'));
      await t.pumpAndSettle();
      expect(find.text('清风'), findsOneWidget);
      await t.tap(find.text('关注').first);
      await t.pumpAndSettle();
      expect(find.text('流水'), findsOneWidget);
      await t.tap(find.text('流水'));
      await t.pumpAndSettle();
      expect(t.widget<MemberPage>(find.byType(MemberPage)).seed.uid, '92');
      expect(paths, contains('/api/user/92'));
    });

    testWidgets('空间图保留原址，空合集和零作品栏目不占位', (tester) async {
      final paths = <String>[];
      final client = fakeApi(
        handler: (request) async {
          paths.add(request.url.path);
          if (request.url.path.endsWith('/collections')) {
            return response({
              'collection_list': ['', '   '],
            });
          }
          if (request.url.path == '/api/user/42') {
            return response({
              'uid': 42,
              'username': '只有视频',
              'cover_url': 'https://example.org/cover_default.jpg?key=123',
              'video_num': 1,
              'seiga_num': 0,
              'media_num': 0,
              'blog_num': 0,
              'fans_count': 0,
              'intro': '   ',
              'honour': '暂无',
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      );
      await mountApp(tester, client: client);
      paths.clear();
      await open(tester);
      expect(
        paths,
        unorderedEquals([
          '/api/user/42',
          '/api/video/user/42',
          '/api/collection/videos/collections',
          '/api/collection/blogs/collections',
        ]),
      );
      expect(find.text('只有视频'), findsOneWidget);
      expect(find.text('粉丝'), findsNothing);
      expect(
        find.byWidgetPredicate((w) => w is Photo && w.url.contains('cover_default.jpg?key=123')),
        findsOneWidget,
      );
      expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(1));
      expect(find.text('视频合集'), findsNothing);
      expect(find.text('动态合集'), findsNothing);
      expect(find.byType(VideoTile), findsOneWidget);
    });

    testWidgets('合集独立隐藏，刷新后保留仍在的选中项、消失时回退，不重复拉取', (t) async {
      var round = 0;
      final requests = <String>[];
      await mountApp(
        t,
        client: fakeApi(
          handler: (r) async {
            if (r.url.path == '/api/user/42') {
              round++;
              return response({
                'uid': 42,
                'video_num': 1,
                'blog_num': 0,
                'seiga_num': 0,
                'media_num': 0,
              });
            }
            if (r.url.path.endsWith('/collections')) {
              final type = r.url.pathSegments[2];
              requests.add(type);
              if (type == 'videos' && round == 1) throw const FormatException('unavailable');
              return response({
                'collection_list': type == 'blogs'
                    ? (round < 3 ? ['动态专题', '动态专题'] : <String>[])
                    : ['视频专题'],
              });
            }
            return response({
              'video_list': [video(1)],
            });
          },
        ),
      );
      await open(t);
      expect(find.text('视频合集'), findsNothing);
      expect(find.text('动态合集'), findsOneWidget);
      await t.tap(find.text('动态合集'));
      await t.pumpAndSettle();
      expect(find.text('动态专题'), findsOneWidget);
      expect(requests, unorderedEquals(['videos', 'blogs']));
      Future<void> refresh() async {
        await t.drag(find.byType(NestedScrollView), const Offset(0, 420));
        await t.pumpAndSettle();
      }

      await refresh();
      expect(find.text('视频合集'), findsOneWidget);
      expect(find.text('动态专题').hitTestable(), findsOneWidget);
      await refresh();
      expect(find.text('动态合集'), findsNothing);
      expect(find.byType(VideoTile), findsOneWidget);
      await t.tap(find.text('视频合集'));
      await t.pumpAndSettle();
      expect(find.text('视频专题'), findsOneWidget);
      expect(requests.where((v) => v == 'videos'), hasLength(3));
      expect(requests.where((v) => v == 'blogs'), hasLength(3));
      expect(t.takeException(), isNull);
    });

    testWidgets('宽屏右栏空状态和合集内均可下拉，失败隐藏后下一次刷新重新检查', (t) async {
      var visits = 0;
      final requests = <String>[];
      await mountApp(
        t,
        size: const Size(1152, 720),
        client: fakeApi(
          handler: (r) async {
            if (r.url.path == '/api/user/42') {
              visits++;
              return response({
                'uid': 42,
                'video_num': 0,
                'blog_num': 0,
                'seiga_num': 0,
                'media_num': 0,
              });
            }
            if (r.url.path.endsWith('/collections')) {
              final type = r.url.pathSegments[2];
              requests.add(type);
              if (visits == 3) throw const FormatException('unavailable');
              return response({
                'collection_list': visits > 1 && type == 'videos' ? ['系列作品'] : <String>[],
              });
            }
            return response({'video_list': <Object>[]});
          },
        ),
      );
      await open(t);
      final empty = find.text(t.element(find.byType(MemberPage)).l10n.noPublicWorks);
      for (final round in [2, 3, 4]) {
        final target = round == 3 ? find.text('系列作品') : empty;
        expect(target.hitTestable(), findsOneWidget);
        await t.drag(target, const Offset(0, 360));
        await t.pumpAndSettle();
        expect(visits, round);
        expect(find.text('视频合集'), round == 3 ? findsNothing : findsOneWidget);
        expect(find.text('动态合集'), findsNothing);
        expect(requests.where((type) => type == 'videos'), hasLength(round));
        expect(requests.where((type) => type == 'blogs'), hasLength(round));
      }
    });

    testWidgets('横竖版空间图按方向优先，首选失效可查看备用图', (tester) async {
      const horizontal = 'https://example.org/h.jpg', vertical = 'https://example.org/v.jpg';
      const member = Member(
        uid: '42',
        name: '作者',
        horizontalCover: horizontal,
        verticalCover: vertical,
        cover: horizontal,
      );
      expect(member.spaceImages(wide: false), [vertical, horizontal]);
      expect(member.spaceImages(wide: true), [horizontal, vertical]);
      final client = fakeApi(
        handler: (request) async {
          if (request.url.path == '/api/user/42') {
            return response({
              'uid': 42,
              'cover_url': horizontal,
              'cover_v_url': vertical,
              'video_num': 0,
              'blog_num': 0,
              'seiga_num': 0,
              'media_num': 0,
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      );
      await mountApp(tester, client: client);
      await open(tester);
      final image = find.byWidgetPredicate((w) => w is Photo && w.url == horizontal);
      expect(image, findsOneWidget);
      await tester.tap(image);
      await tester.pumpAndSettle();
      expect(find.byType(GalleryPage), findsOneWidget);
    });

    testWidgets('未知数查首屏、空栏目隐藏、手机横滑和宽屏保留当前栏目', (tester) async {
      final client = fakeApi(
        handler: (request) async => response(switch (request.url.path) {
          '/api/user/42' => {
            'uid': 42,
            'username': '小满',
            'intro': '长长的简介。' * 30,
            'honour': '摄影师',
            'video_num': 1,
            'fans_count': 2500,
            'seiga_num': 2,
          },
          '/api/blog/users/42/blogs' => {
            'blog_list': [
              {'bid': 3, 'uid': 42, 'username': '小满', 'content': '第一条动态'},
            ],
          },
          '/api/seiga/user/42' => {'seiga_list': <Object>[]},
          '/api/media/search' => {
            'media_list': [
              {'uid': 99, 'media_id': 123, 'title': '其他人'},
            ],
          },
          _ => {
            'video_list': [video(1)],
          },
        }),
      );
      await mountApp(tester, client: client, size: const Size(360, 760));
      await open(tester);
      expect(find.byTooltip('展开'), findsOneWidget);
      expect(find.text('整活记录 1'), findsOneWidget);
      expect(find.text('静画 2'), findsNothing);
      expect(find.text('素材'), findsNothing);
      expect(find.text('粉丝'), findsOneWidget);
      await tester.tap(find.text('动态'));
      await tester.pumpAndSettle();
      expect(find.byType(TimelineTile), findsOneWidget);
      tester.view.physicalSize = const Size(1152, 720);
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text('摄影师')).dx,
        lessThan(tester.getCenter(find.text('第一条动态')).dx),
      );
      expect(tester.takeException(), isNull);
    });
    testWidgets('无投稿仍可刷新；错误页不伪装成空资料', (tester) async {
      var calls = 0;
      await mountApp(
        tester,
        client: fakeApi(
          handler: (r) async {
            if (r.url.path == '/api/user/42') {
              calls++;
              if (calls == 1) return response({'uid': 56, 'username': '错位用户'});
              return response({
                'uid': 42,
                'username': '已恢复',
                'video_num': 0,
                'blog_num': 0,
                'media_num': 0,
                'seiga_num': 0,
              });
            }
            return response({'video_list': <Object>[]});
          },
        ),
      );
      await open(tester);
      expect(find.textContaining('资料加载失败'), findsOneWidget);
      expect(find.text('错位用户'), findsNothing);
      expect(find.byTooltip('刷新主页'), findsNothing);
      await tester.tap(find.textContaining('资料加载失败'));
      await tester.pumpAndSettle();
      expect(find.text('已恢复'), findsOneWidget);
      expect(find.text(tester.element(find.byType(MemberPage)).l10n.noPublicWorks), findsOneWidget);
      expect(find.byType(TabBar), findsNothing);
      await tester.drag(find.byType(NestedScrollView), const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(calls, 3);
    });
  });

  group('消息', () {
    test('系统会话计入私信列表分页', () async {
      final api = fakeApi(
        handler: (r) async {
          expect(r.url.queryParameters['num'], '12');
          return response({
            'user_list': List.generate(12, (i) => {'uid': i, 'username': '会话$i'}),
          });
        },
      );
      final page = await Library(api)
          .load((feed: Feed.inbox, argument: ''), 0, OttohubCancellationToken());
      expect(page.entries.length, 12);
      expect(page.entries.first.id, '0');
      expect(page.next, 12);
      expect(page.more, isTrue);
    });
    testWidgets('桌面会话切换与缩窄窗口后分类一致，不混用消息正文', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final api = fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path.startsWith('/api/im/')) expect(r.method, 'GET');
          return response(switch (path) {
            '/api/auth/login' => {'uid': 7, 'token': 'example'},
            '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '用户'},
            '/api/im/conversations' => {
              'user_list': [
                {'uid': 0},
                for (final id in [42, 43])
                  {'uid': id, 'username': '会话$id', 'last_message': '最新消息$id'},
              ],
            },
            '/api/im/conversations/42/messages' => {
              'message_list': [
                {'msg_id': 2, 'sender': 42, 'content': '正文甲'},
              ],
            },
            '/api/im/conversations/43/messages' => {
              'message_list': [
                {'msg_id': 3, 'sender': 43, 'content': '正文乙'},
              ],
            },
            '/api/im/conversations/0/messages' => {
              'message_list': [
                {'msg_id': 4, 'sender': 0, 'content': '系统正文'},
              ],
            },
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      );
      await mountApp(tester, client: api, size: const Size(1180, 680));
      await tester
          .element(find.byType(Shell))
          .read<Accounts>()
          .login(Site.main, '7', 'test', remember: false);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('消息').first);
      await tester.pumpAndSettle();
      expect(find.text('会话42'), findsOneWidget);
      for (final (id, body) in [(42, '正文甲'), (43, '正文乙')]) {
        await tester.tap(find.text('会话$id'));
        await tester.pumpAndSettle();
        expect(find.text(body), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      expect(find.text('正文甲'), findsNothing);
      await tester.tap(find.text('系统消息'));
      await tester.pumpAndSettle();
      expect(find.text('系统正文'), findsOneWidget);
      tester.view.physicalSize = const Size(390, 840);
      await tester.pumpAndSettle();
      expect(find.text('系统正文'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(tester.takeException(), isNull);
    });
    testWidgets('私信、通知、回复和提及分别读取，查看不写回已读', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final methods = <String>[];
      final api = fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path.startsWith('/api/im/')) methods.add(r.method);
          return response(switch (path) {
            '/api/auth/login' => {'uid': 7, 'token': 'example'},
            '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '用户'},
            '/api/im/conversations' => {
              'user_list': [
                {'uid': 0, 'username': '不重复显示'},
                {'uid': 42, 'username': '会话伙伴', 'last_message': '测试预览', 'new_message_num': 2},
              ],
            },
            '/api/im/conversations/42/messages' => {
              'message_list': [
                {'msg_id': 12, 'sender': 42, 'sender_name': '会话伙伴', 'content': '测试私信'},
              ],
            },
            '/api/im/conversations/0/messages' => {
              'message_list': [
                {'msg_id': 13, 'sender': 0, 'content': '测试通知'},
              ],
            },
            '/api/im/comment-replies' => {
              'list': [
                {'rid': 14, 'content': '测试回复', 'sender_username': '用户甲'},
              ],
              'total': 1,
            },
            '/api/im/mentions' => {
              'list': [
                {'mid': 15, 'excerpt': '测试提到', 'sender_username': '用户乙'},
              ],
              'total': 1,
            },
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      );
      await mountApp(tester, client: api);
      final accounts = tester.element(find.byType(Shell)).read<Accounts>();
      await accounts.login(Site.main, '7', 'test', remember: false);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('消息').first);
      await tester.pumpAndSettle();
      expect(find.text('系统消息'), findsOneWidget);
      expect(find.text('测试预览'), findsOneWidget);
      await tester.tap(find.text('会话伙伴'));
      await tester.pumpAndSettle();
      expect(find.text('测试私信'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      for (final (tab, body) in [('系统消息', '测试通知'), ('评论我的', '测试回复'), ('@我的', '测试提到')]) {
        await tester.ensureVisible(find.text(tab).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
        expect(find.text(body), findsOneWidget);
        expect(find.text('会话伙伴'), findsNothing);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('会话伙伴'), findsOneWidget);
      }
      expect(methods, everyElement('GET'));
    });
    testWidgets('空会话列表保留四个入口，审核与邀请独立按需加载', (tester) async {
      FlutterSecureStorage.setMockInitialValues({});
      final methods = <String, String>{};
      await mountApp(
        tester,
        size: const Size(1024, 760),
        client: fakeApi(
          handler: (r) async {
            final path = r.url.path;
            if (path.startsWith('/api/')) methods[path] = r.method;
            return response(switch (path) {
              '/api/auth/login' => {'uid': 7, 'token': 'example'},
              '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '用户'},
              '/api/moderation/logs' => {
                'logs': [
                  {
                    'log_id': 42,
                    'audit_type': 'video',
                    'action': 2,
                    'is_unread': 1,
                    'reject_reason': '封面需要修改',
                    'created_at': '1760000000',
                    'target_detail': {'title': '审核测试视频'},
                  },
                ],
                'total': 1,
              },
              '/api/video/staff/invites' => {
                'invite_list': [
                  {
                    'id': 84,
                    'vid': 84,
                    'video_title': '参演测试视频',
                    'role': '剪辑',
                    'owner_username': '邀请人',
                    'invited_at': '1760000000',
                  },
                ],
              },
              '/api/moderation/logs/unread-count' ||
              '/api/im/unread-count' ||
              '/api/im/comment-replies/unread-count' ||
              '/api/im/mentions/unread-count' => {'unread_count': 0},
              '/api/im/conversations' => {'user_list': <Object?>[]},
              _ => <String, Object?>{
                'video_list': <Object?>[video(1)],
              },
            });
          },
        ),
      );
      final shell = tester.element(find.byType(Shell));
      await shell.read<Accounts>().login(Site.main, '7', 'test', remember: false);
      await tester.pumpAndSettle();
      methods.clear();
      await tester.tap(find.byTooltip('消息').first);
      await tester.pumpAndSettle();
      for (final label in ['评论我的', '@我的', '审核日志', '参演邀请']) {
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
      expect(methods, isNot(contains('/api/auth/exchange')));
      expect(methods, isNot(contains('/api/moderation/logs')));
      await tester.tap(find.text('审核日志'));
      await tester.pumpAndSettle();
      expect(find.text('审核测试视频'), findsOneWidget);
      expect(find.text('未通过'), findsOneWidget);
      expect(find.textContaining('封面需要修改'), findsOneWidget);
      expect(methods, isNot(contains('/api/video/staff/invites')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('参演邀请'));
      await tester.pumpAndSettle();
      expect(find.text('参演测试视频'), findsOneWidget);
      expect(find.textContaining('邀请人 · 剪辑'), findsOneWidget);
      expect(methods['/api/moderation/logs'], 'GET');
      expect(methods['/api/video/staff/invites'], 'GET');
      expect(methods.values, everyElement('GET'));
      expect(tester.takeException(), isNull);
    });
  });
}
