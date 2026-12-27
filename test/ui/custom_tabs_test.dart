import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/shortcut_editor.dart';
import 'package:sekiya/ui/studio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

Future<void> tap(WidgetTester t, Finder target) async {
  await t.ensureVisible(target);
  await t.pumpAndSettle();
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  test('损坏和旧版偏好不会产生空页或错位，重排后按原栏目而非位置启动', () async {
    SharedPreferences.setMockInitialValues({
      'preferences': jsonEncode({
        'tabs.timeline': ['invalid', null, 'hotPosts', 'hotPosts', 'posts', 'media'],
        'tabs.explore': <String>[],
        'tabs.author': ['gone'],
        'tabs.messages': 'corrupt',
        'timelineTab': 1,
        'searchTab': 999,
      }),
    });
    final store = await SharedPreferences.getInstance();
    final prefs = Preferences(store, tv: false);
    expect(prefs.tabs(TabArea.timeline), [Feed.hotPosts, Feed.posts]);
    expect(prefs.firstTab(TabArea.timeline), 1);
    for (final area in [TabArea.explore, TabArea.author, TabArea.messages]) {
      expect(prefs.tabs(area), area.defaults);
    }
    for (final area in TabArea.values) {
      final list = area.defaults.reversed.take(2).toList();
      prefs.setTabs(area, list);
      prefs.setTabs(area, []);
      prefs.setTabs(area, [Feed.recommended]);
      expect(prefs.tabs(area), list);
      expect(prefs.firstTab(area), inInclusiveRange(0, 1));
      expect(prefs.firstTab(area, override: area.defaults.indexOf(list.last)), 1);
    }
    prefs.select(Choice.timelineTab, -1);
    expect(prefs.firstTab(TabArea.timeline, signedIn: true), 0);
    expect(prefs.firstTab(TabArea.timeline), 1);
    final reload = Preferences(store, tv: false);
    for (final area in TabArea.values) {
      expect(reload.tabs(area), prefs.tabs(area));
    }
  });

  testWidgets('动态重排后可横滑、点按，隐藏到只剩全站仍能写动态和搜索', (t) async {
    await mountApp(
      t,
      values: {
        'preferences':
            '{"startDestination":1,"timelineTab":1,"tabs.timeline":["hotPosts","posts"]}',
      },
    );
    final shell = t.element(find.byType(Shell));
    final l = shell.l10n;
    final tabs = find.byType(TabBar);
    int index() => DefaultTabController.of(t.element(tabs)).index;
    expect(index(), 1);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(Tab), findsNWidgets(2));
    await t.fling(find.byType(TabBarView), const Offset(315, 0), 850);
    await t.pumpAndSettle();
    expect(index(), 0);
    await tap(t, find.widgetWithText(Tab, l.feed(Feed.posts)));
    expect(index(), 1);
    openPage<void>(shell, const TabEditor(TabArea.timeline));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip(l.hideName(l.feed(Feed.hotPosts))));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(Tab), findsOneWidget);
    expect(find.byTooltip(l.createPost), findsOneWidget);
    expect(find.byTooltip(l.search), findsOneWidget);
    expect(find.text('动态标题'), findsOneWidget);
    await tap(t, find.byTooltip(l.search));
    expect(find.byType(SearchPage), findsOneWidget);
  });

  testWidgets('搜索只保留动态时，纯数字作为关键词，带 OV 前缀仍能直达视频', (t) async {
    await mountApp(t, values: {'preferences': '{"tabs.search":["postsFound"]}'});
    openPage<void>(t.element(find.byType(Shell)), const SearchPage());
    await t.pumpAndSettle();
    final field = find.byType(TextField).first;
    await t.enterText(field, '2026');
    await t.pump();
    expect(find.textContaining('直达视频'), findsNothing);
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(find.text('动态标题'), findsOneWidget);
    expect(find.byType(WatchPage), findsNothing);
    await t.enterText(field, 'OV33');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pumpAndSettle();
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '33');
  });

  testWidgets('旧版消息排序不影响宽窄屏私信入口，只读取可见的作者作品和创作栏目', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final paths = <String>[];
    await mountApp(
      t,
      size: const Size(1180, 720),
      values: {
        'preferences': jsonEncode({
          'tabs.messages': ['notices', 'inbox'],
          'tabs.author': ['authorPosts'],
          'tabs.studio': ['myPosts'],
          'tabs.collections': ['favoritePosts'],
        }),
      },
      client: fakeApi(
        handler: (r) async {
          final p = r.url.path;
          paths.add(p);
          return response(switch (p) {
            '/api/auth/login' => {'uid': 7, 'token': 'main'},
            '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '望月'},
            '/api/user/42' => {'uid': 42, 'username': '月光', 'video_num': 1, 'blog_num': 0},
            '/api/im/conversations' => {
              'user_list': [
                {'uid': 42, 'username': '同学', 'last_message': '明天见'},
              ],
            },
            '/api/im/conversations/0/messages' => {
              'message_list': [
                {'msg_id': 3, 'sender': 0, 'content': '本机通知'},
              ],
            },
            '/api/im/comment-replies' => {
              'list': [
                {'rid': 4, 'content': '评论回复', 'sender_username': '同学'},
              ],
              'total': 1,
            },
            '/api/blog/manage-list' || '/api/blog/favorite-list' => {
              'blog_list': [
                {'bid': 32, 'title': '公开动态', 'content': '文字'},
              ],
            },
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      ),
    );
    final shell = t.element(find.byType(Shell));
    await shell.read<Accounts>().login(Site.main, '7', 'test', remember: false);
    await t.pumpAndSettle();
    Future<void> open(Widget widget) async {
      openPage<void>(shell, widget);
      await t.pumpAndSettle();
    }

    Future<void> back() async {
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
    }

    await open(const BrowsePage.messages());
    expect(find.text('评论回复'), findsNothing);
    expect(paths, isNot(contains('/api/im/comment-replies')));
    expect(find.text('评论我的'), findsOneWidget);
    expect(find.text('@我的'), findsOneWidget);
    expect(find.text('审核日志'), findsOneWidget);
    expect(find.text('参演邀请'), findsOneWidget);
    expect(find.text('同学'), findsWidgets);
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    expect(find.text('同学'), findsWidgets);
    await back();
    paths.clear();
    await open(const MemberPage(Member(uid: '42', name: '作者')));
    expect(paths, isNot(contains('/api/video/user/42')));
    expect(find.text('编辑栏目'), findsOneWidget);
    await back();
    await open(const StudioPage());
    expect(paths, contains('/api/blog/manage-list'));
    expect(paths, isNot(contains('/api/video/manage-list')));
    await back();
    await open(const BrowsePage.favorites(initial: 0));
    expect(find.text('公开动态'), findsOneWidget);
    expect(find.byType(TabBar), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('TV 只保留两个动态标签，频道键按当前顺序切换', (t) async {
    await mountApp(
      t,
      tv: true,
      values: {
        'preferences':
            '{"startDestination":1,"tabs.timeline":["hotPosts","following"],"timelineTab":2}',
      },
    );
    final l = t.element(find.byType(Shell)).l10n;
    expect(find.byType(Tab), findsNWidgets(2));
    expect(find.widgetWithText(Tab, l.feed(Feed.posts)), findsNothing);
    await t.sendKeyEvent(LogicalKeyboardKey.channelUp, platform: 'android');
    await t.pumpAndSettle();
    expect(find.text(l.loginToView(l.feed(Feed.following))), findsOneWidget);
    await t.sendKeyEvent(LogicalKeyboardKey.channelDown, platform: 'android');
    await t.pumpAndSettle();
    expect(find.text('动态标题'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
