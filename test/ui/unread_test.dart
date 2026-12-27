import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/data/unread.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

void main() {
  testWidgets('仅登录前台轮询，红点、数量和关闭即时切换，无痕隐藏，旧用户迟到的数据不能污染新用户', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final oldRequest = Completer<void>();
    int requests = 0;
    int uid = 7;
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          final path = r.url.path;
          if (path == '/api/auth/login') return response({'uid': uid, 'token': 'demo-$uid'});
          if (path == '/api/profile') {
            return response({
              'uid': uid,
              'username': '作者$uid',
              'avatar_url': 'https://example.org/ava.jpg',
            });
          }
          if (path.endsWith('unread-count')) {
            requests++;
            expect(r.method, 'GET');
            if (path == '/api/im/unread-count') {
              return response({'new_message_num': uid == 7 ? '100' : '1'});
            }
            if (path.contains('mentions') && uid == 7) {
              await oldRequest.future;
              return response({'unread_count': 99});
            }
            return response({'unread_count': 2});
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    final ctx = t.element(find.byType(Shell));
    final prefs = ctx.read<Preferences>();
    final accounts = ctx.read<Accounts>();
    final counts = ctx.read<Unread>();
    expect(requests, 0);
    await accounts.login(Site.main, '7', 'demo', remember: false);
    await t.pumpAndSettle();
    expect(requests, 4);
    expect(counts.count(Feed.inbox), 100);
    expect(counts.count(Feed.moderation), 2);
    expect(counts.count(null), 104);
    expect(find.byType(Badge), findsWidgets);
    expect(find.text('99+'), findsNothing);
    prefs.select(Choice.messageBadge, 2);
    await t.pumpAndSettle();
    expect(find.text('99+'), findsWidgets);
    uid = 8;
    await accounts.login(Site.main, '8', 'demo', add: true, remember: false);
    await t.pumpAndSettle();
    oldRequest.complete();
    await t.pumpAndSettle();
    expect(counts.count(null), 7);
    expect(requests, 8);
    counts.didChangeAppLifecycleState(AppLifecycleState.paused);
    await t.pump(const Duration(minutes: 2));
    expect(requests, 8);
    counts.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await t.pumpAndSettle();
    expect(requests, 12);
    prefs.toggle(Option.privateMode, true);
    await t.pumpAndSettle();
    expect(counts.count(null), 0);
    prefs.select(Choice.messageBadge, 0);
    prefs.toggle(Option.privateMode, false);
    await t.pumpAndSettle();
    await t.pump(const Duration(minutes: 2));
    expect(requests, 12);
    expect(find.byType(Badge), findsNothing);
    prefs.select(Choice.messageBadge, 1);
    await t.pumpAndSettle();
    expect(counts.count(null), 7);
    await accounts.logout(Site.main);
    await t.pumpAndSettle();
    expect(counts.count(null), 0);
    expect(find.byType(Badge), findsNothing);
  });
}
