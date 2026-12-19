import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/offline.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/main.dart';
import 'package:sekiya/player/engine.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/mini.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/profile.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_player_test.dart' show registerLivePlaybackTest, until;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  Future<void> mount(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'preferences': '{"privateMode":true,"autoplay":false}',
    });
    final store = await SharedPreferences.getInstance();
    final dir = await Directory.systemTemp.createTemp('sekiya-playback-');
    addTearDown(() async => dir.delete(recursive: true));
    await tester.pumpWidget(
      Sekiya(
        store: store,
        client: newClient(),
        restore: false,
        createDownloads: (owner) => Downloads(store, owner, directory: () async => dir),
      ),
    );
  }

  testWidgets('游客公开推荐、搜索与原生播放器', (tester) async {
    await mount(tester);
    final tiles = find.byType(VideoTile);
    await until(tester, () => tiles.evaluate().isNotEmpty, '公开推荐未返回视频');
    final search = find.byType(SearchBar);
    await tester.tap(search.evaluate().isEmpty ? find.byTooltip('搜索') : search);
    await tester.pump(const Duration(milliseconds: 600));
    await until(tester, () => find.byType(SearchPage).evaluate().isNotEmpty, '搜索页未打开');
    await tester.enterText(find.byType(TextField).last, 'ottohub服务器之旅');
    await tester.tap(find.byTooltip('搜索').last);
    await until(tester, () => tiles.evaluate().isNotEmpty, '未检索到公开测试视频');
    await tester.tap(tiles.first);
    await tester.pump(const Duration(milliseconds: 650));
    await until(tester, () => find.byType(WatchPage).evaluate().isNotEmpty, '播放页未打开');
    final playback = tester.element(find.byType(WatchPage)).read<Playback>();
    await until(
      tester,
      () => playback.error != null || playback.ready && !playback.loading,
      '视频未就绪',
    );
    expect(playback.error, isNull);
    if (Platform.isWindows) expect(playback.controller, isA<MpvEngine>());
    expect(playback.duration.inSeconds, greaterThan(5));
    final started = Stopwatch()..start();
    int lastReport = -1;
    void report({bool force = false}) {
      final value = playback.controller?.value;
      final step = started.elapsed.inSeconds ~/ 5;
      if (!force && lastReport == step) return;
      lastReport = step;
      debugPrint(
        '播放进度 ${playback.position.inMilliseconds}ms, '
        '播放 ${playback.playing}, 缓冲 ${value?.isBuffering}, '
        '已缓冲至 ${value?.buffered.lastOrNull?.end.inMilliseconds}ms, '
        '结束 ${value?.isCompleted}, 错误 ${playback.error != null}',
      );
    }

    report();
    await playback.volume(0);
    await playback.seek(const Duration(seconds: 2));
    await playback.toggle();
    report(force: true);
    bool advanced() => playback.playing && playback.position.inMilliseconds > 2300;
    final switchLine = find.byKey(const ValueKey('player-switch-line'));
    final reload = find.byKey(const ValueKey('player-reload'));
    debugPrint('当前线路 ${playback.line}，可切换至 ${playback.alternateLine ?? "无"}');
    await until(tester, () {
      report();
      return advanced() || playback.error != null && reload.evaluate().isNotEmpty;
    }, '原生视频进度未前进');
    if (!advanced() && switchLine.evaluate().isEmpty) {
      final original = playback.controller;
      final before = playback.position;
      await tester.tap(reload);
      await until(tester, () {
        report();
        return !identical(playback.controller, original) && !playback.loading && advanced();
      }, '重新连接后播放未前进');
      expect(playback.position, greaterThan(before));
      expect(playback.controller?.value.volume, closeTo(0, .01));
    } else if (!advanced() && switchLine.evaluate().isNotEmpty) {
      final previous = playback.line;
      debugPrint('播放线路变更：$previous → ${playback.alternateLine}');
      await tester.tap(switchLine.first);
      await until(tester, () {
        report();
        return playback.line != previous && !playback.loading && advanced();
      }, '切换备用线路后进度未前进');
      expect(playback.controller?.value.volume, closeTo(0, 0.01));
    }
    expect(playback.error, isNull);
    expect(advanced(), isTrue);
    await playback.toggle();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 650));
    expect(playback.controller, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  const probe = String.fromEnvironment('SEKIYA_SEEK_TEST_VIDEO');
  if (probe.isNotEmpty) {
    testWidgets('指定点播片段加载、跳转播放和暂停', (tester) async {
      await mount(tester);
      final context = tester.element(find.byType(Shell));
      final player = context.read<Playback>();
      unawaited(watch(context, const Entry(kind: Kind.video, id: probe, title: '公开点播')));
      await until(tester, () => player.error != null || player.ready && !player.loading, '指定点播未就绪');
      expect(player.error, isNull);
      expect(player.playing, isFalse);
      await player.volume(0);
      final at = Duration(seconds: (player.duration.inSeconds ~/ 3).clamp(0, 60));
      await player.seek(at);
      await player.toggle();
      await until(
        tester,
        () =>
            player.error != null ||
            player.playing && player.position > at + const Duration(seconds: 3),
        '跳转后播放未前进',
      );
      expect(player.error, isNull);
      expect(find.text('视频播放中断'), findsNothing);
      expect(player.controller?.value.volume, closeTo(0, .01));
      await player.toggle();
      await tester.pump(const Duration(milliseconds: 500));
      expect(player.playing, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('公开短片从播放页缓存后可在离线列表打开并播放', (tester) async {
    await mount(tester);
    const clip = String.fromEnvironment('SEKIYA_CACHE_TEST_VIDEO', defaultValue: '36804');
    final context = tester.element(find.byType(Shell));
    final playback = context.read<Playback>();
    watch(context, const Entry(kind: Kind.video, id: clip, title: '公开短片'));
    await until(
      tester,
      () => playback.error != null || playback.ready && !playback.loading,
      '短片未就绪',
    );
    await tester.pump(const Duration(milliseconds: 400));
    expect(playback.error, isNull);
    expect(playback.item?.id, clip);
    final item = playback.item!;
    final files = playback.downloads;
    final cache = find.byTooltip('离线缓存');
    await tester.ensureVisible(cache);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(cache);
    await tester.pump(const Duration(milliseconds: 200));
    expect(files.items.single.id, item.id);
    final elapsed = Stopwatch()..start();
    var milestone = -1;
    try {
      while (files.progress(item) != null && elapsed.elapsed < const Duration(minutes: 2)) {
        final step = ((files.progress(item) ?? 0) * 10).floor();
        if (step != milestone) {
          milestone = step;
          debugPrint('缓存进度 ${step * 10}% / ${elapsed.elapsed.inSeconds}s');
        }
        await tester.pump(const Duration(milliseconds: 250));
      }
      expect(files.progress(item), isNull, reason: '缓存没有完成');
    } finally {
      if (files.progress(item) != null) {
        files.cancel(item);
        await until(tester, () => files.progress(item) == null, '未能取消缓存');
      }
    }
    expect(files.issue(item), isNull);
    expect(files.has(item), isTrue);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 650));
    expect(playback.controller, isNull);
    await tester.tap(find.byTooltip('个人中心').first);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('离线缓存'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LocalPage), findsOneWidget);
    await tester.tap(find.byType(EntryRow).first);
    await tester.pump(const Duration(milliseconds: 500));
    await until(
      tester,
      () => playback.error != null || playback.ready && !playback.loading,
      '离线文件打开超时',
    );
    expect(playback.error, isNull);
    expect(playback.local, isTrue);
    expect(playback.item?.id, item.id);
    await playback.volume(0);
    if (!playback.playing) await playback.toggle();
    await until(
      tester,
      () => playback.playing && playback.position.inMilliseconds > 500,
      '离线播放未前进',
    );
    final engine = playback.controller;
    final position = playback.position;
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 650));
    await until(tester, () => find.byTooltip('关闭小窗').evaluate().isNotEmpty, '小窗未出现');
    expect(playback.controller, same(engine));
    expect(playback.mini, isTrue);
    await tester.tap(find.byType(MiniPlayer));
    await until(
      tester,
      () =>
          find.byType(WatchPage).evaluate().isNotEmpty &&
          !playback.mini &&
          playback.position > position &&
          playback.firstFrameReady,
      '小窗展开后未继续播放',
    );
    await tester.pump(const Duration(milliseconds: 650));
    expect(playback.controller, same(engine));
    expect(playback.controller?.value.volume, closeTo(0, 0.01));
    expect(playback.playing, isTrue);
    await playback.toggle();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  if (const bool.fromEnvironment('SEKIYA_TEST_HLS')) registerLivePlaybackTest();
}
