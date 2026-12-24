import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/composer.dart';
import 'package:sekiya/ui/gallery.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/saved_images.dart';
import 'package:sekiya/ui/search.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

void main() {
  BuildContext root(WidgetTester t) => t.element(find.byType(Shell, skipOffstage: false));

  testWidgets('热门周月季向服务端请求各自的时间窗口', (t) async {
    final periods = <String?>[];
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path.endsWith('/popular')) periods.add(r.url.queryParameters['time_limit']);
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    await t.tap(find.text(root(t).l10n.popular));
    await t.pumpAndSettle();
    final homeBar = t.widget<TabBar>(find.widgetWithText(TabBar, root(t).l10n.popular));
    final periodBar = t.widget<TabBar>(find.widgetWithText(TabBar, root(t).l10n.popularWeek));
    expect(periodBar.isScrollable, homeBar.isScrollable);
    expect(periodBar.tabAlignment, homeBar.tabAlignment);
    expect(periodBar.labelPadding, homeBar.labelPadding);
    expect(periodBar.indicatorSize, homeBar.indicatorSize);
    for (final label in ['本月', '本季']) {
      await t.tap(find.text(label));
      await t.pumpAndSettle();
    }
    expect(periods, containsAllInOrder(['7', '30', '90']));
  });

  testWidgets('聚合搜索预览多类结果，改关键词后不显示迟到结果', (t) async {
    final old = Completer<http.Response>();
    final searches = <String>{};
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          if (r.url.path.endsWith('/search')) {
            final term = r.url.queryParameters['search_term'];
            if (term == '旧词' && r.url.path.startsWith('/api/video/')) return old.future;
            if (term == '新词') {
              searches.add(r.url.path);
              if (r.url.path.startsWith('/api/posts/')) {
                return response({
                  'post_list': [
                    {'bid': 18, 'title': '搜索动态', 'content': '内容'},
                  ],
                });
              }
              if (r.url.path.startsWith('/api/video/')) {
                return response({
                  'video_list': [
                    {...video(2), 'title': '搜索视频'},
                  ],
                });
              }
            }
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    unawaited(openPage<void>(root(t), const SearchPage()));
    await t.pumpAndSettle();
    final field = find.byType(TextField);
    for (final value in ['旧词', '新词']) {
      await t.enterText(field, value);
      await t.pumpAndSettle();
      await t.tap(find.text('聚合搜索'));
      await t.pumpAndSettle();
    }
    old.complete(
      response({
        'video_list': [
          {...video(4), 'title': '迟到的视频'},
        ],
      }),
    );
    await t.pumpAndSettle();
    expect(searches.any((path) => path.startsWith('/api/video/')), isTrue);
    expect(searches.any((path) => path.startsWith('/api/posts/')), isTrue);
    expect(find.text('搜索视频'), findsOneWidget);
    expect(find.text('搜索动态'), findsOneWidget);
    expect(find.text('迟到的视频'), findsNothing);
  });

  testWidgets('用户作品和合集同级，滚动后标签栏吸顶且能切换合集', (t) async {
    final requests = <Uri>[];
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          requests.add(r.url);
          return response(switch (r.url.path) {
            '/api/user/42' => {
              'uid': 42,
              'username': '合集作者',
              'intro': '作者资料和简介',
              'video_num': 24,
              'blog_num': 1,
              'seiga_num': 0,
              'media_num': 0,
            },
            '/api/video/user/42' => {
              'video_list': [for (var i = 1; i <= 24; i++) video(i)],
            },
            '/api/blog/users/42/blogs' => {
              'blog_list': [
                {'bid': 33, 'title': '作者的动态', 'uid': 42},
              ],
            },
            '/api/collection/videos/collections' => {
              'collection_list': ['视频专题'],
            },
            '/api/collection/blogs/collections' => {
              'collection_list': ['动态专题'],
            },
            '/api/collection/videos/collections/items' => {
              'video_list': [video(3)],
            },
            '/api/collection/blogs/collections/items' => {
              'blog_list': [
                {'bid': 12, 'title': '专题正文', 'uid': 42},
              ],
            },
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      ),
    );
    unawaited(openPage<void>(root(t), const MemberPage(Member(uid: '42', name: '合集作者'))));
    await t.pumpAndSettle();
    final tabs = find.byType(TabBar);
    final tabTop = t.getTopLeft(tabs).dy;
    expect(find.text('视频合集'), findsOneWidget);
    expect(find.text('动态合集'), findsOneWidget);
    await t.drag(find.byType(NestedScrollView), const Offset(0, -430));
    await t.pumpAndSettle();
    final pinnedTop = t.getTopLeft(tabs).dy;
    expect(pinnedTop, lessThan(tabTop));
    expect(pinnedTop, closeTo(t.getBottomLeft(find.byType(AppBar)).dy, 1));
    await t.drag(find.byType(NestedScrollView), const Offset(0, -260));
    await t.pumpAndSettle();
    expect(t.getTopLeft(tabs).dy, closeTo(pinnedTop, 1));
    await t.tap(find.text('视频合集'));
    await t.pumpAndSettle();
    expect(t.getTopLeft(tabs).dy, closeTo(pinnedTop, 1));
    expect(find.text('视频专题').hitTestable(), findsOneWidget);
    await t.tap(find.text('视频专题'));
    await t.pumpAndSettle();
    expect(find.text('片段 3'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await t.tap(find.text('动态合集'));
    await t.pumpAndSettle();
    await t.tap(find.text('动态专题'));
    await t.pumpAndSettle();
    expect(find.text('专题正文'), findsOneWidget);
    expect(
      requests.where((r) => r.path.endsWith('/collections/items')).map((r) => r.queryParameters),
      [containsPair('collection', '视频专题'), containsPair('collection', '动态专题')],
    );
  });

  testWidgets('图片收纳从我的冷藏打开，游客可查看本地图片和表情，个人中心保留无痕入口', (t) async {
    await mountApp(t, size: const Size(320, 640));
    final l = root(t).l10n;
    final shelf = root(t).read<Shelf>();
    shelf.toggleImage('https://img.test/art.jpg');
    shelf.toggleImage('https://img.test/sticker.png', sticker: true);
    await t.tap(find.text('我的'));
    await t.pumpAndSettle();
    expect(find.byTooltip(l.privateMode), findsOneWidget);
    expect(find.byTooltip(l.messages), findsNothing);
    expect(find.byTooltip(l.savedImages), findsNothing);
    expect(find.text(l.savedImages), findsNothing);
    await t.tap(find.text(l.favorites));
    await t.pumpAndSettle();
    expect(find.byType(BrowsePage), findsOneWidget);
    await t.tap(find.byTooltip(l.savedImages));
    await t.pumpAndSettle();
    expect(find.byType(SavedImagesPage), findsOneWidget);
    expect(t.widget<Photo>(find.byType(Photo)).url, 'https://img.test/art.jpg');
    await t.tap(find.widgetWithText(Tab, l.stickers));
    await t.pumpAndSettle();
    expect(t.widget<Photo>(find.byType(Photo)).url, 'https://img.test/sticker.png');
  });

  testWidgets('看图时可收藏并加入表情，原链接可选回且不会跨账号', (t) async {
    await login(t, (_) async => null);
    const url = 'https://example.org/sticker.png';
    openPhotos(root(t), const [url]);
    await t.pumpAndSettle();
    final l = root(t).l10n;
    await t.tap(find.byTooltip(l.imageActions));
    await t.pumpAndSettle();
    await t.tap(find.text(l.saveImage));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(l.imageActions));
    await t.pumpAndSettle();
    await t.tap(find.text(l.saveSticker));
    await t.pumpAndSettle();
    final shelf = root(t).read<Shelf>();
    expect(shelf.imageLinks(), [url]);
    expect(shelf.imageLinks(stickers: true), [url]);
    expect(shelf.toggleImage('$url?token=temporary'), isFalse);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    writeComment(root(t), const Entry(kind: Kind.video, id: '1', title: '视频'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip(l.stickers));
    await t.pumpAndSettle();
    final sticker = find.descendant(of: find.byType(StickerPicker), matching: find.byType(Photo));
    await t.tap(sticker);
    await t.pumpAndSettle();
    await t.tap(sticker);
    await t.pumpAndSettle();
    final field = find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField));
    expect(t.widget<TextField>(field).controller!.text, '![]($url)![]($url)');
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(StickerPicker), findsNothing);
    expect(field, findsOneWidget);
    final store = await SharedPreferences.getInstance();
    final restored = Shelf(store, shelf.owner), other = Shelf(store, 'other');
    addTearDown(restored.dispose);
    addTearDown(other.dispose);
    expect(restored.imageLinks(stickers: true), [url]);
    expect(other.imageLinks(stickers: true), isEmpty);
  });
}
