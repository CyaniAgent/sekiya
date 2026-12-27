import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/offline.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/data/unread.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/comments.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/downloads.dart';
import 'package:sekiya/ui/feeds.dart';
import 'package:sekiya/ui/profile.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/studio.dart';
import 'package:sekiya/ui/video_cover.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

const _moon = Entry(
  kind: Kind.video,
  id: '77',
  title: '明月',
  author: 'Alice',
  duration: 45,
  uid: '11',
);
const _sea = Entry(kind: Kind.video, id: '89', title: '海边', author: '小雨', duration: 132, uid: '22');
const _forest = Entry(
  kind: Kind.video,
  id: '3',
  title: '松林',
  author: '小雨',
  duration: 60,
  uid: '22',
);

class _Files extends Downloads {
  _Files(SharedPreferences store) : super(store, 'guest');
  @override
  List<Entry> get items => [_forest, _moon, _sea];
  @override
  bool has(Entry item) => item != _forest;
  @override
  String? issue(Entry item) => item == _forest ? '网络断开' : null;
  @override
  int transferred(Entry item) => item == _moon
      ? 1024 * 1024
      : item == _sea
      ? 1024 * 1024 * 1024
      : 0;
}

void main() {
  Future<void> tap(WidgetTester t, Finder finder) async {
    await t.tap(finder);
    await t.pumpAndSettle();
  }

  Future<void> pop(WidgetTester t) async {
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
  }

  BuildContext shell(WidgetTester t) => t.element(find.byType(Shell));
  List<String> titles(WidgetTester t) =>
      t.widgetList<EntryRow>(find.byType(EntryRow)).map((e) => e.item.title).toList();

  testWidgets('本地查找按作者、视频号和进度交叉筛选，退出时保留列表且不写搜索历史', (t) async {
    await mountApp(t);
    final shelf = shell(t).read<Shelf>();
    shelf.watch(_sea, 11);
    shelf.watch(_moon, 10);
    shelf.watch(_forest, 60);
    openPage<void>(shell(t), const LocalPage(LocalList.history));
    await t.pumpAndSettle();
    await tap(t, find.text('未看完'));
    expect(titles(t), ['明月', '海边']);
    await tap(t, find.byTooltip('搜索观看历史'));
    for (final (word, expected) in [('aLiCe', '明月'), ('OV89', '海边'), ('UID 22', '海边')]) {
      await t.enterText(find.byType(TextField), word);
      await t.pumpAndSettle();
      expect(titles(t), [expected]);
    }
    await pop(t);
    expect(titles(t), ['明月', '海边']);
    expect(shelf.queries, isEmpty);
    await tap(t, find.byTooltip('排序'));
    await t.tapAt(t.getCenter(find.text('时长从长到短')));
    await t.pumpAndSettle();
    expect(titles(t), ['海边', '明月']);
    await tap(t, find.text('全部'));
    expect(titles(t), ['海边', '松林', '明月']);
    expect(shelf.history.map((e) => e.title), ['松林', '明月', '海边']);
  });

  testWidgets('个人预览和稍后再看共用补图，横滑切换进度，补图不写观看历史', (t) async {
    final calls = <Uri>[];
    await mountApp(
      t,
      client: fakeApi(
        handler: (req) async {
          final id = int.tryParse(req.url.pathSegments.last);
          if (req.url.path.startsWith('/api/video/') && id != null) {
            calls.add(req.url);
            return response({...video(id), 'cover_url': 'https://example.org/$id.jpg'});
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    final shelf = shell(t).read<Shelf>();
    shelf.toggle(_moon);
    shelf.toggle(_sea);
    shelf.watch(_sea, _sea.duration);
    await tap(t, find.text('我的'));
    final preview = find.byKey(const ValueKey('saved:video:77'));
    await t.ensureVisible(preview);
    await t.pumpAndSettle();
    expect(
      t
          .widget<VideoCover>(find.descendant(of: preview, matching: find.byType(VideoCover)))
          .item
          .cover,
      'https://example.org/77.jpg',
    );
    await tap(t, find.widgetWithText(ListTile, '稍后再看'));
    final tabs = find.byType(TabBarView);
    expect(find.byType(VideoTile), findsNWidgets(2));
    for (final expected in ['明月', '海边']) {
      await t.drag(tabs, Offset(-t.getSize(tabs).width * .65, 0));
      await t.pumpAndSettle();
      expect(DefaultTabController.of(t.element(tabs)).index, expected == '明月' ? 1 : 2);
      expect(t.widget<VideoTile>(find.byType(VideoTile)).item.title, expected);
    }
    await tap(t, find.byTooltip('搜索稍后再看'));
    await t.enterText(find.byType(TextField), '海');
    await t.pumpAndSettle();
    await pop(t);
    expect(t.widget<VideoTile>(find.byType(VideoTile)).item.title, '海边');
    expect(calls.map((u) => u.path), unorderedEquals(['/api/video/77', '/api/video/89']));
    expect(calls.every((u) => u.queryParameters['no_history'] == '1'), isTrue);
    expect(shelf.history.single, _sea);
    final afterRestart = Shelf(await SharedPreferences.getInstance(), shelf.owner);
    addTearDown(afterRestart.dispose);
    expect(afterRestart.saved.last.cover, 'https://example.org/77.jpg');
  });

  testWidgets('过期和失败的封面只补取一次，遮盖敏感内容不加载，签名不写盘', (t) async {
    final requests = <String>[];
    const expired = 'https://cdn.test/1.jpg?exp=1000000000';
    const failed = 'https://cdn.test/2.jpg';
    const refreshed = 'https://cdn.test/1.jpg?token=new';
    const original = 'https://cdn.test/full.jpg';
    await mountApp(
      t,
      client: fakeApi(
        handler: (req) async {
          final id = int.tryParse(req.url.pathSegments.last);
          if (req.url.path.startsWith('/api/video/') && id != null) {
            requests.add(req.url.path);
            return response({
              ...video(id),
              'cover_preview_url': id == 1 ? refreshed : failed,
              'cover_url': original,
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    shell(t).read<Preferences>().toggle(Option.blockSensitive, true);
    final shelf = shell(t).read<Shelf>();
    shelf.toggle(const Entry(kind: Kind.video, id: '1', title: '过期', cover: expired));
    shelf.toggle(const Entry(kind: Kind.video, id: '2', title: '失败', cover: failed));
    shelf.toggle(const Entry(kind: Kind.video, id: '3', title: '遮盖', sensitive: true));
    openPage<void>(shell(t), const LocalPage(LocalList.saved));
    await t.pumpAndSettle();
    final failedPhoto = find.byWidgetPredicate((w) => w is Photo && w.url == failed);
    if (failedPhoto.evaluate().isNotEmpty) {
      t.widget<Photo>(failedPhoto).onError!();
      await t.pump();
      await t.pumpAndSettle();
    }
    expect(requests, unorderedEquals(['/api/video/1', '/api/video/2']));
    expect(shelf.saved.map((e) => e.cover), ['', original, refreshed]);
    expect(find.byIcon(Icons.visibility_off_outlined), findsWidgets);
    final store = await SharedPreferences.getInstance();
    expect(store.getString('shelf.guest'), isNot(contains('token=')));
    expect(store.getString('shelf.guest'), isNot(contains('exp=')));
    expect(shelf.history, isEmpty);
  });

  test('补图并发时只发一次请求，移除或切号后不应用迟到的地址', () async {
    for (final remove in [true, false]) {
      SharedPreferences.setMockInitialValues({});
      final store = await SharedPreferences.getInstance();
      final shelf = Shelf(store, '7')..toggle(_moon);
      final request = Completer<http.Response>();
      var count = 0;
      final library = Library(
        fakeApi(
          handler: (r) {
            count++;
            return request.future;
          },
        ),
      );
      final pending = shelf.repairCover(_moon, library);
      await shelf.repairCover(_moon, library);
      if (remove) {
        shelf.toggle(_moon);
      } else {
        shelf.dispose();
      }
      request.complete(response({...video(77), 'cover_url': 'https://cdn.test/late.jpg'}));
      await pending;
      expect(count, 1);
      expect(store.getString('shelf.7'), isNot(contains('late.jpg')));
      expect(store.getString('shelf.8'), isNull);
      if (remove) {
        expect(shelf.saved, isEmpty);
        shelf.dispose();
      }
    }
  });

  testWidgets('移出稍后再看后撤销恢复原位，已重新添加的视频不会重复', (t) async {
    List<String> titles(WidgetTester t) =>
        t.widgetList<VideoTile>(find.byType(VideoTile)).map((e) => e.item.title).toList();
    await mountApp(t);
    final shelf = shell(t).read<Shelf>();
    for (final e in [_sea, _moon, _forest]) {
      shelf.toggle(e);
    }
    openPage<void>(shell(t), const LocalPage(LocalList.saved));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('移除').at(1));
    expect(titles(t), ['松林', '海边']);
    await tap(t, find.text('撤销'));
    expect(titles(t), ['松林', '明月', '海边']);
    await tap(t, find.byTooltip('移除').at(1));
    shelf.toggle(_moon);
    await t.pump();
    await tap(t, find.text('撤销'));
    expect(titles(t), ['明月', '松林', '海边']);
  });

  testWidgets('缓存把任务与成片分开，按占用排序且删除确认保留文件信息', (t) async {
    await mountApp(t);
    final files = _Files(await SharedPreferences.getInstance());
    addTearDown(files.dispose);
    openPage<void>(
      shell(t),
      ChangeNotifierProvider<Downloads>.value(
        value: files,
        child: const LocalPage(LocalList.offline),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(DownloadTaskRow), findsOneWidget);
    await tap(t, find.text('已缓存'));
    expect(find.byType(DownloadTaskRow), findsNothing);
    await tap(t, find.byTooltip('排序'));
    await t.tapAt(t.getCenter(find.text('文件从大到小')));
    await t.pumpAndSettle();
    expect(titles(t), ['海边', '明月']);
    await tap(t, find.byType(PopupMenuButton<bool>).first);
    expect(find.text('导出视频'), findsOneWidget);
    await tap(t, find.text('删除离线缓存'));
    expect(find.text('海边\n1.0 GB'), findsOneWidget);
    await tap(t, find.text('取消'));
    await tap(t, find.text('未完成'));
    expect(find.text('网络断开'), findsOneWidget);
    expect(titles(t), isEmpty);
  });

  testWidgets('无痕开关隐藏所有个人预览，关闭后恢复，单项设置不影响入口', (t) async {
    await mountApp(t);
    final shelf = shell(t).read<Shelf>();
    shelf.toggle(_sea);
    shelf.watch(_forest, 19);
    await tap(t, find.text('我的'));
    expect(find.text('最近看过'), findsOneWidget);
    final savedPreview = find.widgetWithText(ListTile, '稍后再看');
    expect(savedPreview, findsOneWidget);
    Future<void> togglePrivate() async {
      await tap(t, find.byTooltip('无痕浏览'));
    }

    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    await togglePrivate();
    expect(find.byIcon(Icons.shield_rounded), findsOneWidget);
    expect(find.text('最近看过'), findsNothing);
    expect(savedPreview, findsNothing);
    expect(find.text('海边'), findsNothing);
    expect(find.text('松林'), findsNothing);
    await togglePrivate();
    expect(find.byIcon(Icons.shield_outlined), findsOneWidget);
    shell(t).read<Preferences>().toggle(Option.showHistoryPreview, false);
    await t.pumpAndSettle();
    expect(find.text('最近看过'), findsNothing);
    expect(savedPreview, findsOneWidget);
    await tap(t, find.text('观看历史'));
    expect(find.text('松林'), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(1024, 760)]) {
    testWidgets('私信没有多余刷新行，空列表和有会话时都可下拉且不触发已读 · ${size.width}', (t) async {
      var count = 0;
      final messages = <String>[];
      await login(t, (r) async {
        if (r.url.path.startsWith('/api/im/conversations/')) messages.add(r.url.path);
        if (r.url.path != '/api/im/conversations') return null;
        count++;
        return response({
          'user_list': [
            if (count > 1) {'uid': 42, 'username': '联系人$count', 'new_message_num': 1},
          ],
        });
      }, size: size);
      await tap(t, find.byTooltip('消息').first);
      final inbox = find.byWidgetPredicate((w) => w is FeedView && w.feed == Feed.inbox);
      expect(find.byTooltip('刷新私信'), findsNothing);
      expect(count, 1);
      for (final index in [2, 3]) {
        await t.drag(inbox, const Offset(0, 390));
        await t.pumpAndSettle();
        expect(find.text('联系人$index'), findsOneWidget);
        expect(count, index);
        expect(find.byTooltip('刷新私信'), findsNothing);
      }
      expect(messages, isEmpty);
    });
  }

  testWidgets('会话不分已读和未读标签，摘要隐私不会发送回执，切换账号后清空', (t) async {
    final calls = <String>[];
    await login(t, (request) async {
      if (!request.url.path.startsWith('/api/im/')) return null;
      calls.add('${request.method} ${request.url.path}');
      return response({
        'user_list': [
          {'uid': 42, 'username': '未读联系人', 'new_message_num': 2, 'last_message': '私密内容'},
          {'uid': 43, 'username': '已读联系人', 'last_message': '普通内容'},
        ],
      });
    });
    final accounts = shell(t).read<Accounts>();
    final prefs = shell(t).read<Preferences>();
    await tap(t, find.byTooltip('消息').first);
    expect(find.widgetWithText(Tab, '未读'), findsNothing);
    expect(find.widgetWithText(Tab, '全部'), findsNothing);
    expect(find.text('已读联系人'), findsOneWidget);
    expect(find.text('私密内容'), findsOneWidget);
    prefs.toggle(Option.messagePreview, false);
    await t.pumpAndSettle();
    expect(find.text('私密内容'), findsNothing);
    expect(find.text('私信内容已隐藏'), findsNWidgets(2));
    prefs.toggle(Option.messagePreview, true);
    prefs.toggle(Option.privateMode, true);
    await t.pumpAndSettle();
    expect(find.text('私密内容'), findsNothing);
    expect(find.text('已读联系人'), findsOneWidget);
    expect(
      calls,
      unorderedEquals([
        'GET /api/im/conversations',
        'GET /api/im/unread-count',
        'GET /api/im/comment-replies/unread-count',
        'GET /api/im/mentions/unread-count',
      ]),
    );
    await accounts.logout(Site.main);
    await t.pumpAndSettle();
    expect(find.text('已读联系人'), findsNothing);
    expect(find.text('未读联系人'), findsNothing);
  });

  testWidgets('关注自动回复回填停用的原文，按官网长度限制保存', (t) async {
    final writes = <http.Request>[];
    await login(t, (r) async {
      if (r.url.path != '/api/following/auto_reply') return null;
      if (r.method != 'GET') writes.add(r);
      return response({'configured': true, 'enabled': 0, 'message': '谢谢关注'});
    });
    await tap(t, find.byTooltip('消息').first);
    await tap(t, find.byTooltip('更多操作'));
    await tap(t, find.text('关注自动回复'));
    final input = find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField));
    expect(t.widget<TextField>(input).controller!.text, '谢谢关注');
    expect(t.widget<SwitchListTile>(find.byType(SwitchListTile)).value, isFalse);
    await t.enterText(input, '🎬' * 112);
    await t.pump();
    expect(t.widget<FilledButton>(find.widgetWithText(FilledButton, '保存')).onPressed, isNull);
    await t.enterText(input, '欢迎来访');
    await t.pump();
    await tap(t, find.text('保存'));
    expect(writes.single.method, 'PUT');
    expect(jsonDecode(utf8.decode(writes.single.bodyBytes)), {
      'token': 'fake',
      'enabled': 0,
      'message': '欢迎来访',
    });
  });

  testWidgets('窄屏四个消息入口同排，打开聊天只清该会话，全部已读清除其余角标', (t) async {
    var next = false;
    final writes = <String>[];
    await login(t, (r) async {
      final path = r.url.path;
      if (r.method != 'GET' && path.startsWith('/api/im/')) {
        writes.add(path);
        return response({});
      }
      return switch (path) {
        '/api/im/unread-count' => response({'new_message_num': next ? 6 : 5}),
        '/api/im/comment-replies/unread-count' => response({'unread_count': 4}),
        '/api/im/conversations' => response({
          'user_list': [
            {'uid': 42, 'username': '甲', 'new_message_num': 2, 'last_message': '第一条'},
            {
              'uid': 43,
              'username': '乙',
              'new_message_num': next ? 4 : 3,
              'last_message': next ? '新消息' : '第二条',
            },
          ],
        }),
        '/api/im/conversations/42/messages' => response({'message_list': <Object?>[]}),
        _ => null,
      };
    }, size: const Size(320, 640));
    final unread = shell(t).read<Unread>();
    await tap(t, find.byTooltip('消息').first);
    final y = t.getCenter(find.text('评论我的')).dy;
    for (final name in ['@我的', '审核日志', '参演邀请']) {
      expect(t.getCenter(find.text(name).hitTestable()).dy, y);
    }
    expect(find.byType(Badge), findsNWidgets(3));
    await tap(t, find.byTooltip('更多操作'));
    expect(find.text('发起聊天'), findsOneWidget);
    expect(find.text('关注自动回复'), findsOneWidget);
    await pop(t);
    await tap(t, find.text('甲'));
    expect(unread.count(Feed.inbox), 3);
    await pop(t);
    expect(find.text('2'), findsNothing);
    expect(find.text('3'), findsOneWidget);
    expect(writes, isEmpty);
    await tap(t, find.byTooltip('全部已读'));
    expect(unread.count(null), 0);
    expect(find.byType(Badge), findsNothing);
    expect(
      writes,
      unorderedEquals(['/api/im/comment-replies/read-all', '/api/im/mentions/read-all']),
    );
    next = true;
    await t.drag(find.text('第一条'), const Offset(0, 360));
    await t.pumpAndSettle();
    await unread.refresh();
    await t.pumpAndSettle();
    expect(find.text('新消息'), findsOneWidget);
    expect(unread.count(Feed.inbox), 1);
    expect(find.widgetWithText(Badge, '1'), findsOneWidget);
  });

  testWidgets('长按底页置顶仅保存在当前账号，读详情后刷新未读并保留会话', (t) async {
    var allowRead = false, read = false;
    await login(t, (r) async {
      if (r.url.path == '/api/im/conversations/42/messages') {
        if (!allowRead) return http.Response('{"status":"error"}', 503);
        read = true;
        return response({
          'message_list': [
            {'msg_id': 1, 'sender': 42, 'content': '一条私信'},
          ],
        });
      }
      return switch (r.url.path) {
        '/api/im/conversations' => response({
          'user_list': [
            {'uid': 43, 'username': '另一个联系人'},
            {'uid': 42, 'username': '置顶联系人', 'new_message_num': read ? 0 : 1},
          ],
        }),
        '/api/im/unread-count' => response({'new_message_num': read ? 0 : 1}),
        _ => null,
      };
    });
    final shelf = shell(t).read<Shelf>();
    final badge = shell(t).read<Unread>();
    await tap(t, find.byTooltip('消息').first);
    expect(t.getCenter(find.text('另一个联系人')).dy, lessThan(t.getCenter(find.text('置顶联系人')).dy));
    await t.longPress(find.text('置顶联系人'));
    await t.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    await tap(t, find.text('置顶对话'));
    expect(t.getCenter(find.text('置顶联系人')).dy, lessThan(t.getCenter(find.text('另一个联系人')).dy));
    final store = await SharedPreferences.getInstance();
    final same = Shelf(store, shelf.owner), other = Shelf(store, '123');
    expect(same.conversationPinned('42'), isTrue);
    expect(other.conversationPinned('42'), isFalse);
    same.dispose();
    other.dispose();

    await tap(t, find.text('置顶联系人'));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(badge.count(Feed.inbox), 0);
    expect(find.text('置顶联系人'), findsOneWidget);
    expect(find.text('另一个联系人'), findsOneWidget);
    allowRead = true;
    await tap(t, find.text('置顶联系人'));
    expect(find.text('一条私信'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(badge.count(Feed.inbox), 0);
    expect(find.text('置顶联系人'), findsOneWidget);
    expect(find.text('另一个联系人'), findsOneWidget);
    await t.longPress(find.text('置顶联系人'));
    await t.pumpAndSettle();
    await tap(t, find.text('取消置顶'));
    expect(shelf.conversationPinned('42'), isFalse);
    expect(t.getCenter(find.text('另一个联系人')).dy, lessThan(t.getCenter(find.text('置顶联系人')).dy));
  });
  testWidgets('新布局和默认评论顺序重开后生效，当前评论排序可独立切换', (t) async {
    final queries = <String?>[];
    await mountApp(
      t,
      values: {'preferences': '{"homeList":true,"searchList":false,"oldestComments":true}'},
      client: fakeApi(
        handler: (r) async {
          if (r.url.path.startsWith('/api/comment/')) {
            queries.add(r.url.queryParameters['cid_asc']);
            return response({'comment_list': <Object>[]});
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    final ctx = shell(t);
    expect(t.widget<VideoTile>(find.byType(VideoTile).first).horizontal, isTrue);
    await tap(t, find.byType(SearchBar));
    await t.enterText(find.byType(TextField).last, '旅行');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(t.widget<VideoTile>(find.byType(VideoTile).first).horizontal, isFalse);
    await pop(t);
    openPage<void>(ctx, const Scaffold(body: CommentPanel(_sea)));
    await t.pumpAndSettle();
    expect(queries.last, '1');
    await tap(t, find.text('最早优先'));
    expect(queries.last, '0');
    expect(ctx.read<Preferences>().on(Option.oldestComments), isTrue);
  });

  testWidgets('预先选择动态搜索保留数字关键词，展开长文和收起不进入详情', (t) async {
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path.startsWith('/api/posts/')) {
            return response({
              'post_list': [
                {'bid': 21, 'content': '山林中的清晨。' * 60, 'title': '新游记', 'uid': 42},
              ],
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    await tap(t, find.byType(SearchBar));
    await tap(t, find.text('动态'));
    await t.enterText(find.byType(TextField).last, '2026');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(find.text('新游记'), findsOneWidget);
    await tap(t, find.text('展开全文'));
    expect(find.byType(PostPage), findsNothing);
    await t.ensureVisible(find.text('收起正文'));
    await t.pumpAndSettle();
    await tap(t, find.text('收起正文'));
    expect(find.text('展开全文'), findsOneWidget);
  });

  testWidgets('重复点击当前首页入口回到顶部，首行和工具栏完整可用', (t) async {
    await mountApp(t);
    final list = find.byType(CustomScrollView).first;
    await t.drag(list, const Offset(0, -1450));
    await t.pumpAndSettle();
    expect(find.byTooltip('回到顶部'), findsNothing);
    await t.drag(list, const Offset(0, 180));
    await t.pumpAndSettle();
    await tap(t, find.text('首页').hitTestable());
    expect(find.text('片段 1').hitTestable(), findsOneWidget);
    expect(find.byType(SearchBar).hitTestable(), findsOneWidget);
    expect(find.byTooltip('回到顶部'), findsNothing);
  });

  testWidgets('创作中心按状态查看作品，筛选不会丢失其他投稿', (t) async {
    await login(t, (r) async {
      if (!r.url.path.contains('/video/')) return null;
      return response({
        'video_list': [
          for (int i = 0; i < 3; i++) {...video(i + 1), 'audit_status': i},
        ],
      });
    });
    openPage<void>(shell(t), const StudioPage());
    await t.pumpAndSettle();
    await tap(t, find.widgetWithText(ChoiceChip, '审核中'));
    expect(titles(t), ['片段 1']);
    await tap(t, find.widgetWithText(ChoiceChip, '未通过'));
    expect(titles(t), ['片段 3']);
    await tap(t, find.widgetWithText(ChoiceChip, '全部'));
    expect(titles(t), ['片段 1', '片段 2', '片段 3']);
  });
}
