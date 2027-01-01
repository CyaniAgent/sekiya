import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/feed_model.dart';
import 'package:sekiya/ui/feed_prediction.dart';

import '../support.dart';

class _Pages extends Library {
  _Pages() : super(fakeApi());

  final requests = <OttohubCancellationToken>[];
  final offsets = <int>[];
  Completer<void>? wait;
  bool fail = false;

  @override
  Future<PageData> load(
    Query query,
    int offset,
    OttohubCancellationToken token, {
    int parent = 0,
    bool? ascending,
  }) async {
    offsets.add(offset);
    requests.add(token);
    final id = requests.length.toString();
    if (wait != null) await wait!.future;
    if (fail) throw Exception('offline');
    return PageData(
      [Entry(kind: Kind.video, id: id, title: id)],
      next: offset + 1,
      more: true,
    );
  }
}

void main() {
  test('快滑提前、慢滑推迟，停顿、回滚和停止清除速度，快跳有上限', () {
    final prediction = FeedPrediction();
    PageDemand move(int ms, double delta, {double remaining = 1500, double viewport = 800}) =>
        prediction.update(
          now: Duration(milliseconds: ms),
          delta: delta,
          remaining: remaining,
          viewport: viewport,
          leadTime: const Duration(milliseconds: 550),
        );
    expect(move(0, 2), PageDemand.none);
    expect(move(16, 4), PageDemand.none);
    expect(move(32, 80), PageDemand.preload);
    expect(move(48, 80, remaining: 2400), PageDemand.none);
    expect(move(300, 1), PageDemand.none);
    expect(move(316, 80), PageDemand.preload);
    expect(move(332, -1, remaining: 20), PageDemand.none);
    expect(move(348, 1), PageDemand.none);
    expect(move(364, 80), PageDemand.preload);
    prediction.reset();
    expect(move(380, 2), PageDemand.none);
    expect(move(400, 0, remaining: 0), PageDemand.none);
    expect(move(416, 1000), PageDemand.preload);
    expect(move(432, 12, remaining: 450), PageDemand.next);
    expect(move(448, 1, viewport: 0), PageDemand.none);
  });

  test('视口变大会更早准备下一页，直接到底只请求正式页', () {
    PageDemand move(double height, double remaining) => FeedPrediction().update(
      now: Duration.zero,
      delta: 3,
      viewport: height,
      remaining: remaining,
      leadTime: const Duration(milliseconds: 550),
    );
    expect(move(600, 600), PageDemand.none);
    expect(move(900, 600), PageDemand.preload);
    expect(move(320, 0), PageDemand.next);
  });

  test('慢请求延长预取提前量，接近页尾时仍直接翻页', () {
    PageDemand predict(Duration leadTime, {double remaining = 1600}) {
      final prediction = FeedPrediction();
      prediction.update(
        now: Duration.zero,
        delta: 4,
        remaining: remaining,
        viewport: 800,
        leadTime: leadTime,
      );
      return prediction.update(
        now: const Duration(milliseconds: 16),
        delta: 48,
        remaining: remaining,
        viewport: 800,
        leadTime: leadTime,
      );
    }

    expect(predict(const Duration(milliseconds: 250)), PageDemand.none);
    expect(predict(const Duration(milliseconds: 1200)), PageDemand.preload);
    expect(predict(const Duration(milliseconds: 1200), remaining: 400), PageDemand.next);
  });

  Future<FeedModel> ready(
    _Pages pages, [
    Feed feed = Feed.latest,
    Duration Function()? time,
  ]) async {
    final model = FeedModel(pages, (feed: feed, argument: ''), elapsed: time);
    addTearDown(model.dispose);
    await model.refresh();
    return model;
  }

  test('继续下滑可换掉过期预取，翻页复用新的结果', () async {
    var now = Duration.zero;
    final pages = _Pages();
    final model = await ready(pages, Feed.latest, () => now);
    model.preload();
    now += const Duration(seconds: 29);
    model.preload();
    expect(pages.offsets, [0, 1]);
    now += const Duration(seconds: 1);
    model.preload();
    expect(pages.requests[1].isCancelled, isTrue);
    await model.next();
    expect(pages.offsets, [0, 1, 1]);
    expect(model.items.map((e) => e.id), ['1', '3']);
  });

  test('分页耗时由实际请求更新，取消的慢请求不影响提前量', () async {
    var now = Duration.zero;
    final pages = _Pages();
    final model = await ready(pages, Feed.latest, () => now);
    final initial = model.preloadLeadTime;
    final slow = pages.wait = Completer<void>();
    model.preload();
    now += const Duration(seconds: 10);
    model.cancelPreload();
    slow.complete();
    await pumpEventQueue();
    expect(model.preloadLeadTime, initial);
    final page = pages.wait = Completer<void>();
    model.preload();
    now += const Duration(seconds: 1);
    page.complete();
    await model.next();
    expect(model.preloadLeadTime, greaterThan(initial));
    expect(model.preloadLeadTime, lessThan(const Duration(seconds: 1)));
  });

  test('个人列表、搜索、评论、无痕均不发出预取', () async {
    for (final feed in [
      ...Feed.messages,
      ...Feed.search,
      Feed.comments,
      Feed.following,
      Feed.chat,
      Feed.favorites,
    ]) {
      final pages = _Pages();
      final model = await ready(pages, feed);
      model.preload();
      expect(pages.offsets, [0], reason: feed.name);
    }
    final pages = _Pages()..setSession(7, private: true);
    final model = await ready(pages);
    model.preload();
    expect(pages.offsets, [0]);
    await model.next();
    expect(pages.offsets, [0, 1]);
  });

  test('提前加载失败静默，反复滚动不重试，到达页尾后再请求一次', () async {
    final pages = _Pages();
    final model = await ready(pages);
    pages.fail = true;
    model.preload();
    await pumpEventQueue();
    model.preload();
    expect(model.error, isNull);
    expect(model.busy, isFalse);
    expect(pages.offsets, [0, 1]);
    pages.fail = false;
    await model.next();
    expect(pages.offsets, [0, 1, 1]);
    expect(model.items.map((e) => e.id), ['1', '3']);
  });

  test('切号或进入无痕后不复用旧结果，刷新取消未使用请求', () async {
    final pages = _Pages()..setSession(1, private: false);
    final model = await ready(pages, Feed.recommended);
    model.preload();
    pages.setSession(2, private: false);
    await model.next();
    expect(pages.requests[1].isCancelled, isTrue);
    model.preload();
    pages.setSession(2, private: true);
    await model.next();
    expect(pages.requests[3].isCancelled, isTrue);
    expect(model.items.map((e) => e.id), ['1', '3', '5']);
    pages.setSession(2, private: false);
    model.preload();
    await model.refresh();
    expect(pages.requests[5].isCancelled, isTrue);
    expect(pages.offsets, [0, 1, 1, 2, 2, 3, 0]);
  });

  test('翻页正在等待预取时会话改变，晚到结果不会追加', () async {
    final pages = _Pages();
    final model = await ready(pages);
    final pending = pages.wait = Completer<void>();
    model.preload();
    final next = model.next();
    pages.setSession(4, private: false);
    pending.complete();
    await next;
    expect(model.items.single.id, '1');
    expect(model.busy, isFalse);
    await model.next();
    expect(model.items.last.id, '3');
  });
}
