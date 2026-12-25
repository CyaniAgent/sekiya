import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/feed_model.dart';
import 'package:sekiya/ui/feeds.dart';
import 'package:sekiya/ui/motion.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

class _Library extends Library {
  _Library() : super(fakeApi());
  final requests = <OttohubCancellationToken>[];

  @override
  Future<PageData> load(
    Query query,
    int offset,
    OttohubCancellationToken token, {
    int parent = 0,
    bool? ascending,
  }) async {
    requests.add(token);
    return PageData(
      List.generate(48, (i) => Entry(kind: Kind.video, id: '${offset + i}', title: '视频 $i')),
      next: offset + 48,
      more: true,
    );
  }
}

Future<({ScrollPosition position, _Library library, FeedModel model, BuildContext context})> _open(
  WidgetTester t, {
  bool tv = false,
}) async {
  await mountApp(t, tv: tv);
  final shell = t.element(find.byType(Shell));
  final library = _Library();
  final model = FeedModel(library, (feed: Feed.latest, argument: ''));
  addTearDown(model.dispose);
  await model.refresh();
  unawaited(
    openPage<void>(
      shell,
      Scaffold(
        body: DefaultTabController(
          length: 2,
          child: TouchTabPages(
            children: [
              ChangeNotifierProvider.value(value: model, child: const FeedList()),
              const SizedBox(),
            ],
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  final list = find.byType(FeedList);
  final scroll = find.descendant(of: list, matching: find.byType(Scrollable)).first;
  return (
    position: t.state<ScrollableState>(scroll).position,
    library: library,
    model: model,
    context: t.element(list),
  );
}

void main() {
  for (final tv in [false, true]) {
    testWidgets('手机/电视快速滚动只准备一页，接近末尾后复用 TV=$tv', (t) async {
      final (:position, :library, :model, :context) = await _open(t, tv: tv);
      expect(context.read<Preferences>().on(Option.preloadPage), isTrue);
      final end = position.maxScrollExtent;
      expect(end, greaterThan(900));
      position.jumpTo(end - 680);
      await t.pumpAndSettle();
      expect(library.requests, hasLength(2));
      expect(model.busy, isFalse);
      expect(model.items, hasLength(48));
      position.jumpTo(end - 620);
      await t.pumpAndSettle();
      position.jumpTo(end - 200);
      await t.pumpAndSettle();
      expect(model.items, hasLength(96));
      expect(library.requests, hasLength(2));
    });
  }

  testWidgets('顶部回弹不取数据，一次越过底部仍正常翻页', (t) async {
    final (:position, :library, :model, context: _) = await _open(t);
    position.jumpTo(-40);
    await t.pumpAndSettle();
    expect(library.requests, hasLength(1));
    position.jumpTo(position.maxScrollExtent + 40);
    await t.pumpAndSettle();
    expect(model.items, hasLength(96));
    expect(library.requests, hasLength(2));
  });

  for (final option in [Option.preloadPage, Option.privateMode]) {
    testWidgets('修改 $option 立即丢弃预备页，不影响到底正常翻页', (t) async {
      final (:position, :library, :model, :context) = await _open(t);
      final end = position.maxScrollExtent;
      position.jumpTo(end - 700);
      await t.pumpAndSettle();
      expect(library.requests, hasLength(2));
      final request = library.requests.last;
      context.read<Preferences>().toggle(option, option == Option.privateMode);
      await t.pumpAndSettle();
      expect(request.isCancelled, isTrue);
      position.jumpTo(end - 580);
      await t.pumpAndSettle();
      expect(library.requests, hasLength(2));
      position.jumpTo(end);
      await t.pumpAndSettle();
      expect(library.requests, hasLength(3));
      expect(model.items, hasLength(96));
    });
  }

  testWidgets('保活列表离开标签、路由和前台时不继续预取，返回后保留滚动位置', (t) async {
    final (:position, :library, :model, :context) = await _open(t);
    final tabs = DefaultTabController.of(context);
    final offset = position.maxScrollExtent - 620;
    Future<OttohubCancellationToken> predict() async {
      position.jumpTo(0);
      await t.pumpAndSettle();
      final count = library.requests.length;
      position.jumpTo(offset);
      await t.pumpAndSettle();
      expect(library.requests, hasLength(count + 1));
      expect(model.items, hasLength(48));
      return library.requests.last;
    }

    final tab = await predict();
    tabs.animateTo(1);
    await t.pumpAndSettle();
    expect(tab.isCancelled, isTrue);
    tabs.animateTo(0);
    await t.pumpAndSettle();
    expect(position.pixels, offset);
    final route = await predict();
    final navigator = Navigator.of(context);
    unawaited(openPage<void>(context, const Scaffold()));
    await t.pumpAndSettle();
    expect(route.isCancelled, isTrue);
    navigator.pop();
    await t.pumpAndSettle();
    final background = await predict();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    expect(background.isCancelled, isTrue);
    final count = library.requests.length;
    position.jumpTo(offset + 40);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(library.requests, hasLength(count));
  });
}
