import 'dart:async';
import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/ui/comments.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/message_row.dart';
import 'package:sekiya/ui/cards.dart';
import 'package:sekiya/ui/chat_quote.dart';
import 'package:sekiya/ui/gallery.dart';

import '../support.dart';

Future<TestVideo> login(
  WidgetTester tester,
  Future<http.Response?> Function(http.Request) reply, {
  Size? size,
  bool tv = false,
}) async {
  FlutterSecureStorage.setMockInitialValues({});
  final client = fakeApi(
    handler: (r) async {
      final custom = await reply(r);
      if (custom != null) return custom;
      final path = r.url.path;
      if (path.startsWith('/api/danmaku/')) return response([]);
      return response(switch (path) {
        '/api/auth/login' => {'uid': 7, 'token': 'fake'},
        '/api/user/7' || '/api/profile' => {
          'uid': 7,
          'username': '小满',
          'video_num': 0,
          'blog_num': 0,
          'media_num': 0,
          'seiga_num': 0,
        },
        '/api/user/42' => {
          'uid': 42,
          'username': '橘子',
          'intro': '一段很长很长的简介。' * 15,
          'honour': '摄影师, 动画师，摄影师, ,混音',
          'video_num': 0,
          'blog_num': 0,
          'media_num': 0,
          'seiga_num': 0,
        },
        '/api/video/1' => video(1),
        '/api/video/favorite-list' => {
          'video_list': [video(83)],
        },
        _ => {
          'video_list': [video(1)],
        },
      });
    },
  );
  final platform = await mountApp(tester, client: client, size: size, tv: tv);
  await tester
      .element(find.byType(Shell))
      .read<Accounts>()
      .login(Site.main, '7', 'demo', remember: false);
  await tester.pumpAndSettle();
  return platform;
}

Map<String, dynamic> bodyOf(http.Request r) =>
    jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;

