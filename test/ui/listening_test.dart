import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/listening_page.dart';
import 'package:sekiya/player/mini.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/watch.dart';

import '../support.dart';

Future<void> _open(WidgetTester t, String title) async {
  await t.tap(find.text(title));
  await t.pumpAndSettle();
}

Future<void> _enterListening(WidgetTester t) async {
  await t.tap(find.byKey(const ValueKey('player-toggle-audio')));
  await t.pumpAndSettle();
  expect(find.byType(ListeningPage), findsOneWidget);
}

void main() {
  testWidgets('相关视频的听视频页返回先回到当前视频，再返回上一层视频', (t) async {
    final backend = await mountApp(t, size: const Size(1200, 920));
    await _open(t, '片段 1');
    final related = find.text('片段 2').first;
    await t.ensureVisible(related);
    await t.pumpAndSettle();
    await t.tap(related);
    await t.pumpAndSettle();
    final second = t.element(find.byType(WatchPage)).read<Playback>();
    expect(second.item!.id, '2');
    final engine = second.controller;
    await _enterListening(t);
    expect(second.audioOnly, isTrue);
    expect(second.canReturnToVideo, isTrue);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '2');
    expect(second.audioOnly, isFalse);
    expect(second.controller, same(engine));
    expect(second.playing, isTrue);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '1');
    expect(find.byType(ListeningPage), findsNothing);
    expect(backend.playing, isTrue);
  });

  testWidgets('原地听视频返回保留解码器，后续返回进入视频小窗并可恢复', (t) async {
    final backend = await mountApp(t, values: {'preferences': '{"back":0}'});
    await _open(t, '片段 1');
    final page = t.element(find.byType(WatchPage));
    final player = page.read<Playback>();
    await player.seek(const Duration(seconds: 20));
    await t.pumpAndSettle();
    final engine = player.controller;

    await _enterListening(t);
    expect(player.audioOnly, isTrue);
    expect(player.canReturnToVideo, isTrue);
    await t.tap(find.descendant(of: find.byType(ListeningPage), matching: find.byType(BackButton)));
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(player.audioOnly, isFalse);
    expect(player.controller, same(engine));
    expect(player.position, const Duration(seconds: 20));

    await _enterListening(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(find.byType(WatchPage), findsOneWidget);
    expect(player.audioOnly, isFalse);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(player.mini, isTrue);
    expect(player.audioOnly, isFalse);
    expect(find.byType(MiniPlayer), findsOneWidget);
    expect(find.byKey(const ValueKey('audio-artwork')), findsNothing);
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    expect(backend.playing, isTrue);

    await t.tap(find.byType(MiniPlayer));
    await t.pumpAndSettle();
    expect(find.byType(WatchPage), findsOneWidget);
    expect(find.byType(ListeningPage), findsNothing);
    expect(find.byKey(const ValueKey('audio-artwork')), findsNothing);
    expect(player.audioOnly, isFalse);
    expect(player.controller, same(engine));
  });

  Future<TestVideo> openWithAudio(WidgetTester t) async {
    final backend = await mountApp(
      t,
      values: {'preferences': '{"back":0}'},
      client: fakeApi(
        handler: (r) async => response(switch (r.url.path) {
          '/api/video/1' => {...video(1), 'audio_url': 'https://example.org/listen.aac'},
          '/api/danmaku/1' => <Object>[],
          _ => {
            'video_list': [video(1)],
            'total_count': 1,
          },
        }),
      ),
    );
    await _open(t, '片段 1');
    return backend;
  }

  testWidgets('独立音频线路听视频返回切回视频线路并保留进度', (t) async {
    final backend = await openWithAudio(t);
    final player = t.element(find.byType(WatchPage)).read<Playback>();
    await player.seek(const Duration(seconds: 24));
    await t.pumpAndSettle();
    final videoEngine = player.controller;

    await _enterListening(t);
    expect(player.line, Playable.audioSource);
    expect(player.audioOnly, isTrue);
    expect(player.canReturnToVideo, isTrue);
    expect(player.controller, isNot(same(videoEngine)));

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(find.byType(WatchPage), findsOneWidget);
    expect(player.line, isNot(Playable.audioSource));
    expect(player.audioOnly, isFalse);
    expect(player.ready, isTrue);
    expect(player.playing, isTrue);
    expect(player.position, const Duration(seconds: 24));

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(WatchPage), findsNothing);
    expect(player.mini, isTrue);
    expect(player.audioOnly, isFalse);
    expect(find.byKey(const ValueKey('audio-artwork')), findsNothing);
    expect(backend.playing, isTrue);
  });

  testWidgets('独立音轨加载时仍能播放，返回后迟到的音轨不覆盖视频', (t) async {
    final backend = await openWithAudio(t);
    final player = t.element(find.byType(WatchPage)).read<Playback>();
    const progress = Duration(seconds: 24);
    await player.seek(progress);
    await t.pumpAndSettle();
    expect(player.position, progress);
    final video = player.controller;

    final audio = Completer<void>();
    backend.nextCreation = audio.future;
    await t.tap(find.byKey(const ValueKey('player-toggle-audio')));
    await t.pump();
    expect(find.byType(ListeningPage), findsOneWidget);
    expect(player.controller, same(video));
    expect(player.ready, isTrue);
    expect(player.playing, isTrue);
    expect(player.position, progress);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(player.ready, isTrue);
    expect(player.position, progress);

    audio.complete();
    await t.pumpAndSettle();
    expect(player.controller, same(video));
    expect(player.audioOnly, isFalse);
    expect(player.playing, isTrue);
    expect(player.position, progress);
  });

  testWidgets('独立音轨接管时读取最新进度并保留暂停状态', (t) async {
    final backend = await openWithAudio(t);
    final player = t.element(find.byType(WatchPage)).read<Playback>();
    final video = player.controller;
    final audio = Completer<void>();
    backend.nextCreation = audio.future;
    await t.tap(find.byKey(const ValueKey('player-toggle-audio')));
    await t.pump();
    expect(player.controller, same(video));
    await player.setPlaying(false);
    await player.seek(const Duration(seconds: 47));
    audio.complete();
    await t.pumpAndSettle();
    expect(player.controller, isNot(same(video)));
    expect(player.line, Playable.audioSource);
    expect(player.position, const Duration(seconds: 47));
    expect(player.playing, isFalse);
    expect(player.wantsPlayback, isFalse);
  });

  testWidgets('独立音轨初始化失败后沿用原视频声音并可立即返回', (t) async {
    final backend = await openWithAudio(t);
    final player = t.element(find.byType(WatchPage)).read<Playback>();
    final video = player.controller;
    backend.failedStarts = backend.created + 1;

    await _enterListening(t);
    expect(player.controller, same(video));
    expect(player.line, isNot(Playable.audioSource));
    expect(player.audioOnly, isTrue);
    expect(player.ready, isTrue);
    expect(player.playing, isTrue);
    expect(player.error, isNull);
    expect(player.canReturnToVideo, isTrue);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(find.byType(WatchPage), findsOneWidget);
    expect(player.line, isNot(Playable.audioSource));
    expect(player.audioOnly, isFalse);
    expect(player.ready, isTrue);
    expect(player.playing, isTrue);
    expect(player.controller, same(video));
  });

  testWidgets('全屏听视频返回先恢复全屏视频，再退出全屏', (t) async {
    await mountApp(t);
    await _open(t, '片段 1');
    await t.tap(find.byTooltip('全屏'));
    await t.pumpAndSettle();
    expect(find.text('简介'), findsNothing);

    await _enterListening(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(ListeningPage), findsNothing);
    expect(find.text('简介'), findsNothing);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('简介'), findsOneWidget);
  });
}
