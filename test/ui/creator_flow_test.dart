import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/creator_editor.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/studio.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

Future<void> tap(WidgetTester t, String label) async {
  final findLabel = find.text(label).last;
  await t.ensureVisible(findLabel);
  await t.tap(findLabel);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('游客在动态页点发动态先登录，返回时仍在原标签', (t) async {
    await mountApp(t);
    await tap(t, '动态');
    await tap(t, '全站');
    await t.tap(find.byTooltip('发动态'));
    await t.pumpAndSettle();
    expect(find.text('账号登录'), findsOneWidget);
    expect(find.byType(CreatorEditor), findsNothing);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byTooltip('发动态'), findsOneWidget);
    expect(find.text('动态标题'), findsWidgets);
  });

  testWidgets('在全站发动态，取消不发请求，成功后原标签刷新', (t) async {
    var sent = 0, feedRequests = 0;
    await login(t, (req) async {
      if (req.url.path.startsWith('/api/posts/')) {
        feedRequests++;
        return response({
          'post_list': [
            {'bid': 5, 'content': sent == 0 ? '之前的正文' : '刚刚发布的正文', 'uid': 7, 'username': '小满'},
          ],
        });
      }
      if (req.url.path == '/api/blog/submit') {
        sent++;
        return response({});
      }
      return null;
    });
    await tap(t, '动态');
    await tap(t, '全站');
    final before = feedRequests;
    expect(find.text('之前的正文', findRichText: true), findsWidgets);
    await t.tap(find.byTooltip('发动态'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, '测试动态');
    await t.enterText(find.byType(TextField).at(1), '刚刚发布的正文');
    await tap(t, '提交动态');
    await tap(t, '取消');
    expect(sent, 0);
    await tap(t, '提交动态');
    await tap(t, '确认提交');
    expect(sent, 1);
    expect(feedRequests, greaterThan(before));
    expect(find.text('刚刚发布的正文', findRichText: true), findsWidgets);
    expect(find.byType(CreatorEditor), findsNothing);
  });

  testWidgets('视频投稿续写草稿保留可见范围与联合投稿，取消不提交，失败后可恢复', (t) async {
    final writes = <http.Request>[];
    var success = false;
    await login(t, (req) async {
      if (req.url.path == '/api/video/draft' && req.method == 'GET') {
        return response({
          'title': '沿海慢行',
          'intro': '在路上',
          'type': 2,
          'category': 7,
          'tags': ['纪实', '旅行'],
          'duration': 212,
          'video_url': 'upload/video.mp4',
          'cover_url': 'upload/cover.jpg',
          'channel_id': 15,
          'channel_only_visible': 1,
          'channel_section_id': 2,
          'is_gore': 1,
          'staff': [
            {'uid': 42, 'role': '摄影'},
          ],
        });
      }
      if (req.url.path.startsWith('/api/video/draft')) {
        writes.add(req);
        if (req.url.path.endsWith('/publish') && !success) {
          return http.Response('{"status":"error"}', 500);
        }
        return response({});
      }
      if (req.url.path == '/api/video/manage-list') {
        return response({
          'video_list': [
            if (success) {...video(9), 'title': '修改后的视频', 'audit_status': 0},
          ],
        });
      }
      return null;
    }, size: const Size(390, 844));
    final shell = t.element(find.byType(Shell));
    openPage<void>(shell, const StudioPage());
    await t.pumpAndSettle();
    await tap(t, '视频投稿');
    expect(find.text('沿海慢行'), findsOneWidget);
    expect(find.textContaining('仅频道可见'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, '修改后的视频');
    await tap(t, '提交审核');
    await tap(t, '取消');
    expect(writes, isEmpty);
    await tap(t, '提交审核');
    await tap(t, '确认提交');
    expect(writes.map((r) => r.method), ['PUT', 'POST']);
    expect(writes.last.url.path, '/api/video/draft/publish');
    final data = jsonDecode(utf8.decode(writes.first.bodyBytes)) as Map<String, dynamic>;
    expect(data['channel_only_visible'], 1);
    expect(data['channel_section_id'], 2);
    expect(data['tags'], ['纪实', '旅行']);
    expect(data['staff'], [
      {'uid': 42, 'role': '摄影'},
    ]);
    expect(data['duration'], 212);
    expect(data['video_url'], 'upload/video.mp4');
    expect(data['type'], 2);
    expect(data['category'], 7);
    expect(data['is_gore'], 1);
    expect(find.textContaining('草稿已保存'), findsOneWidget);
    expect(shell.read<Shelf>().creatorDrafts['studio:video']!.draft.title, '修改后的视频');
    success = true;
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, '继续投稿');
    await tap(t, '提交审核');
    await tap(t, '确认提交');
    expect(find.byType(CreatorEditor), findsNothing);
    expect(find.text('修改后的视频'), findsOneWidget);
    expect(shell.read<Shelf>().creatorDrafts.containsKey('studio:video'), isFalse);
    expect(writes, hasLength(4));
  });
}
