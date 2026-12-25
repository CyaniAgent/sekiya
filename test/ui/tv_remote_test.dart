import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/local_page.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/feeds.dart';
import 'package:sekiya/player/watch.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

const _left = LogicalKeyboardKey.arrowLeft;
const _right = LogicalKeyboardKey.arrowRight;
const _up = LogicalKeyboardKey.arrowUp;
const _down = LogicalKeyboardKey.arrowDown;
const _ok = LogicalKeyboardKey.select;

Future<void> _press(WidgetTester tester, LogicalKeyboardKey key, [int count = 1]) async {
  for (var i = 0; i < count; i++) {
    await tester.sendKeyEvent(key);
    await tester.pumpAndSettle();
  }
}

String? get _focus => FocusManager.instance.primaryFocus?.debugLabel;

void main() {
  testWidgets('长按确认弹出更多操作，松手只保留菜单，短按才播放', (tester) async {
    final video = await mountApp(tester, tv: true);
    await tester.sendKeyDownEvent(_ok);
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();
    expect(find.text('添加到稍后再看'), findsOneWidget);
    await tester.sendKeyRepeatEvent(_ok);
    await tester.sendKeyUpEvent(_ok);
    await tester.pumpAndSettle();
    expect(find.text('添加到稍后再看'), findsOneWidget);
    expect(video.created, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '视频 0');
    await _press(tester, _ok);
    expect(video.created, 1);
  });

  testWidgets('电视私信可用遥控器从空列表刷新，无需打开会话', (t) async {
    var visits = 0;
    final details = <String>[];
    await login(t, (request) async {
      final path = request.url.path;
      if (path.startsWith('/api/im/conversations/')) details.add(path);
      if (path != '/api/im/conversations') return null;
      visits++;
      return response({
        'user_list': [
          if (visits > 1) {'uid': 42, 'username': '会话$visits', 'new_message_num': 1},
        ],
      });
    }, tv: true);
    openPage<void>(t.element(find.byType(Shell)), const BrowsePage.messages());
    await t.pumpAndSettle();
    expect(visits, 1);
    expect(find.text('刷新'), findsOneWidget);
    await _press(t, _ok);
    expect(find.text('会话2'), findsOneWidget);
    expect(find.byTooltip('刷新私信'), findsOneWidget);
    await _press(t, _up);
    await _press(t, _ok);
    expect(find.text('会话3'), findsOneWidget);
    expect(details, isEmpty);
  });

  testWidgets('首页网络失败时遥控器可以立即重试并继续浏览', (tester) async {
    var calls = 0;
    await mountApp(
      tester,
      tv: true,
      client: fakeApi(
        handler: (request) async {
          if (++calls == 1) throw StateError('offline');
          return response({
            'video_list': [video(1), video(2)],
            'total_count': 2,
          });
        },
      ),
    );
    expect(find.text('重试'), findsOneWidget);
    await _press(tester, _ok);
    expect(_focus, '视频 0');
    await _press(tester, _right);
    expect(_focus, '视频 1');
  });

  testWidgets('频道键和频道栏切换仅聚焦当前页面，回到原频道记住卡片', (tester) async {
    await mountApp(tester, tv: true);
    Feed current() => tester.widget<FeedView>(find.byType(FeedView).first).feed;
    await _press(tester, _right, 2);
    await _press(tester, _up);
    expect(
      FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<TabBar>(),
      isNotNull,
    );
    await _press(tester, _down);
    expect(_focus, '视频 2');
    await _press(tester, _up);
    await _press(tester, _right);
    await _press(tester, _ok);
    expect(current(), Feed.popular);
    expect(_focus, '视频 0');
    await _press(tester, _down);
    await _press(tester, LogicalKeyboardKey.channelDown);
    expect(current(), Feed.recommended);
    expect(_focus, '视频 2');
    await _press(tester, LogicalKeyboardKey.channelUp);
    expect(current(), Feed.popular);
    expect(_focus, '视频 4');
  });

  testWidgets('电视菜单加入待看，通过侧栏打开待看，退出回到原卡片', (tester) async {
    await mountApp(tester, tv: true, size: const Size(960, 540));
    await _press(tester, _right);
    await _press(tester, LogicalKeyboardKey.contextMenu);
    expect(find.text('添加到稍后再看'), findsOneWidget);
    await _press(tester, _down);
    await _press(tester, _ok);
    expect(_focus, '视频 1');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '侧栏 · 首页');
    await _press(tester, _down, 4);
    await _press(tester, _ok);
    expect(tester.widget<LocalPage>(find.byType(LocalPage)).type, LocalList.saved);
    expect(find.text('片段 2'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _press(tester, _right);
    expect(_focus, '视频 1');
  });

  testWidgets('方向键从侧栏进设置和选项，左键返回原分类，开关立即响应', (tester) async {
    await mountApp(tester, tv: true);
    final prefs = tester.element(find.byType(Shell)).read<Preferences>();
    await _press(tester, _left);
    await _press(tester, _down, 5);
    expect(_focus, '侧栏 · 设置');
    await _press(tester, _ok);
    expect(find.byType(SettingsPage), findsOneWidget);
    await _press(tester, _down);
    await _press(tester, _right);
    expect(find.text('电视每行卡片数'), findsOneWidget);
    await _press(tester, _ok);
    expect(find.text('5 列'), findsOneWidget);
    await _press(tester, _down);
    await _press(tester, _ok);
    expect(prefs.value(Choice.tvColumns), 5);
    await _press(tester, _down, 2);
    await _press(tester, _ok);
    expect(prefs.on(Option.tvRailLabels), isTrue);
    await _press(tester, _left);
    await _press(tester, _right);
    await _press(tester, _ok);
    expect(prefs.on(Option.tvRailLabels), isFalse);
  });

  testWidgets('电视搜索支持遥控器数字和屏幕按键，返回保持焦点', (tester) async {
    await mountApp(tester, tv: true);
    await _press(tester, _right);
    await _press(tester, LogicalKeyboardKey.browserSearch);
    expect(find.byType(SearchPage), findsOneWidget);
    await _press(tester, LogicalKeyboardKey.digit1);
    await _press(tester, LogicalKeyboardKey.digit2);
    expect(find.text('OV12'), findsOneWidget);
    await _press(tester, _ok);
    expect(tester.widget<WatchPage>(find.byType(WatchPage)).source?.id, '12');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _press(tester, _right);
    await _press(tester, _ok);
    expect(find.text('OV …'), findsOneWidget);
    await _press(tester, _ok);
    await _press(tester, _right);
    await _press(tester, _ok);
    await _press(tester, _right);
    await _press(tester, _down, 3);
    await _press(tester, _ok);
    expect(tester.widget<WatchPage>(find.byType(WatchPage)).source?.id, '12');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '视频 1');
  });

  testWidgets('电视安全边距只移动控件，开关提示和字体缩放兼容全屏与详情', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.65;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await mountApp(
      tester,
      tv: true,
      size: const Size(960, 540),
      values: {'preferences': '{"tvInset":5,"tvRailLabels":true,"tvColumns":8,"seek":15}'},
    );
    final prefs = tester.element(find.byType(Shell)).read<Preferences>();
    expect(find.text('首页'), findsOneWidget);
    expect(tester.getTopLeft(find.byTooltip('搜索')).dx, greaterThanOrEqualTo(48));
    await _press(tester, _ok);
    expect(find.text('快退 / 快进 15 秒'), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('player-picture'))), const Size(960, 540));
    prefs.toggle(Option.tvHints, false);
    await tester.pumpAndSettle();
    expect(find.text('快退 / 快进 15 秒'), findsNothing);
    await _press(tester, LogicalKeyboardKey.keyF);
    expect(find.text('简介'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _press(tester, LogicalKeyboardKey.keyF);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '视频 0');
  });

  testWidgets('电视末行缺列时落在最后一张，向上记住原列，向右不越界', (tester) async {
    await mountApp(
      tester,
      tv: true,
      client: fakeApi(
        handler: (_) async =>
            response({'video_list': List.generate(6, (i) => video(i + 1)), 'total_count': 6}),
      ),
    );
    await _press(tester, _right, 3);
    await _press(tester, _down);
    expect(_focus, '视频 5');
    await _press(tester, _right);
    expect(_focus, '视频 5');
    await _press(tester, _up);
    expect(_focus, '视频 3');
    await _press(tester, _down);
    await _press(tester, _left);
    await _press(tester, _up);
    expect(_focus, '视频 0');
  });

  testWidgets('电视连续上下跨页和翻页键让整张卡片始终可见', (tester) async {
    await mountApp(tester, tv: true, size: const Size(960, 540));
    await _press(tester, _right);
    void checkVisible(int index) {
      expect(_focus, '视频 $index');
      final tile = find.byWidgetPredicate((w) => w is VideoTile && w.node?.hasPrimaryFocus == true);
      final viewport = tester.getRect(find.byType(FeedList).first);
      final card = tester.getRect(tile);
      expect(card.top, greaterThanOrEqualTo(viewport.top + 3));
      expect(card.bottom, lessThanOrEqualTo(viewport.bottom));
    }

    for (var i = 1; i <= 8; i++) {
      await _press(tester, _down);
      checkVisible(i * 4 + 1);
    }
    for (var i = 7; i >= 0; i--) {
      await _press(tester, _up);
      checkVisible(i * 4 + 1);
    }
    await _press(tester, LogicalKeyboardKey.pageDown);
    checkVisible(9);
    await _press(tester, LogicalKeyboardKey.pageUp);
    checkVisible(1);
  });

  testWidgets('电视控件隐藏后可唤回，快进与选择控件互不干扰', (tester) async {
    final video = await mountApp(
      tester,
      tv: true,
      values: {'preferences': '{"hideDelay":2,"seek":15,"animateFocus":false}'},
    );
    await _press(tester, _ok);
    final footer = find.byKey(const ValueKey('player-control-panel-bottom'));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(tester.widget<IgnorePointer>(footer).ignoring, isTrue);
    await _press(tester, _down);
    expect(_focus, '播放 / 暂停');
    await _press(tester, _right);
    expect(_focus, isNot(anyOf('播放 / 暂停', '播放器')));
    await _press(tester, _right, 6);
    expect(
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<IconButton>()
          ?.tooltip,
      '退出全屏',
    );
    await _press(tester, _left, 6);
    expect(_focus, '播放 / 暂停');
    expect(video.position.inSeconds, 0);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.widget<IgnorePointer>(footer).ignoring, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await _press(tester, _right);
    expect(video.position.inSeconds, 15);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '视频 0');
  });

  testWidgets('电视独立媒体键幂等，选项关闭回到播放器，返回恢复原卡片', (tester) async {
    final video = await mountApp(tester, tv: true);
    await _press(tester, _right);
    await _press(tester, _ok);
    expect(video.playing, isTrue);
    await _press(tester, LogicalKeyboardKey.mediaPause, 2);
    expect(video.playing, isFalse);
    await _press(tester, LogicalKeyboardKey.mediaFastForward, 2);
    expect(video.position.inSeconds, 20);
    await _press(tester, LogicalKeyboardKey.mediaRewind);
    expect(video.position.inSeconds, 10);
    await _press(tester, LogicalKeyboardKey.mediaPlay, 2);
    expect(video.playing, isTrue);
    await _press(tester, _up);
    expect(find.byKey(const ValueKey('player-side-sheet')), findsOneWidget);
    expect(
      FocusManager.instance.primaryFocus?.context?.findAncestorWidgetOfExactType<ListTile>(),
      isNotNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '播放器');
    await _press(tester, _down);
    expect(_focus, '播放 / 暂停');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(_focus, '播放器');
    expect(video.playing, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(_focus, '视频 1');
    expect(video.disposed, 1);
  });
}
