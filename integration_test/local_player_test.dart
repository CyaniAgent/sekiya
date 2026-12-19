import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/offline.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/l10n/app_language.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/main.dart';
import 'package:sekiya/player/engine.dart';
import 'package:sekiya/player/pip_layer.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/system_playback.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/support.dart' show fakeApi;

Future<void> until(WidgetTester tester, bool Function() ready, String reason) async {
  final end = DateTime.now().add(const Duration(seconds: 45));
  while (!ready() && DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 200));
  }
  expect(ready(), isTrue, reason: reason);
}

Future<void> _removeFixture(Directory dir) async {
  // Windows may release a decoder's file handle after the player is disposed.
  for (var attempt = 0; ; attempt++) {
    try {
      await dir.delete(recursive: true);
      return;
    } on FileSystemException catch (error) {
      if (error.osError?.errorCode != 32 || attempt >= 10) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('MPV 实际画面方向、全屏切换、暂停、调速和截图', (tester) async {
    final dir = await Directory.systemTemp.createTemp('sekiya-rotation-');
    addTearDown(() => _removeFixture(dir));
    Future<void> generate(List<String> args) async {
      final result = await Process.run('ffmpeg', [
        '-v',
        'error',
        ...args,
      ], workingDirectory: dir.path);
      expect(result.exitCode, 0, reason: result.stderr.toString());
    }

    await generate([
      '-f',
      'lavfi',
      '-i',
      'testsrc2=size=640x360:rate=24',
      '-t',
      '24',
      '-c:v',
      'libx264',
      '-preset',
      'ultrafast',
      '-g',
      '24',
      '1.mp4',
    ]);
    await generate(['-display_rotation:v:0', '90', '-i', '1.mp4', '-c', 'copy', '2.mp4']);
    SharedPreferences.setMockInitialValues({
      'preferences': '{"privateMode":true,"hideDelay":0,"autoplay":true}',
    });
    final store = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      Sekiya(
        store: store,
        client: fakeApi(),
        restore: false,
        createDownloads: (owner) => _Clips(store, owner, dir),
      ),
    );
    final shell = tester.element(find.byType(Shell));
    final p = shell.read<Playback>();
    for (final (id, size) in [('1', const Size(640, 360)), ('2', const Size(360, 640))]) {
      final item = Entry(kind: Kind.video, id: id, title: '本地片段 $id');
      unawaited(watch(shell, item));
      await until(
        tester,
        () =>
            p.error != null ||
            p.ready && p.firstFrameReady && p.playing && p.position.inMilliseconds > 500,
        '本地视频未开始播放',
      );
      expect(p.error, isNull);
      final engine = p.controller! as MpvEngine;
      expect(engine.value.size, size);
      await tester.pump(const Duration(milliseconds: 550));
      final system = shell.read<SystemPlayback>();
      expect(system.supportsPip, isTrue);
      await tester.tap(find.byKey(const ValueKey('enter-pip')));
      await until(
        tester,
        () => system.pip && find.byKey(const ValueKey('system-pip-window')).evaluate().isNotEmpty,
        '未显示桌面画中画',
      );
      final start = p.position;
      await until(tester, () => p.position > start + const Duration(milliseconds: 350), '画中画未继续播放');
      expect(p.controller, same(engine));
      await system.exitPip();
      await tester.pump(const Duration(milliseconds: 600));
      expect(system.pip, isFalse);
      expect(p.controller, same(engine));
      await tester.tap(find.byTooltip('暂停'));
      await until(tester, () => !p.playing, '未暂停');
      await tester.tap(find.byTooltip('全屏'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byTooltip('截图'), findsOneWidget);
      final bytes = await engine.captureFrame();
      expect(bytes?.take(2), [0xff, 0xd8]);
      expect(bytes!.length, greaterThan(1024));
      final decoder = await ui.instantiateImageCodec(bytes);
      final frame = (await decoder.getNextFrame()).image;
      final captured = Size(frame.width.toDouble(), frame.height.toDouble());
      frame.dispose();
      decoder.dispose();
      expect(captured, size, reason: '截图方向应与视频画面一致');
      await tester.tap(find.byTooltip('播放速度'));
      await tester.pump(const Duration(milliseconds: 420));
      await tester.tap(find.text('1.5×').last);
      await until(tester, () => p.rate == 1.5, '未切换到指定倍速');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.byTooltip('退出全屏'));
      await tester.pump(const Duration(milliseconds: 700));
      expect(p.controller, same(engine));
      expect(p.playing, isFalse);
      if (id == '1') {
        await p.seek(const Duration(seconds: 8));
        await until(tester, () => p.position.inSeconds >= 7, '未跳转到第一段视频的目标位置');
        final checkpoint = p.position;
        final context = tester.element(find.byType(WatchPage));
        unawaited(watch(context, const Entry(kind: Kind.video, id: '2', title: '新页面')));
        final child = find.byWidgetPredicate(
          (widget) => widget is WatchPage && widget.source?.id == '2',
        );
        await until(tester, () => child.evaluate().length == 1, '第二个视频页面未出现');
        final next = tester.element(child).read<Playback>();
        expect(next, isNot(same(p)));
        await until(
          tester,
          () =>
              next.ready &&
              next.playing &&
              next.firstFrameReady &&
              next.position.inMilliseconds >= 650,
          '第二个视频未播放',
        );
        expect(next.controller!.value.size, const Size(360, 640));
        expect(p.controller, isNull);
        await tester.binding.handlePopRoute();
        await tester.pump(const Duration(milliseconds: 750));
        await until(
          tester,
          () =>
              p.ready &&
              !p.loading &&
              p.rate == 1.5 &&
              (p.position - checkpoint).abs() < const Duration(milliseconds: 550),
          '未恢复原片位置与速度',
        );
        expect(p.playing, isFalse);
        expect(p.controller!.value.size, size);
        expect(next.controller, isNull);
      }
      final previous = p.position;
      await tester.tap(find.byTooltip('播放'));
      await until(tester, () => p.position > previous + const Duration(seconds: 1), '未从原位置续播');
      await p.toggle();
      await until(tester, () => !p.playing, '未暂停');
      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(milliseconds: 750));
      expect(p.controller, isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
    // Exercise the TV route with the same local clip and a real decoder.
    await tester.pumpWidget(
      Sekiya(
        store: store,
        client: fakeApi(),
        restore: false,
        tv: true,
        createDownloads: (owner) => _Clips(store, owner, dir),
      ),
    );
    final tvShell = tester.element(find.byType(Shell));
    final tv = tvShell.read<Playback>();
    final prefs = tvShell.read<Preferences>();
    await until(tester, () => FocusManager.instance.primaryFocus?.debugLabel == '视频 0', '未选中首个视频');
    await tester.sendKeyEvent(LogicalKeyboardKey.select, platform: 'android');
    await until(tester, () => tv.ready && tv.firstFrameReady && tv.playing, '电视版未开始播放');
    await tester.pump(const Duration(milliseconds: 650));
    expect(tv.controller, isA<MpvEngine>());
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.mediaPause, platform: 'android');
    await until(tester, () => !tv.playing, '遥控器未暂停');
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight, platform: 'android');
    await until(tester, () => tv.position.inSeconds >= 9, '遥控器未快进');
    final tvEngine = tv.controller;
    expect(prefs.value(Choice.language), AppLanguage.meme.index);
    await until(tester, () => find.byTooltip('接着冲').evaluate().isNotEmpty, '电视初始语言应为梗体中文');
    prefs.setStandardWords({'resume'});
    await until(tester, () => find.byTooltip('继续播放').evaluate().isNotEmpty, '单条偏好未生效');
    prefs.setStandardWords({});
    await until(tester, () => find.byTooltip('接着冲').evaluate().isNotEmpty, '单条偏好没有恢复');
    prefs.select(Choice.language, AppLanguage.simplified.index);
    await until(tester, () => find.byTooltip('继续播放').evaluate().isNotEmpty, '简体中文未更新');
    prefs.select(Choice.language, AppLanguage.meme.index);
    await until(tester, () => find.byTooltip('接着冲').evaluate().isNotEmpty, '梗体中文未更新');
    prefs.select(Choice.language, AppLanguage.english.index);
    await until(tester, () => find.byTooltip('Exit fullscreen').evaluate().isNotEmpty, '英文未更新');
    expect(tv.controller, same(tvEngine));
    expect(tv.position.inSeconds, greaterThanOrEqualTo(9));
    await tester.sendKeyEvent(LogicalKeyboardKey.mediaPlay, platform: 'android');
    await until(tester, () => tv.playing, '遥控器未恢复播放');
    await tester.binding.handlePopRoute();
    await until(
      tester,
      () => tv.controller == null && FocusManager.instance.primaryFocus?.debugLabel == '视频 0',
      '返回后播放器未释放或首页焦点未恢复',
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
  registerLivePlaybackTest();
}

class _Clips extends Downloads {
  _Clips(super.store, super.owner, this.root) : super(directory: () async => root);
  final Directory root;

  @override
  bool has(Entry item) => item.id == '1' || item.id == '2';

  @override
  Future<Uri> fileUri(Entry item) async => root.uri.resolve('${item.id}.mp4');
}

void registerLivePlaybackTest() {
  testWidgets('本机无结束标记的 HLS 直播可经 MPV 播放并切线', (tester) async {
    final dir = await Directory.systemTemp.createTemp('sekiya-hls-');
    addTearDown(() => _removeFixture(dir));
    final gen = await Process.run('ffmpeg', [
      '-v',
      'error',
      '-f',
      'lavfi',
      '-i',
      'testsrc2=size=640x360:rate=24',
      '-t',
      '18',
      '-c:v',
      'libx264',
      '-preset',
      'ultrafast',
      '-g',
      '24',
      '-f',
      'hls',
      '-hls_time',
      '1',
      '-hls_list_size',
      '0',
      '-hls_flags',
      'omit_endlist',
      'test.m3u8',
    ], workingDirectory: dir.path);
    expect(gen.exitCode, 0, reason: gen.stderr.toString());
    final segments = <String, List<int>>{};
    await for (final file in dir.list()) {
      if (file is File) segments[file.uri.pathSegments.last] = await file.readAsBytes();
    }
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final base = 'http://127.0.0.1:${server.port}';
    final paths = <String>{};
    server.listen((request) async {
      final name = request.uri.pathSegments.last;
      final res = request.response;
      final data = segments[name];
      if (data == null) {
        res.statusCode = 404;
        await res.close();
        return;
      }
      paths.add(request.uri.path);
      res.headers.contentType = name.endsWith('ts')
          ? ContentType('video', 'mp2t')
          : ContentType('application', 'vnd.apple.mpegurl');
      res.add(data);
      await res.close();
    });
    SharedPreferences.setMockInitialValues({'preferences': '{"privateMode":true,"hideDelay":0}'});
    final store = await SharedPreferences.getInstance();
    final client = fakeApi();
    addTearDown(client.close);
    final library = _LoopbackLibrary(client, base);
    final prefs = Preferences(store, tv: false);
    final shelf = Shelf(store, 'guest');
    final files = Downloads(store, 'guest', directory: () async => dir);
    final playback = Playback(library, shelf, prefs, files);
    final system = SystemPlayback(playback);
    unawaited(
      playback.start(
        const Entry(kind: Kind.live, id: 'demo', title: '测试直播', author: '测试主播', views: 35),
      ),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<Library>.value(value: library),
          ChangeNotifierProvider(create: (_) => prefs),
          ChangeNotifierProvider(create: (_) => shelf),
          ChangeNotifierProvider(create: (_) => files, lazy: false),
          ChangeNotifierProvider(create: (_) => playback),
          ChangeNotifierProvider(create: (_) => Accounts(client)),
          ChangeNotifierProvider(create: (_) => system, lazy: false),
        ],
        child: MaterialApp(
          builder: (context, child) => PipLayer(child: child!),
          home: const WatchPage(),
        ),
      ),
    );
    Future<void> verify(String line) async {
      await tester.pump(const Duration(milliseconds: 500));
      await until(
        tester,
        () =>
            playback.error != null ||
            playback.ready &&
                playback.playing &&
                playback.line == line &&
                playback.controller!.value.size.width > 0 &&
                !playback.controller!.value.isBuffering,
        '直播没有开始播放',
      );
      expect(playback.error, isNull);
      expect(playback.controller, isA<MpvEngine>());
      if (line == '默认线路') expect(find.text('测试主播'), findsOneWidget);
      expect(find.byType(Slider), findsNothing);
      expect(find.text('倍速'), findsNothing);
    }

    await verify('默认线路');
    final original = playback.controller;
    expect(await system.enterPip(playback), isTrue);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('system-pip-window')), findsOneWidget);
    expect(playback.playing, isTrue);
    await system.exitPip();
    await tester.pump(const Duration(milliseconds: 550));
    expect(playback.controller, same(original));
    await tester.tap(find.byTooltip('全屏'));
    await tester.pump(const Duration(milliseconds: 750));
    expect(find.byTooltip('退出全屏'), findsOneWidget);
    expect(find.byTooltip('播放速度'), findsNothing);
    expect(find.byKey(const ValueKey('player-timeline')), findsNothing);
    expect(playback.controller, same(original));
    await tester.tap(find.byTooltip('播放线路'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('线路二').last);
    await verify('线路二');
    await tester.tap(find.byTooltip('退出全屏'));
    await tester.pump(const Duration(milliseconds: 650));
    expect(find.text('测试主播'), findsOneWidget);
    expect(paths, containsAll(['/main/test.m3u8', '/backup/test.m3u8']));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

// This fixture may use loopback HTTP. Service responses still require HTTPS.
class _LoopbackLibrary extends Library {
  _LoopbackLibrary(super.client, this.base);
  final String base;
  @override
  Future<Playable> resolve(Entry entry, {bool private = false}) async => Playable(entry, {
    '默认线路': Uri.parse('$base/main/test.m3u8'),
    '线路二': Uri.parse('$base/backup/test.m3u8'),
  });
}
