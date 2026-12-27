import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/player/controls.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/surface.dart';
import 'package:sekiya/ui/downloads.dart';
import 'package:sekiya/ui/local_page.dart';
import 'package:sekiya/ui/comments.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/settings_preview.dart';

import '../support.dart';

void main() {
  Future<void> tap(WidgetTester t, Finder target) async {
    await t.tap(target);
    await t.pumpAndSettle();
  }

  testWidgets('简洁播放按钮透明，播放选项底页不透明', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final button = t.widget<IconButton>(
      find.ancestor(of: find.byTooltip('暂停'), matching: find.byType(IconButton)),
    );
    final style = button.style!;
    expect(style.backgroundColor!.resolve({}), Colors.transparent);
    expect(style.backgroundColor!.resolve({WidgetState.pressed}), Colors.transparent);
    expect(style.foregroundColor!.resolve({}), Colors.white);
    expect(style.shapeVariant, ButtonShapeVariant.round);
    final play = find.byType(PlayerPlayButton);
    final material = find.descendant(of: play, matching: find.byType(Material)).first;
    expect(t.widget<Material>(material).shape, isA<StadiumBorder>());
    final press = await t.startGesture(t.getCenter(play));
    await t.pump(const Duration(milliseconds: 180));
    await t.pump();
    expect(t.widget<Material>(material).shape, isA<RoundedRectangleBorder>());
    await press.cancel();
    await t.pumpAndSettle();
    expect(t.widget<Material>(material).shape, isA<StadiumBorder>());
    await tap(t, find.byTooltip('播放选项'));
    final sheet = t.widget<Material>(find.byKey(const ValueKey('player-bottom-sheet')));
    expect(sheet.color!.a, 1);
  });

  testWidgets('播放暂停、进度落点和返回各只反馈一次，取消和关闭不振动', (t) async {
    await mountApp(t);
    final prefs = t.element(find.byType(Shell)).read<Preferences>();
    final events = <Object?>[];
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') events.add(call.arguments);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));

    await tap(t, find.text('片段 1'));
    expect(events, ['HapticFeedbackType.lightImpact']);
    events.clear();
    await tap(t, find.byTooltip('暂停'));
    await tap(t, find.byTooltip(t.element(find.byType(PlayerSurface)).l10n.play));
    expect(events, List.filled(2, 'HapticFeedbackType.mediumImpact'));
    events.clear();
    final track = find.byKey(const ValueKey('player-timeline'));
    final drag = await t.startGesture(t.getCenter(track));
    await drag.moveBy(const Offset(65, 0));
    await t.pump();
    expect(events, isEmpty);
    await drag.cancel();
    await t.pumpAndSettle();
    expect(events, isEmpty);
    await t.drag(track, const Offset(80, 0));
    await t.pumpAndSettle();
    expect(events, ['HapticFeedbackType.selectionClick']);
    events.clear();
    prefs.toggle(Option.haptics, false);
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('暂停'));
    await tap(t, track);
    expect(events, isEmpty);
    prefs.toggle(Option.haptics, true);
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('返回'));
    expect(events, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets('隐藏听视频时预览和播放器同步，更多菜单保留入口', (t) async {
    await mountApp(t, size: const Size(320, 720));
    await tap(t, find.text('片段 1'));
    final surface = t.element(find.byType(PlayerSurface));
    final prefs = surface.read<Preferences>();
    final headphones = find.descendant(
      of: find.byType(PlayerToolbar),
      matching: find.byIcon(Icons.headphones_rounded),
    );
    expect(headphones, findsOneWidget);
    unawaited(openPlaybackSettings(surface));
    await t.pumpAndSettle();
    final toggle = find.widgetWithText(SwitchListTile, surface.l10n.listenToVideo);
    await t.scrollUntilVisible(toggle, 240, scrollable: find.byType(Scrollable).first);
    await t.ensureVisible(find.byType(PlayerControlsPreview));
    await t.pumpAndSettle();
    expect(headphones, findsOneWidget);
    expect(headphones.hitTestable(), findsNothing);
    await t.ensureVisible(toggle);
    await t.pumpAndSettle();
    await tap(t, toggle);
    expect(prefs.on(Option.playerListenButton), isFalse);
    expect(headphones, findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(headphones, findsNothing);
    await tap(t, find.byKey(const ValueKey('player-options')));
    expect(find.widgetWithText(ListTile, surface.l10n.listenToVideo), findsOneWidget);
  });

  testWidgets('设置与播放共用分段轨道和拖柄，示例跳转不改变播放器进度', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = t.element(find.byType(PlayerSurface));
    final p = surface.read<Playback>();
    await p.seek(const Duration(seconds: 19));
    await t.pumpAndSettle();
    final track = find.byKey(const ValueKey('player-timeline'));
    SliderThemeData theme() => SliderTheme.of(t.element(track));
    expect(theme().trackShape, isA<GappedSliderTrackShape>());
    expect(theme().thumbShape, isA<HandleThumbShape>());
    final handle = theme().thumbSize!.resolve({})!;
    expect(handle.height, greaterThan(handle.width));
    expect(theme().activeTrackColor, playerAccent(Theme.of(surface).colorScheme));
    unawaited(openPlaybackSettings(surface));
    await t.pumpAndSettle();
    final preview = find.byType(PlayerControlsPreview);
    await t.ensureVisible(preview);
    await t.pumpAndSettle();
    expect(find.descendant(of: preview, matching: find.byType(PlayerToolbar)), findsOneWidget);
    expect(theme().trackShape, isA<GappedSliderTrackShape>());
    final before = theme().trackHeight!;
    final drag = await t.startGesture(t.getCenter(track));
    await drag.moveBy(const Offset(40, 0));
    await t.pump();
    await t.pump(const Duration(milliseconds: 170));
    expect(theme().trackHeight, greaterThan(before));
    expect(theme().thumbSize!.resolve({})!.height, greaterThan(handle.height));
    await drag.up();
    await t.pumpAndSettle();
    expect(
      t.widget<PlayerTimecode>(find.byType(PlayerTimecode)).position.inSeconds,
      greaterThan(90),
    );
    await tap(t, find.byType(PlayerPlayButton));
    expect(p.playing, isFalse);
    expect(p.position.inSeconds, 19);
  });

  testWidgets('简介默认收起，标题和播放量共用展开区域，箭头反映状态', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final heading = find.byKey(const ValueKey('video-description-heading'));
    final title = find.descendant(of: heading, matching: find.text('片段 1'));
    final metadata = find.descendant(of: heading, matching: find.textContaining('OV1'));
    final intro = find.text('测试简介', findRichText: true);
    final arrow = find.byIcon(Icons.expand_more_rounded);
    final rotation = find.ancestor(of: arrow, matching: find.byType(RotationTransition));
    double turns() => t.widget<RotationTransition>(rotation).turns.value;
    expect(intro, findsNothing);
    expect(turns(), 0);
    expect(t.getCenter(arrow).dx, greaterThan(t.getCenter(title).dx));
    await t.tap(title);
    await t.pump();
    await t.pump(const Duration(milliseconds: 110));
    expect(turns(), inExclusiveRange(0, .5));
    final reveal = find.ancestor(of: intro, matching: find.byType(SizeTransition));
    expect(t.widget<SizeTransition>(reveal).sizeFactor.value, inExclusiveRange(0, 1));
    await t.pumpAndSettle();
    expect(turns(), .5);
    expect(intro, findsOneWidget);
    expect(t.getTopLeft(intro).dy, greaterThan(t.getTopLeft(metadata).dy));
    expect(t.getTopLeft(intro).dy, lessThan(t.getTopLeft(find.byType(IconAction).first).dy));
    await t.tap(metadata);
    await t.pump();
    await t.pump(const Duration(milliseconds: 110));
    expect(turns(), inExclusiveRange(0, .5));
    await t.pumpAndSettle();
    expect(intro, findsNothing);
    expect(turns(), 0);
  });

  for (final hasIntro in [true, false]) {
    testWidgets('视频标签随${hasIntro ? "简介" : "无正文的标题"}展开，紧凑换行且可搜索', (t) async {
      final long = '很长的视频标签' * 12;
      await mountApp(
        t,
        size: const Size(320, 810),
        client: fakeApi(
          handler: (r) async => response(switch (r.url.path) {
            '/api/video/1' => {
              ...video(1),
              'intro': hasIntro ? '测试简介' : '',
              'tags': [' 测试标签 ', '测试标签', ' ', long],
            },
            '/api/danmaku/1' => [],
            _ => {
              'video_list': [video(1)],
            },
          }),
        ),
      );
      await tap(t, find.text('片段 1'));
      final heading = find.byKey(const ValueKey('video-description-heading'));
      final tag = find.widgetWithText(ActionChip, '测试标签');
      expect(tag, findsNothing);
      await tap(t, heading);
      expect(tag, findsOneWidget);
      expect(find.ancestor(of: tag, matching: find.byType(SizeTransition)), findsOneWidget);
      expect(t.getSize(tag).height, lessThanOrEqualTo(36));
      expect(t.getTopLeft(find.text(long)).dy, greaterThan(t.getTopLeft(tag).dy));
      if (hasIntro) {
        expect(
          t.getBottomLeft(find.text('测试简介', findRichText: true)).dy,
          lessThanOrEqualTo(t.getTopLeft(tag).dy),
        );
      }
      expect(
        t.getBottomLeft(find.text(long)).dy,
        lessThan(t.getTopLeft(find.byType(IconAction).first).dy),
      );
      await tap(t, tag);
      final search = t.widget<SearchPage>(find.byType(SearchPage));
      expect(search.initial, '测试标签');
      expect(search.preferredCategory, Feed.videosFound);
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(tag, findsOneWidget);
      await tap(t, heading);
      expect(tag, findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('长按缓存只打开管理页面，不启动下载', (t) async {
    final backend = await mountApp(t);
    await tap(t, find.text('片段 1'));
    await t.longPress(find.byType(DownloadButton));
    await t.pumpAndSettle();
    expect(find.byType(LocalPage), findsOneWidget);
    expect(t.widget<LocalPage>(find.byType(LocalPage)).type, LocalList.offline);
    expect(backend.playing, isFalse);
    expect(find.textContaining('已加入下载'), findsNothing);
  });

  testWidgets('详情操作使用轻触反馈，点赞和收藏各自防重复且不改变对方的按钮', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final likeResult = Completer<void>();
    final favoriteResult = Completer<void>();
    final writes = <String>[];
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path == '/api/video/like/1') {
            writes.add('like');
            await likeResult.future;
            return response({'if_like': 1, 'like_count': 34});
          }
          if (path == '/api/video/favorite/1') {
            writes.add('favorite');
            await favoriteResult.future;
            return response({'if_favorite': 1});
          }
          return response(switch (path) {
            '/api/auth/login' => {'uid': 7, 'token': 'main'},
            '/api/user/7' || '/api/profile' => {'uid': 7, 'username': '用户'},
            '/api/video/1' => video(1),
            '/api/danmaku/1' => [],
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
    await tap(t, find.text('片段 1'));

    final messenger = t.binding.defaultBinaryMessenger;
    var touches = 0;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate' &&
          call.arguments == 'HapticFeedbackType.selectionClick') {
        touches++;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    Finder button(IconData icon) =>
        find.ancestor(of: find.byIcon(icon), matching: find.byType(TextButton));

    final like = button(Icons.thumb_up_outlined);
    final favorite = button(Icons.bookmark_border);
    final likeElement = t.element(like);
    final favoriteElement = t.element(favorite);
    await t.tap(like);
    await t.pump();
    expect(writes, ['like']);
    expect(touches, 1);
    expect(t.widget<TextButton>(like).onPressed, isNull);
    expect(t.element(like), same(likeElement));
    expect(t.widget<TextButton>(favorite).onPressed, isNotNull);
    expect(t.element(favorite), same(favoriteElement));
    await t.tap(like);
    await t.pump();
    expect(writes, ['like']);
    expect(touches, 1);

    await t.tap(favorite);
    await t.pump();
    expect(writes, ['like', 'favorite']);
    expect(touches, 2);
    expect(t.widget<TextButton>(favorite).onPressed, isNull);
    expect(t.element(favorite), same(favoriteElement));
    favoriteResult.complete();
    await t.pumpAndSettle();
    expect(t.widget<TextButton>(button(Icons.bookmark)).onPressed, isNotNull);
    expect(t.widget<TextButton>(like).onPressed, isNull);
    likeResult.complete();
    await t.pumpAndSettle();
    expect(button(Icons.thumb_up_rounded), findsOneWidget);
    expect(find.text('34'), findsOneWidget);
    expect(button(Icons.bookmark), findsOneWidget);

    await tap(t, button(Icons.watch_later_outlined));
    expect(touches, 3);
    shell.read<Preferences>().toggle(Option.haptics, false);
    await t.pumpAndSettle();
    await tap(t, button(Icons.watch_later));
    expect(touches, 3);
    expect(button(Icons.watch_later_outlined), findsOneWidget);
  });

  testWidgets('横视频和竖视频按媒体尺寸申请全屏方向，换片、系统返回和手动设置可恢复', (t) async {
    final backend = await mountApp(t);
    final player = t.element(find.byType(Shell)).read<Playback>();
    final orientations = <Object?>[];
    final bars = <Object?>[];
    const channel = MethodChannel('dev.skono.sekiya/player');
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemChrome.setPreferredOrientations') orientations.add(call.arguments);
      return null;
    });
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'fullscreen') bars.add(call.arguments);
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      messenger.setMockMethodCallHandler(channel, null);
    });
    await tap(t, find.text('片段 1'));
    final surface = t.state(find.byType(PlayerSurface));
    final engine = player.controller;
    await tap(t, find.byTooltip('全屏'));
    const landscape = ['DeviceOrientation.landscapeLeft', 'DeviceOrientation.landscapeRight'];
    expect(orientations, [landscape]);
    expect(bars, [true]);
    t.view.physicalSize = const Size(844, 390);
    await t.pumpAndSettle();
    expect(t.state(find.byType(PlayerSurface)), same(surface));
    expect(player.controller, same(engine));
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    await tap(t, find.byTooltip('画面比例'));
    expect(find.byKey(const ValueKey('player-side-sheet')), findsOneWidget);
    await tap(t, find.text('4:3'));
    final frame = t.getSize(find.byKey(const ValueKey('player-picture')));
    expect(frame.aspectRatio, closeTo(4 / 3, .001));
    expect(orientations, [landscape]);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(orientations.last, isEmpty);
    expect(bars.last, false);
    t.view.physicalSize = const Size(390, 844);
    await t.pumpAndSettle();
    backend.videoSize = const Size(360, 640);
    await player.start(const Entry(kind: Kind.video, id: '2', title: '竖屏'));
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('全屏'));
    expect(orientations.last, ['DeviceOrientation.portraitUp']);
    player.prefs.select(Choice.fullscreenDirection, 2);
    expect(orientations.last, landscape);
    player.prefs.select(Choice.fullscreenDirection, 0);
    expect(orientations.last, ['DeviceOrientation.portraitUp']);
    backend.videoSize = const Size(360, 360);
    await player.start(const Entry(kind: Kind.video, id: '3', title: '方形'));
    await t.pumpAndSettle();
    expect(orientations.last, isEmpty);
    await tap(t, find.byTooltip('退出全屏'));
    expect(bars, [true, false, true, false]);
  });

  for (final separate in [true, false]) {
    testWidgets('暂停后${separate ? "短简介" : "简介及推荐"}先折叠，横滑不折叠，关闭自动收起恢复高度', (t) async {
      await mountApp(t, values: {'preferences': '{"relatedTab":$separate}'});
      await tap(t, find.text('片段 1'));
      final surface = find.byType(PlayerSurface);
      final p = t.element(surface).read<Playback>();
      final header = find.byKey(const ValueKey('video-description-heading'));
      final list = find
          .ancestor(
            of: header,
            matching: find.byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            ),
          )
          .first;
      ScrollPosition position() => t.state<ScrollableState>(list).position;
      final tabs = find.widgetWithText(Tab, '简介');
      final full = t.getTopLeft(tabs).dy;
      await tap(t, find.byTooltip('暂停'));
      await t.drag(list, const Offset(-270, 0));
      await t.pumpAndSettle();
      expect(t.getTopLeft(tabs).dy, full);
      expect(DefaultTabController.of(t.element(tabs)).index, 1);
      await tap(t, tabs);
      await t.fling(list, const Offset(0, -82), 1500);
      await t.pumpAndSettle();
      final partial = t.getTopLeft(tabs).dy;
      expect(partial, inExclusiveRange(kToolbarHeight, full));
      expect(position().pixels, 0);
      p.prefs.toggle(Option.foldPaused, false);
      await t.pumpAndSettle();
      expect(t.getTopLeft(tabs).dy, full);
      p.prefs.toggle(Option.foldPaused, true);
      await t.pumpAndSettle();
      await t.drag(list, const Offset(0, -290));
      await t.pumpAndSettle();
      expect(find.text('接着冲'), findsOneWidget);
      expect(find.byTooltip('展开视频'), findsNothing);
      if (!separate) {
        expect(position().maxScrollExtent, greaterThan(0));
        expect(position().pixels, greaterThan(0));
      }
      t.view.physicalSize = const Size(430, 844);
      await t.pumpAndSettle();
      expect(t.getTopLeft(tabs).dy, closeTo(kToolbarHeight, 1));
    });
  }

  testWidgets('暂停后在评论区上滑收起，展开和续播保留阅读位置，播放中保持展开', (t) async {
    final backend = await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path.startsWith('/api/comment/')) {
            return response({
              'comment_list': [
                for (var i = 0; i < 30; i++)
                  {'vcid': 80 + i, 'uid': 15, 'content': '第 $i 条评论', 'username': '路人 $i'},
              ],
            });
          }
          if (path == '/api/video/1') return response(video(1));
          if (path.startsWith('/api/danmaku/')) return response([]);
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    await tap(t, find.text('片段 1'));
    final p = t.element(find.byType(PlayerSurface)).read<Playback>();
    await p.seek(const Duration(seconds: 20));
    await tap(t, find.widgetWithText(Tab, '评论'));
    final list = find.descendant(
      of: find.byType(CommentPanel),
      matching: find.byType(CustomScrollView),
    );
    final initialY = t.getTopLeft(list).dy;
    await t.drag(list, const Offset(0, -240));
    await t.pumpAndSettle();
    expect(t.getTopLeft(list).dy, initialY);
    await tap(t, find.byTooltip('暂停'));
    final scroll = t.widget<CustomScrollView>(list).controller!;
    final before = scroll.offset;
    final drag = await t.startGesture(t.getCenter(list));
    await drag.moveBy(const Offset(0, -32));
    await t.pump();
    await drag.moveBy(const Offset(0, -50));
    await t.pump();
    final partial = t.getTopLeft(list).dy;
    expect(partial, lessThan(initialY));
    expect(scroll.offset, closeTo(before, .1));
    await drag.moveBy(const Offset(0, -200));
    await t.pump();
    expect(t.getTopLeft(list).dy, lessThan(partial));
    expect(scroll.offset, greaterThan(before));
    final foldedY = t.getTopLeft(list).dy;
    await drag.moveBy(Offset(0, scroll.offset - 20));
    await t.pump();
    expect(scroll.offset, closeTo(20, .1));
    expect(t.getTopLeft(list).dy, foldedY);
    await drag.moveBy(const Offset(0, 60));
    await t.pump();
    expect(scroll.offset, closeTo(0, .1));
    expect(t.getTopLeft(list).dy, closeTo(foldedY + 40, .1));
    await drag.moveBy(const Offset(0, -170));
    await drag.up();
    await t.pumpAndSettle();
    expect(find.text('接着冲'), findsOneWidget);
    expect(find.byTooltip('展开视频'), findsNothing);
    expect(t.getTopLeft(list).dy, lessThan(initialY - 100));
    expect(p.playing, isFalse);
    final offset = scroll.offset;
    await tap(t, find.text('接着冲'));
    expect(p.playing, isTrue);
    await tap(t, find.byTooltip('暂停'));
    expect(find.byTooltip('收起视频'), findsNothing);
    expect(scroll.offset, closeTo(offset, .1));
    expect(t.getTopLeft(list).dy, initialY);
    await tap(t, find.byTooltip('全屏'));
    await tap(t, find.byTooltip('退出全屏'));
    expect(t.widget<CustomScrollView>(list).controller, same(scroll));
    expect(scroll.offset, closeTo(offset, .1));
    p.prefs.toggle(Option.foldPaused, false);
    await t.pumpAndSettle();
    await t.drag(list, const Offset(0, -210));
    await t.pumpAndSettle();
    expect(t.getTopLeft(list).dy, initialY);
    expect(find.text('接着冲'), findsNothing);
    await tap(t, find.byTooltip('播放'));
    expect(p.playing, isTrue);
    expect(p.position.inSeconds, 20);
    expect(backend.created, 1);
    expect(t.getTopLeft(list).dy, initialY);
  });

  testWidgets('窄屏调速、长按还原、锁定阻止跳转，控件不显示静音按钮', (t) async {
    await mountApp(t, size: const Size(320, 700));
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final p = t.element(surface).read<Playback>();
    await tap(t, find.byTooltip('播放速度'));
    expect(find.byKey(const ValueKey('player-bottom-sheet')), findsOneWidget);
    await tap(t, find.text('1.5×'));
    expect(p.rate, 1.5);
    await p.volume(.42);
    await t.pump();
    expect(find.byTooltip('静音'), findsNothing);
    expect(find.byTooltip('取消静音'), findsNothing);
    expect(p.controller!.value.volume, closeTo(.42, .001));
    await tap(t, find.byTooltip('全屏'));
    final press = await t.startGesture(t.getCenter(surface));
    await t.pump(const Duration(milliseconds: 750));
    expect(p.rate, 2);
    await press.up();
    await t.pumpAndSettle();
    expect(p.rate, 1.5);
    await tap(t, find.byTooltip('锁定'));
    await t.drag(surface, const Offset(120, 0));
    await t.pumpAndSettle();
    expect(p.position, Duration.zero);
    expect(find.byTooltip('解锁'), findsOneWidget);
    await tap(t, find.byTooltip('解锁'));
    await t.drag(surface, const Offset(120, 0));
    await t.pumpAndSettle();
    expect(p.position, greaterThan(Duration.zero));
  });

  testWidgets('切换全屏中断长按后恢复原倍速，锁定后可以唤回解锁按钮', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final p = t.element(surface).read<Playback>();
    await p.setRate(1.25);
    await tap(t, find.byTooltip('全屏'));
    final hold = await t.startGesture(t.getCenter(surface));
    await t.pump(const Duration(milliseconds: 700));
    expect(p.rate, 2);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(p.rate, 1.25);
    await hold.up();
    await t.pumpAndSettle();
    expect(p.rate, 1.25);
    await tap(t, find.byTooltip('全屏'));
    await tap(t, find.byTooltip('锁定'));
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.byTooltip('解锁'), findsNothing);
    await tap(t, surface);
    expect(find.byTooltip('解锁').hitTestable(), findsOneWidget);
    await tap(t, find.byTooltip('解锁'));
    expect(find.byTooltip('退出全屏').hitTestable(), findsOneWidget);
  });

  testWidgets('全屏锁定键可换侧或隐藏，互动按钮与隐藏后的进度条可独立设置', (t) async {
    await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final prefs = t.element(surface).read<Preferences>();
    await tap(t, find.byTooltip('全屏'));
    expect(t.getCenter(find.byTooltip('锁定')).dx, lessThan(t.getCenter(surface).dx));
    expect(find.byTooltip('点赞'), findsOneWidget);
    prefs.select(Choice.lockPosition, 1);
    prefs.toggle(Option.fullscreenActions, false);
    await t.pumpAndSettle();
    expect(t.getCenter(find.byTooltip('锁定')).dx, greaterThan(t.getCenter(surface).dx));
    expect(find.byTooltip('点赞'), findsNothing);
    await tap(t, find.byTooltip('锁定'));
    prefs.select(Choice.lockPosition, 2);
    await t.pumpAndSettle();
    await tap(t, find.byTooltip('解锁'));
    expect(find.byTooltip('锁定'), findsNothing);
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.byType(PlayerProgressHint), findsNothing);
    prefs.select(Choice.progressHint, 1);
    await t.pumpAndSettle();
    expect(find.byType(PlayerProgressHint), findsNothing);
    await tap(t, surface);
    await tap(t, find.byTooltip('退出全屏'));
    await t.pump(const Duration(seconds: 4));
    await t.pumpAndSettle();
    expect(find.byType(PlayerProgressHint), findsNothing);
  });

  testWidgets('鼠标双击切换全屏，键盘退出，画面尺寸变化和大字体下控件仍可用', (t) async {
    final backend = await mountApp(t);
    await tap(t, find.text('片段 1'));
    final surface = find.byType(PlayerSurface);
    final center = t.getCenter(surface);
    await t.tapAt(center, kind: PointerDeviceKind.mouse);
    await t.pump(const Duration(milliseconds: 80));
    await t.tapAt(center, kind: PointerDeviceKind.mouse);
    await t.pumpAndSettle();
    expect(backend.playing, isTrue);
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(320, 690), const Size(695, 320), const Size(1160, 680)]) {
      t.view.physicalSize = size;
      await t.pumpAndSettle();
      expect(find.byTooltip('退出全屏').hitTestable(), findsOneWidget);
      expect(t.takeException(), isNull);
    }
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byTooltip('全屏'), findsOneWidget);
    expect(backend.created, 1);
  });
}
