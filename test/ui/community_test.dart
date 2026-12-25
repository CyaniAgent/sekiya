import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/app_language.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/browse.dart';
import 'package:sekiya/ui/composer.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/login.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/wording_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support.dart';

Future<void> _tap(WidgetTester tester, Finder item) async {
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

void main() {
  for (final tv in [false, true]) {
    testWidgets('全新安装或旧版缺少语言时默认梗体，显式选择重启保留 tv=$tv', (tester) async {
      tester.platformDispatcher.localesTestValue = const [Locale('en')];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      await mountApp(tester, tv: tv, values: tv ? {'preferences': '{"theme":2}'} : {});
      final shell = tester.element(find.byType(Shell));
      expect(find.text('好活'), findsOneWidget);
      expect(shell.l10n.favorite, '冷藏');
      expect(shell.l10n.danmaku, '滚幕');
      expect(shell.l10n.accountNumber('012'), 'OID 012');
      expect(shell.l10n.issue('弹幕暂时不可用'), '滚幕暂时不可用');
      final prefs = shell.read<Preferences>();
      final store = await SharedPreferences.getInstance();
      for (final (language, label) in [
        (AppLanguage.simplified, '收藏'),
        (AppLanguage.english, 'Favorite'),
        (AppLanguage.system, 'Favorite'),
        (AppLanguage.meme, '冷藏'),
      ]) {
        prefs.select(Choice.language, language.index);
        await tester.pumpAndSettle();
        expect(shell.l10n.favorite, label);
        final reopened = Preferences(store, tv: tv);
        expect(reopened.value(Choice.language), language.index);
        reopened.dispose();
      }
    });
  }

  testWidgets('冷藏动态按偏好打开，切换语言保留当前列表，取消成功后返回刷新，失败时保留', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    var saved = true;
    var attempts = 0;
    final post = {
      'bid': 24,
      'title': '冷藏与收藏都在标题',
      'uid': 8,
      'username': '作者',
      'content': '保留原文',
      'if_favorite': 1,
    };
    await mountApp(
      t,
      values: {'preferences': '{"favoriteTab":1,"language":99}'},
      client: fakeApi(
        handler: (r) async {
          if (r.url.path == '/api/blog/favorite/24') {
            expect(r.method, 'POST');
            if (++attempts == 1) return http.Response('{"status":"error","message":"failed"}', 500);
            saved = false;
            return response({});
          }
          return response(switch (r.url.path) {
            '/api/auth/login' => {'uid': 7, 'token': 'example'},
            '/api/profile' || '/api/user/7' => {'uid': 7},
            '/api/blog/favorite-list' => {
              'blog_list': [if (saved) post],
            },
            '/api/blog/24/detail' => post,
            '/api/comment/blogs/24' => {'comment_list': <Object>[]},
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      ),
    );
    final shell = t.element(find.byType(Shell));
    final prefs = shell.read<Preferences>();
    await shell.read<Accounts>().login(Site.main, '7', 'demo', remember: false);
    await t.pumpAndSettle();
    await _tap(t, find.text('我的'));
    expect(find.text('OID 7'), findsOneWidget);
    await _tap(t, find.text('我的冷藏'));
    expect(find.byType(BrowsePage), findsOneWidget);
    expect(find.text('冷藏视频'), findsOneWidget);
    expect(find.text('冷藏动态'), findsOneWidget);
    final title = find.text('冷藏与收藏都在标题');
    expect(title, findsOneWidget);
    prefs.select(Choice.language, AppLanguage.simplified.index);
    await t.pumpAndSettle();
    expect(find.text('我的收藏'), findsOneWidget);
    expect(find.text('收藏动态'), findsOneWidget);
    expect(title, findsOneWidget);
    prefs.select(Choice.language, AppLanguage.meme.index);
    await t.pumpAndSettle();
    await _tap(t, title);
    await _tap(t, find.text('已冷藏'));
    expect(find.text('冷藏操作失败'), findsOneWidget);
    await _tap(t, find.text('已冷藏'));
    expect(find.text('冷藏'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('暂无冷藏动态'), findsOneWidget);
    expect(title, findsNothing);
    expect(attempts, 2);
    await _tap(t, find.text('冷藏视频'));
    expect(find.text('片段 1'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  for (final registering in [true, false]) {
    final title = registering ? '注册账号' : '重置密码';
    testWidgets('主站$title 表单校验、重试与回填，直播站不参与', (tester) async {
      final posts = <http.Request>[];
      final path = registering ? '/api/auth/register' : '/api/auth/password-reset';
      var attempt = 0;
      final client = fakeApi(
        handler: (req) async {
          if (req.method != 'POST') {
            return response({
              'video_list': [video(1)],
            });
          }
          posts.add(req);
          if (req.url.path == path && ++attempt == 1) {
            return http.Response(
              '{"status":"error","code":"error_verification_code","message":"bad"}',
              400,
            );
          }
          return response(<String, Object>{});
        },
      );
      await mountApp(tester, client: client, size: const Size(360, 700));
      final shell = tester.element(find.byType(Shell));
      signIn(shell);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'person@example.org');
      await tester.enterText(find.byType(TextFormField).last, 'stale');
      await _tap(tester, find.text(registering ? '不是好汉？点我注册' : '失密棍哥'));
      final submit = find.widgetWithText(FilledButton, title);
      if (registering) {
        expect(tester.widget<FilledButton>(submit).onPressed, isNull);
        await _tap(tester, find.byType(CheckboxListTile));
      }
      expect(find.text('person@example.org'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'bad');
      await _tap(tester, find.text('获取验证码'));
      expect(find.text('请输入有效的邮箱地址'), findsOneWidget);
      expect(posts, isEmpty);
      await tester.enterText(find.byType(TextFormField).first, 'me@example.org');
      await _tap(tester, find.text('获取验证码'));
      expect(posts.single.url.path, '$path/verification-code');
      expect(jsonDecode(posts.single.body), {'email': 'me@example.org'});
      expect(find.textContaining('秒后重发'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(1), '071215');
      await tester.enterText(fields.at(2), ' mock password ');
      await tester.enterText(fields.at(3), 'wrong');
      await _tap(tester, submit);
      expect(find.text('两次输入的密码不一致'), findsOneWidget);
      expect(posts, hasLength(1));
      await tester.enterText(fields.at(3), ' mock password ');
      await _tap(tester, submit);
      expect(find.text('验证码错误或已过期，请重新获取'), findsOneWidget);
      await tester.enterText(fields.at(1), '001122');
      await _tap(tester, submit);
      expect(posts.map((req) => req.url.path), ['$path/verification-code', path, path]);
      expect(posts.every((req) => req.url.host == 'api.ottohub.cn'), isTrue);
      expect(jsonDecode(posts.last.body), {
        'email': 'me@example.org',
        (registering ? 'register_verification_code' : 'passwordreset_verification_code'): '001122',
        'pw': ' mock password ',
        'confirm_pw': ' mock password ',
      });
      expect(find.byType(LoginPage), findsOneWidget);
      expect(tester.widget<TextFormField>(fields.first).controller!.text, 'me@example.org');
      expect(tester.widget<TextFormField>(fields.last).controller!.text, isEmpty);
      expect(shell.read<Accounts>().signedIn, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('梗体对照表可从好汉跳入，单条切换、官方原句、撤销及持久化均生效', (t) async {
    await mountApp(t);
    final shell = t.element(find.byType(Shell));
    openPage<void>(shell, const SettingsPage());
    await t.pumpAndSettle();
    await _tap(t, find.byTooltip('搜索设置'));
    await t.enterText(find.byType(TextField).last, '好汉');
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('wording')));
    expect(find.byType(WordingPage), findsOneWidget);
    expect(find.text('不是好汉？点我注册'), findsOneWidget);
    expect(find.text('还没有账号？注册'), findsOneWidget);
    await _tap(t, find.byKey(const ValueKey('registerLink')));
    expect(shell.l10n.registerLink, '还没有账号？注册');
    expect(shell.l10n.favorite, '冷藏');
    final store = await SharedPreferences.getInstance();
    expect(Preferences(store, tv: true).standardWords, {'registerLink'});
    await _tap(t, find.byTooltip('更多操作'));
    await _tap(t, find.text('仅保留官方原句'));
    expect(shell.l10n.registerLink, '不是好汉？点我注册');
    expect(shell.l10n.recommended, '推荐');
    expect(shell.l10n.favorite, '冷藏');
    await _tap(t, find.text('撤销'));
    expect(shell.l10n.recommended, '好活');
    expect(shell.l10n.registerLink, '还没有账号？注册');
    await t.enterText(find.byKey(const ValueKey('wording-search')), '滚幕');
    await t.pumpAndSettle();
    await _tap(t, find.byKey(const ValueKey('danmaku')));
    expect(shell.l10n.danmaku, '弹幕');
    expect(shell.l10n.bulletSettings, '滚幕设置');
    shell.read<Preferences>().reset();
    await t.pumpAndSettle();
    expect(shell.l10n.danmaku, '滚幕');
    expect(shell.l10n.registerLink, '不是好汉？点我注册');
  });

  testWidgets('设置搜索跨两种中文找到冷藏、滚幕和主题设置', (tester) async {
    await mountApp(tester);
    final shell = tester.element(find.byType(Shell));
    openPage<void>(shell, const SettingsPage());
    await tester.pumpAndSettle();
    await _tap(tester, find.byTooltip('搜索设置'));
    for (final (language, word, target) in [
      (AppLanguage.meme, '收藏', '显示最近冷藏'),
      (AppLanguage.meme, '弹幕', '显示滚幕'),
      (AppLanguage.meme, '深色', '主题模式'),
      (AppLanguage.simplified, '冷藏', '显示最近收藏'),
      (AppLanguage.simplified, '滚幕', '显示弹幕'),
    ]) {
      shell.read<Preferences>().select(Choice.language, language.index);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, word);
      await tester.pumpAndSettle();
      expect(find.text(target), findsOneWidget);
    }
  });

  testWidgets('忽略旧快捷短语，保留评论选区、其他偏好和账号数据', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final writes = <String>[];
    await mountApp(
      tester,
      values: {
        'preferences': '{"quickBullets":true,"haptics":false}',
        'shelf.7': '{"phrases":["自己的常用语"],"pinnedConversations":["42"]}',
      },
      client: fakeApi(
        handler: (r) async {
          if (r.method == 'POST') writes.add(r.url.path);
          return response(switch (r.url.path) {
            '/api/auth/login' => {'uid': 7, 'token': 'example'},
            '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '收藏与弹幕'},
            _ => {
              'video_list': [video(1)],
            },
          });
        },
      ),
    );
    final shell = tester.element(find.byType(Shell));
    await shell.read<Accounts>().login(Site.main, '7', 'demo', remember: false);
    await tester.pumpAndSettle();
    final prefs = shell.read<Preferences>();
    final shelf = shell.read<Shelf>();
    writeComment(shell, const Entry(kind: Kind.video, id: '1', title: '测试'));
    await tester.pumpAndSettle();
    final input = tester.widget<TextField>(find.byType(TextField).last).controller!;
    input.value = const TextEditingValue(
      text: '前旧后',
      selection: TextSelection(baseOffset: 1, extentOffset: 2),
    );
    await tester.pumpAndSettle();
    expect(prefs.on(Option.haptics), isFalse);
    prefs.toggle(Option.haptics, true);
    expect(shelf.conversationPinned('42'), isTrue);
    shelf.setConversationPinned('99', true);
    await tester.pumpAndSettle();
    expect(input.text, '前旧后');
    expect(find.text('自己的常用语'), findsNothing);
    expect(find.text('好汉'), findsNothing);
    expect(find.text('缺的营养补上了'), findsNothing);
    final store = await SharedPreferences.getInstance();
    expect(input.selection, const TextSelection(baseOffset: 1, extentOffset: 2));
    expect(store.getString('preferences'), isNot(contains('quickBullets')));
    expect(store.getString('shelf.7'), isNot(contains('phrases')));
    final restored = Shelf(store, '7');
    expect(restored.conversationPinned('42'), isTrue);
    expect(restored.conversationPinned('99'), isTrue);
    expect(writes, ['/api/auth/login']);
  });
}