void main() {
  testWidgets('多头衔去重，回关后确认取消；收到的消息没有勾，发出后才有单勾或双勾', (tester) async {
    final writes = <Map<String, dynamic>>[];
    final sent = Completer<http.Response>();
    var toggles = 0;
    await login(tester, (r) async {
      switch (r.url.path) {
        case '/api/following/status/42':
          return response({'follow_status': 3});
        case '/api/following/follow/42':
          expect(r.method, 'POST');
          toggles++;
          return response({'follow_status': 4});
        case '/api/im/conversations/42/messages':
          return response({
            'message_list': [
              if (sent.isCompleted)
                {'msg_id': 4, 'sender': 7, 'content': writes.last['message'], 'is_read': true},
              {'msg_id': 3, 'sender': 42, 'content': '今天去拍照吗？', 'is_read': 1},
              {'msg_id': 2, 'sender': 7, 'content': '早上好', 'is_read': 0},
              {'msg_id': 1, 'sender': 7, 'content': '在吗', 'is_read': '1'},
            ],
          });
        case '/api/im/messages':
          writes.add(bodyOf(r));
          if (writes.length == 1) {
            return http.Response('{"status":"error","message":"blocked"}', 403);
          }
          return sent.future;
      }
      return null;
    });
    openMember(tester.element(find.byType(Shell)), '42', '橘子', '');
    await tester.pumpAndSettle();
    for (final title in ['摄影师', '动画师', '混音']) {
      expect(find.text(title), findsOneWidget);
    }
    await tester.tap(find.byTooltip('展开'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byTooltip('收起'), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.tap(find.text('回关'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('互相关注'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(toggles, 1);
    await tester.tap(find.text('私信'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('对方已读'), findsOneWidget);
    expect(find.byTooltip('已发送'), findsOneWidget);
    expect(tester.getCenter(find.text('在吗')).dy, lessThan(tester.getCenter(find.text('早上好')).dy));
    expect(
      tester.getBottomLeft(find.byType(MessageRow).first).dy,
      closeTo(tester.getTopLeft(find.byType(TextField)).dy - 14, 6),
    );
    expect(find.byTooltip('引用回复'), findsNothing);
    await tester.longPress(find.text('今天去拍照吗？'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('撤回'), findsNothing);
    await tester.tap(find.text('引用回复'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '好呀');
    await tester.pump();
    await tester.tap(find.byTooltip('发送私信'));
    await tester.pumpAndSettle();
    expect(find.text('好呀'), findsOneWidget);
    expect(find.textContaining('未发送'), findsOneWidget);
    expect(find.byTooltip('取消引用'), findsOneWidget);
    await tester.tap(find.byTooltip('发送私信'));
    await tester.pump();
    await tester.tap(find.byTooltip('发送私信'));
    await tester.pump();
    expect(writes.length, 2);
    expect(writes.last['receiver'], 42);
    expect(writes.last['message'], r'> [今天去拍照吗？](message-quote:3)\n\n好呀');
    sent.complete(response({}));
    await tester.pumpAndSettle();
    expect(find.text('好呀', findRichText: true), findsOneWidget);
    await tester.tap(find.widgetWithText(ChatQuotePreview, '今天去拍照吗？'));
    await tester.pumpAndSettle();
    expect(find.text('今天去拍照吗？', findRichText: true).hitTestable(), findsNWidgets(2));
    expect(find.byTooltip('对方已读'), findsNWidgets(2));
    expect(find.byTooltip('取消引用'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('私信引用和正文分开，普通 Markdown 块不变成消息引用', (t) async {
    const reply = r'> [被引用的消息](sekiya-quote:1)\n\n新回复正文';
    const ordinary =
        '> 普通 Markdown 引用\n\n**引用之外的正文**\n\n'
        '```md\n![](https://img.example/not-an-attachment.jpg)\n```';
    await login(
      t,
      (r) async => switch (r.url.path) {
        '/api/im/conversations' => response({
          'user_list': [
            {'uid': 42, 'username': '橘子', 'last_message': reply},
          ],
        }),
        '/api/im/conversations/42/messages' => response({
          'message_list': [
            {'msg_id': 3, 'sender': 42, 'content': reply},
            {'msg_id': 2, 'sender': 42, 'content': ordinary},
            {'msg_id': 1, 'sender': 42, 'content': '被引用的消息'},
          ],
        }),
        _ => null,
      },
    );
    await t.tap(find.byTooltip('消息').first);
    await t.pumpAndSettle();
    final inboxRow = find.widgetWithText(MessageRow, '新回复正文');
    expect(inboxRow, findsOneWidget);
    expect(find.textContaining('sekiya-quote:'), findsNothing);
    await t.tap(find.descendant(of: inboxRow, matching: find.text('新回复正文')));
    await t.pumpAndSettle();

    final preview = find.byType(ChatQuotePreview);
    expect(preview, findsOneWidget);
    expect(t.widget<ChatQuotePreview>(preview).text, '被引用的消息');
    expect(find.text('新回复正文', findRichText: true).hitTestable(), findsOneWidget);
    expect(find.text('普通 Markdown 引用', findRichText: true).hitTestable(), findsOneWidget);
    expect(find.text('引用之外的正文', findRichText: true).hitTestable(), findsOneWidget);
    expect(find.byType(PhotoLink), findsNothing);
    expect(find.textContaining('not-an-attachment.jpg', findRichText: true), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('最近收藏可隐藏，打开自己的主页不出现自我互动操作', (tester) async {
    await login(tester, (r) async => null);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    expect(find.text('最近冷藏'), findsOneWidget);
    expect(find.text('片段 83'), findsOneWidget);
    final prefs = tester.element(find.byType(Shell)).read<Preferences>();
    prefs.toggle(Option.showFavorites, false);
    await tester.pumpAndSettle();
    expect(find.text('片段 83'), findsNothing);
    await tester.tap(find.text('小满'));
    await tester.pumpAndSettle();
    expect(find.byType(MemberPage), findsOneWidget);
    expect(find.text('私信'), findsNothing);
    expect(find.text('关注'), findsNothing);
  });

  testWidgets('评论草稿关闭可恢复，重试仅发送到目标父评论', (tester) async {
    final writes = <Map<String, dynamic>>[];
    await login(tester, (r) async {
      if (r.url.path != '/api/comment/blogs/1') return null;
      if (r.method == 'POST') {
        writes.add(bodyOf(r));
        if (writes.length == 1) return http.Response('{"status":"error"}', 500);
        return response({});
      }
      return response({
        'comment_list': [
          {'bcid': 13, 'username': '收信人', 'uid': 42, 'content': '评论内容', 'honour': '摄影师,作者头衔'},
        ],
      });
    });
    openPage<void>(
      tester.element(find.byType(Shell)),
      const Scaffold(
        body: CommentPanel(Entry(kind: Kind.post, id: '1', title: '图文')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('作者头衔'), findsOneWidget);
    await tester.tap(find.text('回复'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '第一段\n第二段');
    await tester.tap(find.byTooltip('关闭'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('回复'));
    await tester.pumpAndSettle();
    expect(find.text('第一段\n第二段'), findsOneWidget);
    await tester.tap(find.text('发送'));
    await tester.pumpAndSettle();
    expect(find.textContaining('发送失败'), findsOneWidget);
    expect(find.text('第一段\n第二段'), findsOneWidget);
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(writes.last['parent_bcid'], 13);
    expect(writes.last['content'], '第一段\n第二段');
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('弹幕面板冻结时间，发送后恢复播放并回显所选样式', (tester) async {
    final bodies = <Map<String, dynamic>>[];
    await login(tester, (r) async {
      if (r.url.path == '/api/danmaku' && r.method == 'POST') {
        bodies.add(bodyOf(r));
        if (bodies.length == 1) {
          return http.Response('{"status":"error","message":"system_error"}', 500);
        }
        return response({});
      }
      return null;
    });
    final p = tester.element(find.byType(Shell)).read<Playback>();
    await tester.tap(find.byType(VideoTile).first);
    await tester.pumpAndSettle();
    await p.seek(const Duration(seconds: 12));
    await tester.pump();
    expect(p.playing, isTrue);
    await tester.tap(find.text('发滚幕…'));
    await tester.pumpAndSettle();
    expect(p.playing, isFalse);
    expect(find.text('发滚幕 · 00:12'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '顶部'));
    await tester.tap(find.byTooltip('金黄'));
    await tester.enterText(find.byType(TextField), '镜头好棒');
    await tester.pump();
    await tester.tap(find.text('发送'));
    await tester.pumpAndSettle();
    expect(bodies.single, containsPair('mode', 'top'));
    expect(bodies.single['time'], 12);
    expect(bodies.single['color'], 'ffd54f');
    expect(bodies.single['font_size'], '25px');
    expect(bodies.single['render'], '');
    expect(find.textContaining('发送失败'), findsOneWidget);
    expect(find.text('镜头好棒'), findsOneWidget);
    expect(p.bullets, isEmpty);
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(bodies, [bodies.first, bodies.first]);
    expect(p.bullets.single.text, '镜头好棒');
    expect(p.bullets.single.mode, 'top');
    expect(p.bullets.single.color, 0xffffd54f);
    expect(p.playing, isTrue);
  });
}
