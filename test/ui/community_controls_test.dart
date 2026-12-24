import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/community.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/privacy_center.dart';
import 'package:sekiya/ui/profile_editor.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

Future<void> tap(WidgetTester t, Finder finder) async {
  await t.ensureVisible(finder);
  await t.pumpAndSettle();
  await t.tap(finder);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('用户页只用一个更多菜单，举报类型与理由分开选择', (t) async {
    await login(t, (r) async {
      if (r.url.path != '/api/user/42') return null;
      return response({
        'uid': 42,
        'username': '橘子',
        'avatar_url': 'https://img.example/avatar.png',
      });
    });
    final context = t.element(find.byType(Shell));
    final l = context.l10n;
    openMember(context, '42', '橘子', '');
    await t.pumpAndSettle();
    expect(find.byTooltip(l.share), findsNothing);
    await tap(t, find.byTooltip(l.memberActions));
    expect(find.text(l.share), findsOneWidget);
    expect(find.text(l.reportAvatar), findsNothing);
    await tap(t, find.text(l.reportContent));
    expect(find.text(l.reportType), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    await tap(t, find.text(l.reportAvatar));
    expect(find.text(l.reportType), findsNothing);
    expect(find.text(l.reportReason), findsOneWidget);
    await tap(t, find.text(l.cancel));
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();

    openMember(context, '7', '小满', '');
    await t.pumpAndSettle();
    await tap(t, find.byTooltip(l.memberActions));
    expect(find.text(l.editProfile), findsOneWidget);
    expect(find.text(l.reportContent), findsNothing);
  });

  testWidgets('编辑资料可以放弃或确认；举报失败保留原因，重试指向原动态', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final writes = <http.Request>[];
    await mountApp(
      t,
      client: fakeApi(
        handler: (r) async {
          if (r.method == 'PATCH' || r.url.path.endsWith('/report')) {
            writes.add(r);
            if (writes.length == 2) return http.Response('{"status":"error"}', 500);
            return response(<String, Object>{});
          }
          return response(switch (r.url.path) {
            '/api/auth/login' => {'uid': 7, 'token': 'sample'},
            '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '小满', 'intro': '原文'},
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      ),
    );
    final shell = t.element(find.byType(Shell));
    final accounts = shell.read<Accounts>();
    await accounts.login(Site.main, '7', 'demo', remember: false);
    await t.pumpAndSettle();
    final l = shell.l10n;
    Future<void> edit() async {
      openPage<bool>(shell, const ProfileEditor());
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, '新昵称');
      await t.pumpAndSettle();
    }

    await edit();
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    await tap(t, find.text(l.profileLeave));
    expect(writes, isEmpty);
    await edit();
    await tap(t, find.text(l.confirmSave));
    expect(writes, isEmpty);
    await tap(t, find.descendant(of: find.byType(AlertDialog), matching: find.text(l.confirmSave)));
    expect(accounts.profile(Site.main)!.name, '新昵称');
    expect(writes.single.method, 'PATCH');
    expect(find.byType(ProfileEditor), findsNothing);
    reportContent(shell, ReportKind.post, '42');
    await t.pumpAndSettle();
    await t.enterText(
      find.descendant(of: find.byType(AlertDialog), matching: find.byType(TextField)),
      '模拟原因',
    );
    await t.pumpAndSettle();
    await tap(t, find.text(l.reportSend));
    expect(find.text(l.reportFailed), findsOneWidget);
    expect(find.text('模拟原因'), findsOneWidget);
    await tap(t, find.text(l.reportSend));
    expect(writes.length, 3);
    expect(writes.last.url.path, '/api/moderation/blogs/42/report');
    expect(jsonDecode(utf8.decode(writes.last.bodyBytes)), containsPair('reason', '模拟原因'));
    expect(find.byType(AlertDialog), findsNothing);
    expect(t.takeException(), isNull);
  });

  testWidgets('隐私中心分开清除观看历史和搜索记录，保留稍后再看，不请求删除云端记录', (t) async {
    final writes = <String>[];
    await mountApp(
      t,
      size: const Size(320, 660),
      client: fakeApi(
        handler: (r) async {
          if (r.method != 'GET') writes.add(r.url.path);
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    final shell = t.element(find.byType(Shell));
    final shelf = shell.read<Shelf>();
    const entry = Entry(kind: Kind.video, id: '9', title: '本地');
    shelf
      ..search('海边')
      ..watch(entry, 72)
      ..toggle(entry);
    final l = shell.l10n;
    openPage<void>(shell, const PrivacyCenter());
    await t.pumpAndSettle();
    await tap(t, find.text(l.clearLocalHistory));
    await tap(t, find.text(l.cancel));
    expect(shelf.position(entry), 72);
    await tap(t, find.text(l.clearLocalHistory));
    await tap(t, find.text(l.clearAction));
    expect(shelf.history, isEmpty);
    expect(shelf.queries, ['海边']);
    expect(shelf.knownPosition(entry), isNull);
    await tap(t, find.text(l.clearSearchHistory));
    await tap(t, find.text(l.clearAction));
    expect(shelf.queries, isEmpty);
    expect(shelf.contains(entry), isTrue);
    expect(writes, isEmpty);
    expect(t.takeException(), isNull);
  });
}
