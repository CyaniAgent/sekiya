import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/mini.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/system_playback.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart'
    show VideoEvent, VideoEventType;

import '../support.dart';

const _channel = MethodChannel('dev.skono.sekiya/system_playback');

class _Host {
  _Host(this.tester) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      if (call.method == 'update') {
        state = call.arguments as Map<Object?, Object?>;
        return !failAudio || state['background'] == false;
      }
      if (call.method == 'enterPip') return allowPip;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  }

  final WidgetTester tester;
  bool failAudio = false, allowPip = true;
  Map<Object?, Object?> state = {};
  int get session => state['session']! as int;

  Future<void> signal(String name, Object args) async {
    final result = await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(MethodCall(name, args)),
      null,
    );
    _channel.codec.decodeEnvelope(result!);
    await tester.pump();
  }

  Future<void> command(String action, {int? target, int? ms}) =>
      signal('command', {'session': target ?? session, 'action': action, 'position': ?ms});

  void hide() {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
  }

  void show() {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }
}

void main() {
  testWidgets('只有音频时不请求弹幕、不显示视频切换，后台暂停仍保存播放进度', (t) async {
    final host = _Host(t);
    final paths = <String>[];
    final platform = await mountApp(
      t,
      values: {'preferences': '{"back":0}'},
      client: fakeApi(
        handler: (r) async {
          paths.add(r.url.path);
          if (r.url.path == '/api/video/1') {
            return response({
              ...video(1),
              'video_url': '',
              'audio_url': 'https://example.org/audio.aac',
            });
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    platform.videoSize = Size.zero;
    final shell = t.element(find.byType(Shell));
    final p = shell.read<Playback>();
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    expect(p.playing, isTrue);
    expect(p.audioOnly, isTrue);
    expect(p.listenTarget, isNull);
    expect(paths.where((path) => path.startsWith('/api/danmaku/')), isEmpty);
    expect(find.byKey(const ValueKey('player-toggle-audio')), findsNothing);
    expect(find.byKey(const ValueKey('audio-artwork')), findsOneWidget);
    final engine = p.controller;
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    expect(find.byKey(const ValueKey('audio-artwork')), findsOneWidget);
    await t.tap(find.byType(MiniPlayer));
    await t.pumpAndSettle();
    expect(p.controller, same(engine));
    expect(p.audioOnly, isTrue);
    await p.seek(const Duration(seconds: 24));
    host.hide();
    await t.pump();
    expect(p.playing, isTrue);
    expect(host.state['background'], isTrue);
    await host.command('pause');
    expect(p.playing, isFalse);
    expect(shell.read<Shelf>().knownPosition(p.item!), 24);
    host.show();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('后台断流重连时通过媒体控件暂停，地址恢复后仍保持暂停', (t) async {
    final host = _Host(t);
    final backend = await mountApp(t);
    final p = t.element(find.byType(Shell)).read<Playback>();
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    await p.toggleListening();
    host.hide();
    backend.events.values.single.addError(PlatformException(code: 'interrupted', message: '断流'));
    await t.pump();
    expect(host.state['loading'], isTrue);
    await host.command('pause');
    expect(host.state['loading'], isFalse);
    expect(host.state['active'], isTrue);
    await t.pump(const Duration(seconds: 2));
    expect(p.ready, isTrue);
    expect(p.playing, isFalse);
    expect(p.wantsPlayback, isFalse);
    await host.command('play');
    expect(p.playing, isTrue);
    host.show();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('切入独立音轨立即退后台，缓冲期间接受暂停，恢复后不会自行开播', (t) async {
    final host = _Host(t);
    final backend = await mountApp(
      t,
      client: fakeApi(
        handler: (r) async => response(switch (r.url.path) {
          '/api/video/1' => {...video(1), 'audio_url': 'https://example.org/listen.aac'},
          '/api/danmaku/1' => [],
          _ => {
            'video_list': [video(1)],
          },
        }),
      ),
    );
    final p = t.element(find.byType(Shell)).read<Playback>();
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    final switching = p.toggleListening();
    host.hide();
    await switching;
    await t.pump();
    expect(p.playing, isTrue);
    expect(host.state['background'], isTrue);
    final events = backend.events.values.single;
    events.add(VideoEvent(eventType: VideoEventType.bufferingStart));
    await t.pump();
    expect(host.state['loading'], isTrue);
    expect(host.state['active'], isTrue);
    await host.command('pause');
    expect(host.state['loading'], isFalse);
    events.add(VideoEvent(eventType: VideoEventType.bufferingEnd));
    await t.pump();
    expect(p.wantsPlayback, isFalse);
    expect(backend.playing, isFalse);
    await host.command('play');
    expect(backend.playing, isTrue);
    await host.command('stop');
    expect(host.state['active'], isFalse);
    host.show();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('默认离开暂停，后台开关控制续播，系统操作跟随当前视频并尊重无痕设置', (t) async {
    final host = _Host(t);
    final backend = await mountApp(t, size: const Size(360, 780));
    final shell = t.element(find.byType(Shell));
    final p = shell.read<Playback>();
    final prefs = p.prefs;
    final system = shell.read<SystemPlayback>();
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    expect(host.state['title'], '片段 1');
    expect(host.state['background'], isFalse);
    expect(host.state['auto'], isFalse);
    expect(host.state['playing'], isTrue);
    expect(find.byKey(const ValueKey('enter-pip')).hitTestable(), findsOneWidget);
    final original = p.controller;
    host.hide();
    await t.pump();
    expect(backend.playing, isFalse);
    await host.command('play');
    host.show();
    await t.pumpAndSettle();
    expect(p.playing, isFalse);
    await t.tap(find.byKey(const ValueKey('player-options')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('menu-background-audio')));
    await t.pumpAndSettle();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(prefs.on(Option.backgroundAudio), isTrue);
    prefs.toggle(Option.privateMode, true);
    await host.command('play');
    host.hide();
    await t.pump();
    expect(backend.playing, isTrue);
    expect(host.state['title'], 'Sekiya');
    expect(host.state['artist'], '');
    await host.command('pause');
    await host.command('seek', ms: 20000);
    expect(p.position, const Duration(seconds: 20));
    await host.command('play');
    expect(backend.playing, isTrue);
    final old = host.session;
    await host.command('stop');
    expect(host.state['active'], isFalse);
    await host.command('play', target: old);
    expect(backend.playing, isFalse);
    host.show();
    await p.toggle();
    await t.pumpAndSettle();
    expect(host.state['active'], isTrue);
    expect(p.controller, same(original));
    expect(host.session, isNot(old));
    host.failAudio = true;
    prefs.toggle(Option.privateMode, false);
    await t.pumpAndSettle();
    expect(system.audioFailed, isTrue);
    host.hide();
    await t.pump();
    expect(p.playing, isFalse);
    host.failAudio = false;
    host.show();
    await t.pumpAndSettle();
    expect(system.audioFailed, isFalse);
    expect(p.playing, isFalse);
    await host.command('play');
    host.hide();
    await t.pump();
    expect(p.playing, isTrue);
    host.show();
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('系统小窗等待平台回调，保留页面、解码器和进度，拒绝权限可恢复', (t) async {
    final host = _Host(t);
    final backend = await mountApp(t);
    final shell = t.element(find.byType(Shell));
    final p = shell.read<Playback>();
    final system = shell.read<SystemPlayback>();
    p.prefs.toggle(Option.autoPip, true);
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    final page = t.state(find.byType(WatchPage));
    final engine = p.controller;
    expect(host.state['auto'], isTrue);
    await p.seek(const Duration(seconds: 12));
    host.allowPip = false;
    expect(await system.enterPip(p), isFalse);
    expect(system.pip, isFalse);
    host.allowPip = true;
    await t.tap(find.byKey(const ValueKey('enter-pip')));
    await t.pump();
    expect(system.pip, isFalse);
    await host.signal('pipChanged', true);
    t.view.physicalSize = const Size(196, 110);
    await t.pump();
    expect(find.byKey(const ValueKey('system-pip-window')), findsOneWidget);
    expect(find.byType(WatchPage), findsNothing);
    expect(backend.created, 1);
    expect(p.position.inSeconds, 12);
    host.hide();
    await t.pump();
    expect(p.playing, isTrue);
    host.show();
    t.view.physicalSize = const Size(390, 844);
    await host.signal('pipChanged', false);
    await t.pumpAndSettle();
    expect(t.state(find.byType(WatchPage)), same(page));
    expect(p.controller, same(engine));
    await host.command('pause');
    expect(host.state['auto'], isFalse);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('父子页面、换片和返回时，旧媒体会话的命令不能影响当前播放器', (t) async {
    final host = _Host(t);
    await mountApp(t);
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    BuildContext here() => t.element(find.byType(WatchPage));
    final system = here().read<SystemPlayback>();
    final first = system.player;
    first.prefs.toggle(Option.autoPip, true);
    final previous = host.session;
    unawaited(watch(here(), const Entry(kind: Kind.video, id: '2', title: '片段 2')));
    await t.pumpAndSettle();
    expect(system.player.item?.id, '2');
    expect(first.controller, isNull);
    await host.command('pause', target: previous);
    expect(system.player.playing, isTrue);
    final second = host.session;
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(system.player, same(first));
    expect(host.state['auto'], isTrue);
    await host.command('stop', target: second);
    expect(first.playing, isTrue);
    final restored = host.session;
    await first.start(const Entry(kind: Kind.video, id: '3', title: '片段 3'));
    await host.command('pause', target: restored);
    expect(first.playing, isTrue);
    await host.command('pause');
    expect(first.playing, isFalse);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('地址返回前进入后台，恢复页面不覆盖暂停决定，纯音频线路不进入画中画', (t) async {
    final host = _Host(t);
    final pending = Completer<http.Response>();
    final api = fakeApi(
      handler: (req) async {
        if (req.url.path == '/api/video/1') return pending.future;
        if (req.url.path.startsWith('/api/danmaku/')) return response([]);
        return response({
          'video_list': [video(1)],
        });
      },
    );
    final backend = await mountApp(t, client: api);
    final shell = t.element(find.byType(Shell));
    final p = shell.read<Playback>();
    final system = shell.read<SystemPlayback>();
    final opening = p.start(const Entry(kind: Kind.video, id: '1', title: '延迟'));
    await t.pump();
    expect(p.loading, isTrue);
    host.hide();
    host.show();
    pending.complete(response({...video(1), 'audio_url': 'https://example.org/audio.aac'}));
    await opening;
    await t.pump();
    expect(backend.playing, isFalse);
    expect(p.wantsPlayback, isFalse);
    await p.setPlaying(true);
    await p.changeLine('仅音频');
    expect(backend.playing, isTrue);
    expect(await system.enterPip(p), isFalse);
    expect(host.state['ratio'], 0.0);
    await t.pumpWidget(const SizedBox.shrink());
  });
}
