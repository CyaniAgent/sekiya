import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/feeds.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/skeleton.dart';
import 'package:sekiya/ui/video_cover.dart';

import '../support.dart';

void main() {
  for (final (size, row, scale, tv) in [
    (const Size(390, 844), false, 1.0, false),
    (const Size(820, 710), true, 1.0, false),
    (const Size(320, 700), true, 2.0, false),
    (const Size(1280, 720), false, 1.0, true),
  ]) {
    testWidgets('骨架与实际封面、卡片同位 $size 横排=$row 字号=$scale 电视=$tv', (t) async {
      final gate = Completer<void>();
      var slow = false;
      await mountApp(
        t,
        size: size,
        tv: tv,
        client: fakeApi(
          handler: (r) async {
            if (slow) await gate.future;
            return response({'video_list': List.generate(12, (i) => video(i + 1))});
          },
        ),
      );
      final shell = t.element(find.byType(Shell));
      final prefs = shell.read<Preferences>();
      prefs.select(Choice.cardRatio, tv ? 1 : 2);
      prefs.select(Choice.titleLines, 3);
      prefs.toggle(Option.homeList, row);
      prefs.toggle(Option.showAuthor, !row);
      prefs.toggle(Option.overlayStats, !row);
      prefs.select(Choice.motionStyle, 2);
      t.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await t.pumpAndSettle();
      slow = true;
      unawaited(openPage<void>(shell, const Scaffold(body: FeedView(Feed.latest))));
      await t.pumpAndSettle();
      final loading = find.byType(FeedSkeleton);
      expect(loading, findsOneWidget);
      final cards = find.byType(VideoCardLayout);
      final first = t.widget<VideoCardLayout>(cards.first);
      expect(first.horizontal, row && scale == 1);
      expect(first.author != null, !row);
      expect(first.counts != null, row);
      final cover = find.byKey(const ValueKey('skeleton-video-cover'));
      final covers = [t.getRect(cover.first), t.getRect(cover.at(1))];
      final bounds = t.getRect(cards.first);
      final pulse = t
          .widget<FadeTransition>(
            find.descendant(of: loading, matching: find.byType(FadeTransition)).first,
          )
          .opacity;
      final value = pulse.value;
      await t.pump(const Duration(milliseconds: 380));
      expect(pulse.value, value);
      gate.complete();
      await t.pumpAndSettle();
      expect(loading, findsNothing);
      expect(t.getRect(cards.first), bounds);
      final realCover = find.byType(VideoCover);
      expect(t.getRect(realCover.first), covers.first);
      expect(t.getRect(realCover.at(1)), covers.last);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('私信、楼中楼、收藏动态和文件使用对应的占位', (t) async {
    await mountApp(t, size: const Size(330, 720));
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    prefs.select(Choice.motionStyle, 2);
    prefs.toggle(Option.privateMode, true);
    final current = ValueNotifier<FeedSkeleton>(const FeedSkeleton(Feed.inbox));
    addTearDown(current.dispose);
    unawaited(
      openPage<void>(
        shell,
        Scaffold(
          body: ValueListenableBuilder(valueListenable: current, builder: (_, value, _) => value),
        ),
      ),
    );
    await t.pumpAndSettle();
    final avatar = find.byKey(const ValueKey('skeleton-avatar'));
    expect(t.getSize(avatar.first).width, 46);
    current.value = const FeedSkeleton(Feed.comments, thread: true);
    await t.pumpAndSettle();
    expect(t.getSize(avatar.first).width, 30);
    current.value = const FeedSkeleton(Feed.favoritePosts);
    await t.pumpAndSettle();
    expect(t.getSize(avatar.first).width, 40);
    current.value = const FeedSkeleton(Feed.media);
    await t.pumpAndSettle();
    final size = t.getSize(find.byKey(const ValueKey('skeleton-directory-cover')).first);
    expect(size.width, size.height);
    expect(size.width, lessThanOrEqualTo(76));
    for (final page in const [
      FeedSkeleton(Feed.images),
      FeedSkeleton.works(Feed.myPosts),
      FeedSkeleton.editor(video: true),
      FeedSkeleton.media(cover: true),
    ]) {
      current.value = page;
      await t.pumpAndSettle();
      expect(avatar, findsNothing);
      expect(t.takeException(), isNull);
    }
  });
}
