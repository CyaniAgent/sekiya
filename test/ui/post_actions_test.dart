import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

class _Fixture {
  final writes = <String>[];
  final comments = <String>[];
  final reads = <String>[];
  bool liked = false;
  Completer<void>? hold;

  Future<void> open(
    WidgetTester tester, {
    bool tv = false,
    bool startAtComments = false,
    bool login = true,
    Size? size,
    bool english = false,
  }) async {
    FlutterSecureStorage.setMockInitialValues({});
    await mountApp(
      tester,
      tv: tv,
      size: size,
      values: english ? {'preferences': '{"language":2}'} : {},
      client: fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path == '/api/blog/14/detail') {
            return response({
              'bid': 14,
              'uid': 42,
              'username': '阿月',
              'title': '山谷',
              'content': '长文第一段。' * 180,
              'like_count': liked ? 43 : 42,
              'if_like': liked ? 1 : 0,
              'comment_count': comments.length,
            });
          }
          if (path == '/api/blog/like/14') {
            writes.add(path);
            await hold?.future;
            liked = !liked;
            return response({});
          }
          if (path == '/api/comment/blogs/14') {
            if (r.method == 'POST') {
              final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
              expect(data['parent_bcid'], 0);
              comments.add(data['content'] as String);
              return response({});
            }
            reads.add(r.url.queryParameters['cid_asc']!);
            return response({
              'comment_list': [
                for (final (i, body) in comments.indexed)
                  {'bcid': 24 + i, 'uid': 7, 'username': '用户', 'content': body},
              ],
            });
          }
          return response(switch (path) {
            '/api/auth/login' => {'uid': 7, 'token': 'main'},
            '/api/user/7' || '/api/profile' => {'uid': 7, 'username': '用户'},
            '/api/following/status/42' => {'follow_status': 0},
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      ),
    );
    final shell = tester.element(find.byType(Shell));
    if (login) {
      await shell.read<Accounts>().login(Site.main, '7', 'test', remember: false);
      await tester.pumpAndSettle();
    }
    openPage<void>(
      shell,
      PostPage(
        const Entry(kind: Kind.post, id: '14', title: '摘要'),
        showComments: startAtComments,
      ),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester t, Finder finder) async {
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('长动态和评论共用固定操作栏，发送后更新评论列表，保留点赞和排序', (t) async {
    final fixture = _Fixture()..hold = Completer<void>();
    await fixture.open(t);
    final bar = find.byType(BottomAppBar);
    final top = t.getTopLeft(bar);
    expect(find.byType(NavigationBar), findsNothing);
    expect(find.widgetWithText(Tab, '评论 0'), findsOneWidget);
    await t.drag(find.byType(ListView).first, const Offset(0, -430));
    await t.pumpAndSettle();
    expect(t.getTopLeft(bar), top);
    final like = find.byIcon(Icons.thumb_up_outlined);
    await t.tap(like);
    await t.pump();
    await t.tap(like);
    await t.pump();
    expect(fixture.writes, ['/api/blog/like/14']);
    fixture.hold!.complete();
    await t.pumpAndSettle();
    expect(find.text('43'), findsOneWidget);
    await tap(t, find.text('发表评论'));
    await t.enterText(find.byType(TextField), '来自正文');
    await t.pump();
    await tap(t, find.text('发送'));
    expect(fixture.comments, ['来自正文']);
    expect(find.text('来自正文', findRichText: true), findsWidgets);
    expect(find.widgetWithText(Tab, '评论 1'), findsOneWidget);
    expect(find.text('发表评论'), findsOneWidget);
    expect(t.getTopLeft(bar), top);
    await tap(t, find.text('最新优先'));
    await tap(t, find.text('发表评论'));
    await t.enterText(find.byType(TextField), '来自评论');
    await t.pump();
    await tap(t, find.text('发送'));
    expect(find.text('来自评论', findRichText: true), findsWidgets);
    expect(fixture.reads.last, '1');
    await t.fling(find.byType(TabBarView), const Offset(330, 0), 800);
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.thumb_up_rounded), findsOneWidget);
    await tap(t, find.byTooltip('更多操作'));
    expect(find.text('复制正文'), findsOneWidget);
    expect(find.text('举报'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, find.byIcon(Icons.share_outlined));
    expect(find.text('复制链接'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('动态评论直达，小屏大字和手势区留白，登录后不自动点赞', (t) async {
    final fixture = _Fixture();
    await fixture.open(
      t,
      login: false,
      english: true,
      startAtComments: true,
      size: const Size(320, 650),
    );
    final accounts = t.element(find.byType(PostPage)).read<Accounts>();
    t.view.padding = const FakeViewPadding(bottom: 32);
    t.platformDispatcher.textScaleFactorTestValue = 1.65;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpAndSettle();
    final share = find.byIcon(Icons.share_outlined);
    expect(t.getBottomLeft(share).dy, lessThanOrEqualTo(650 - 32));
    await tap(t, find.byIcon(Icons.thumb_up_outlined));
    expect(find.byType(TextField), findsWidgets);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    fixture.liked = true;
    await accounts.login(Site.main, '7', 'test', remember: false);
    await t.pumpAndSettle();
    expect(fixture.writes, isEmpty);
    expect(find.byIcon(Icons.thumb_up_rounded), findsOneWidget);
    expect(find.text('All comments'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('TV 双栏只有一个评论入口，键盘可进入编辑器，取消不发出评论', (t) async {
    final fixture = _Fixture();
    await fixture.open(t, tv: true);
    expect(find.byType(BottomAppBar), findsOneWidget);
    expect(find.text('全部评论'), findsOneWidget);
    final prompt = find.text('发表评论');
    expect(prompt, findsOneWidget);
    Focus.of(t.element(prompt)).requestFocus();
    await t.pump();
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    await tap(t, find.byTooltip('关闭'));
    expect(fixture.comments, isEmpty);
    expect(t.takeException(), isNull);
  });
}
