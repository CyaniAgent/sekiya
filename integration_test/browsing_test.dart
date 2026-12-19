import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/library.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/main.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/discovery.dart';
import 'package:sekiya/ui/timeline.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('游客动态、发现、搜索与分栏设置', (tester) async {
    SharedPreferences.setMockInitialValues({
      'preferences': '{"theme":1,"dynamicColor":false,"autoplay":false,"hideBars":false}',
    });
    final store = await SharedPreferences.getInstance();
    final shot = GlobalKey();
    final app = Sekiya(store: store, client: newClient(), restore: false);
    const phone = Size(390, 840);
    const wide = Size(1152, 720);
    const folder = String.fromEnvironment('SEKIYA_PREVIEW_DIR');
    Future<void> resize(Size size) async {
      await tester.pumpWidget(
        Center(
          child: FittedBox(
            fit: BoxFit.contain,
            child: RepaintBoundary(
              key: shot,
              child: SizedBox.fromSize(
                size: size,
                child: MediaQuery(
                  data: MediaQueryData(size: size, devicePixelRatio: 1),
                  child: app,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 520));
    }

    Future<void> until(Finder f) async {
      final start = DateTime.now();
      while (f.evaluate().isEmpty && DateTime.now().difference(start).inSeconds < 30) {
        await tester.pump(const Duration(milliseconds: 120));
      }
      expect(f, findsWidgets);
    }

    Future<void> tap(Finder f) async {
      await until(f);
      await tester.tap(f.first);
      await tester.pump(const Duration(milliseconds: 600));
    }

    Future<void> capture(String name) async {
      if (folder.isEmpty) return;
      for (int i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 180));
      }
      final boundary = shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage();
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await File('$folder/$name.png').writeAsBytes(data!.buffer.asUint8List());
      debugPrint('画面 $name 已保存');
    }

    await resize(phone);
    await until(find.byType(VideoTile));
    await tap(find.text('动态'));
    await until(find.byType(TimelineTile));
    await capture('timeline');
    final post = find.byWidgetPredicate(
      (w) => w is TimelineTile && w.item.kind == Kind.post && !w.item.sensitive,
    );
    for (var i = 0; i < 8 && post.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(TimelineTile).last, const Offset(0, -340));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(post, findsWidgets);
    final body = find.descendant(of: post.first, matching: find.byType(InkWell)).first;
    await tester.ensureVisible(body);
    await tester.pump(const Duration(milliseconds: 460));
    await tester.tapAt(tester.getTopLeft(body) + const Offset(8, 8));
    await tester.pump(const Duration(milliseconds: 600));
    await resize(wide);
    await until(find.textContaining('评论'));
    await capture('post-wide');
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 640));
    await resize(phone);
    await tap(find.text('发现'));
    await until(find.byType(DiscoveryTile));
    await capture('art');
    final art = find.byWidgetPredicate((w) => w is DiscoveryTile && !w.item.sensitive);
    await tap(art);
    await resize(wide);
    await capture('illustration-wide');
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 620));
    await resize(phone);
    await tap(find.text('频道'));
    await until(find.byType(DiscoveryTile));
    await capture('channels');
    await tap(find.text('素材库'));
    await until(find.byType(DiscoveryTile));
    await capture('media');
    await tap(find.byTooltip('搜索'));
    await until(find.text('静画热门标签'));
    await capture('search');
    await tester.enterText(find.byType(TextField).last, 'OTTO');
    await tester.pump(const Duration(milliseconds: 450));
    await capture('typing');
    await tap(find.byTooltip('搜索'));
    await until(find.byType(VideoTile));
    await capture('results');
    await tap(find.text('动态'));
    await until(find.byType(TimelineTile));
    await tap(find.text('用户'));
    await until(find.byType(EntryRow));
    await capture('users');
    await tap(find.text('频道'));
    await until(find.byType(DiscoveryTile));
    await tap(find.text('素材'));
    await until(find.byType(DiscoveryTile));
    await tap(find.byTooltip('清空'));
    await until(find.text('搜索历史'));
    await capture('search-history');
    await resize(wide);
    await capture('search-wide');
    await resize(phone);
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));
    await tap(find.text('我的'));
    await capture('mine');
    await resize(wide);
    await capture('mine-wide');
    await resize(phone);
    await tap(find.byTooltip('设置'));
    await capture('settings');
    await tap(find.text('账号管理'));
    await tap(find.text('登录 otoo.live'));
    await capture('live-login');
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 600));
    await resize(wide);
    await tap(find.text('播放'));
    await until(find.text('自动播放'));
    tester.element(find.text('自动播放')).read<Preferences>().select(Choice.theme, 2);
    await tester.pump(const Duration(milliseconds: 600));
    await capture('settings-wide');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
