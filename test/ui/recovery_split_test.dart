import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/split.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

void main() {
  const clip = Entry(kind: Kind.video, id: '9', title: '测试');
  testWidgets('中断时保留进度、静音和倍速，优先视频备线；暂停和关闭后不重播', (tester) async {
    final platform = await mountApp(
      tester,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/video/9') {
            return response({
              ...video(9),
              'video_url_overseas': 'https://example.org/alt.mp4',
              'audio_url': 'https://example.org/sound.m4a',
            });
          }
          if (r.url.path.startsWith('/api/danmaku/')) return response([]);
          return response({
            'video_list': [video(9)],
          });
        },
      ),
    );
    final p = tester.element(find.byType(Shell)).read<Playback>();
    await p.start(clip);
    await p.seek(const Duration(seconds: 41));
    await p.setRate(1.5);
    await p.volume(0);
    platform.events[1]!.addError(PlatformException(code: 'network', message: '断线'));
    await tester.pump();
    expect(p.loading, isTrue);
    expect(p.error, isNull);
    await tester.pump(const Duration(seconds: 1));
    expect(p.line, '海外线路');
    expect(p.position.inSeconds, 41);
    expect(p.rate, 1.5);
    expect(p.controller!.value.volume, 0);
    expect(p.playing, isTrue);
    await p.toggle();
    await tester.pump(const Duration(seconds: 35));
    expect(platform.created, 2);
    expect(p.playing, isFalse);
    await p.toggle();
    platform.events[2]!.addError(PlatformException(code: 'network', message: '断线'));
    await tester.pump();
    p.stop();
    await tester.pump(const Duration(seconds: 12));
    expect(p.item, isNull);
    expect(platform.created, 2);
  });

  testWidgets('无进度自动续播，反复失败有上限，手动重试从可信位置继续', (tester) async {
    final platform = await mountApp(tester);
    final p = tester.element(find.byType(Shell)).read<Playback>();
    await p.start(clip);
    await p.seek(const Duration(seconds: 16));
    platform.failedStarts = 4;
    await tester.pump(const Duration(seconds: 15));
    expect(p.loading, isTrue);
    for (final delay in [1, 2, 4, 15]) {
      await tester.pump(Duration(seconds: delay));
    }
    expect(p.error, isNotNull);
    expect(p.loading, isFalse);
    expect(platform.created, 4);
    await p.start(clip, refresh: true);
    expect(p.position.inSeconds, 16);
    expect(p.playing, isTrue);
    p.stop();
  });

  for (final scroll in [true, false]) {
    testWidgets('分栏仅把手可调，分隔线宽一像素，支持双击复位（滚动：$scroll）', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = Preferences(await SharedPreferences.getInstance(), tv: false);
      addTearDown(prefs.dispose);
      const left = ValueKey('left'), right = ValueKey('right');
      const view = SplitView(
        ratio: Choice.watchSplit,
        minLeft: 150,
        minRight: 150,
        left: SizedBox(key: left, height: 240),
        right: SizedBox(key: right, height: 310),
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: prefs,
          child: MaterialApp(
            home: Scaffold(body: scroll ? const SingleChildScrollView(child: view) : view),
          ),
        ),
      );
      final grip = find.byKey(const ValueKey(Choice.watchSplit));
      final a = tester.getRect(find.byKey(left)), b = tester.getRect(find.byKey(right));
      expect(b.left - a.right, closeTo(1, .01));
      final center = tester.getCenter(grip);
      expect(center.dy, closeTo(scroll ? 155 : 300, .01));
      expect(tester.getSize(grip).height, 42);
      expect(find.descendant(of: grip, matching: find.byType(Tooltip)), findsNothing);
      for (final delta in [const Offset(0, -35), const Offset(0, 28), const Offset(-7, 0)]) {
        await tester.dragFrom(center + delta, const Offset(-100, 0));
        await tester.pump();
        expect(prefs.value(Choice.watchSplit), Choice.watchSplit.initial);
      }
      final line = find.byKey(const ValueKey((Choice.watchSplit, 'line')));
      expect(line, findsNothing);
      prefs.toggle(Option.splitLine, true);
      await tester.pumpAndSettle();
      expect(line, findsOneWidget);
      prefs.toggle(Option.splitLine, false);
      await tester.pumpAndSettle();
      expect(line, findsNothing);
      expect(tester.getCenter(grip), center);
      await tester.drag(grip, const Offset(-100, 0));
      await tester.pumpAndSettle();
      expect(prefs.value(Choice.watchSplit), lessThan(Choice.watchSplit.initial));
      await tester.tap(grip);
      await tester.pump(const Duration(milliseconds: 75));
      await tester.tap(grip);
      await tester.pumpAndSettle();
      expect(prefs.value(Choice.watchSplit), Choice.watchSplit.initial);
    });
  }
}
