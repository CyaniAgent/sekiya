import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/offline.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/comments.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/downloads.dart';
import 'package:sekiya/ui/profile.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/studio.dart';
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

  testWidgets('移出待看后撤销恢复原位，已重新添加的视频不会重复', (t) async {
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
    expect(find.text('待看视频'), findsOneWidget);
    await tap(t, find.text('无痕浏览'));
    expect(find.text('最近看过'), findsNothing);
    expect(find.text('待看视频'), findsNothing);
    expect(find.text('海边'), findsNothing);
    expect(find.text('松林'), findsNothing);
    await tap(t, find.text('无痕浏览'));
    shell(t).read<Preferences>().toggle(Option.showHistoryPreview, false);
    await t.pumpAndSettle();
    expect(find.text('最近看过'), findsNothing);
    expect(find.text('待看视频'), findsOneWidget);
    await tap(t, find.text('观看历史'));
    expect(find.text('松林'), findsOneWidget);
  });

  testWidgets('未读过滤和摘要隐私不会发送回执，切换账号后立即清空会话', (t) async {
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
    await tap(t, find.text('未读'));
    expect(find.text('已读联系人'), findsNothing);
    expect(find.text('私密内容'), findsOneWidget);
    prefs.toggle(Option.messagePreview, false);
    await t.pumpAndSettle();
    expect(find.text('私密内容'), findsNothing);
    expect(find.text('私信内容已隐藏'), findsOneWidget);
    prefs.toggle(Option.messagePreview, true);
    prefs.toggle(Option.privateMode, true);
    await tap(t, find.text('全部'));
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

  testWidgets('反向滚动提供回到顶部入口，返回后首行和工具栏完整可用', (t) async {
    await mountApp(t);
    final list = find.byType(CustomScrollView).first;
    await t.drag(list, const Offset(0, -1450));
    await t.pumpAndSettle();
    expect(find.byTooltip('回到顶部'), findsNothing);
    await t.drag(list, const Offset(0, 180));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('回到顶部'));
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
