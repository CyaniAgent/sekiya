import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/search.dart';

import '../support.dart';

void main() {
  testWidgets('视频逐层返回保留评论、播放进度、音量和速度，中间经过搜索页也不串页', (t) async {
    final platform = await mountApp(t);
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    BuildContext here() => t.element(find.byType(WatchPage));
    Playback current() => here().read<Playback>();
    Future<void> back() async {
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(platform.events, hasLength(1));
      expect(find.byTooltip('关闭小窗'), findsNothing);
    }

    final first = current();
    first.prefs.toggle(Option.resume, false);
    await first.toggle();
    await first.seek(const Duration(milliseconds: 17250));
    await first.volume(.4);
    await first.setRate(1.5);
    await t.tap(find.text('评论').first);
    await t.pumpAndSettle();
    unawaited(watch(here(), const Entry(kind: Kind.video, id: '2', title: '片段 2')));
    await t.pumpAndSettle();
    final second = current();
    expect(first.controller, isNull);
    expect(second.item!.id, '2');
    expect(second.playing, isTrue);
    expect(platform.events, hasLength(1));
    await second.seek(const Duration(seconds: 42));
    unawaited(openPage<void>(here(), const SearchPage()));
    await t.pumpAndSettle();
    expect(second.playing, isFalse);
    unawaited(
      watch(
        t.element(find.byType(SearchPage)),
        const Entry(kind: Kind.video, id: '3', title: '片段 3'),
      ),
    );
    await t.pumpAndSettle();
    expect(current().item!.id, '3');
    expect(second.controller, isNull);
    expect(platform.events, hasLength(1));
    await current().seek(const Duration(seconds: 75));
    await back();
    expect(find.byType(SearchPage), findsOneWidget);
    await back();
    expect(current(), same(second));
    expect(current().item!.id, '2');
    expect(second.position, const Duration(seconds: 42));
    expect(second.playing, isFalse);
    await back();
    expect(current(), same(first));
    expect(first.item!.id, '1');
    expect(first.playing, isFalse);
    expect(first.rate, 1.5);
    expect(first.controller!.value.volume, closeTo(.4, .001));
    expect(first.position, const Duration(milliseconds: 17250));
    expect(DefaultTabController.of(t.element(find.byType(TabBar).first)).index, 1);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(platform.events, isEmpty);
    expect(platform.disposed, platform.created);
  });

  testWidgets('从相关推荐进入后退回原片，子页不进入小窗', (t) async {
    final platform = await mountApp(t, size: const Size(1200, 920));
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    final another = find.text('片段 2').first;
    await t.ensureVisible(another);
    await t.pumpAndSettle();
    await t.tap(another);
    await t.pumpAndSettle();
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '2');
    expect(platform.events, hasLength(1));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(t.widget<WatchPage>(find.byType(WatchPage)).source!.id, '1');
    expect(find.byTooltip('关闭小窗'), findsNothing);
    expect(platform.playing, isTrue);
  });
}
