import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/offline.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/player/playback.dart';
import 'package:sekiya/player/surface.dart';
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/account_switcher.dart';
import 'package:sekiya/ui/composer.dart';
import 'package:sekiya/ui/conversation.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/creator_editor.dart';
import 'package:sekiya/ui/login.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/profile.dart';
import 'package:sekiya/ui/saved_images.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

Future<void> submitLogin(WidgetTester tester, {bool syncLive = true}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, ' 72 ');
  await tester.enterText(fields.last, 'demo-password');
  final link = find.byType(CheckboxListTile);
  if (link.evaluate().isNotEmpty) {
    final checkbox = tester.widget<CheckboxListTile>(link);
    if (checkbox.onChanged != null && checkbox.value != syncLive) {
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pump();
    }
  }
  final submit = find.widgetWithText(FilledButton, '登录');
  await tester.ensureVisible(submit);
  await tester.tap(submit);
  await tester.pumpAndSettle();
}

Future<void> accountSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('设置'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('账号管理'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  const key = 'sekiya.session.live';
  const mainKey = 'sekiya.session.main';
  const mainLogin = {'uid': 72, 'token': 'demo-main'};
  const mainProfile = {'uid': 72, 'username': '主站用户'};
  const user = {
    'user': {'uid': 72, 'username': '直播用户'},
  };
  Map<String, dynamic> liveRecord({String? active, required Map<String, String> accounts}) => {
    'active': active,
    'accounts': accounts,
  };
  String savedLive({String? active, required Map<String, String> accounts}) =>
      'sekiya-live-v1:${jsonEncode(liveRecord(active: active, accounts: accounts))}';
  final saved72 = savedLive(active: '72', accounts: {'72': 'demo-live'});

  http.Response authResponse(http.Request req) => response(switch (req.url.path) {
    '/api/auth/login' when req.url.host == 'otoo.live' => {'session_token': 'demo-live'},
    '/api/auth/login' => mainLogin,
    '/api/profile' || '/api/user/72' => mainProfile,
    '/api/auth/me' => user,
    '/api/video/1' => {
      ...video(1),
      'if_favorite': req.url.queryParameters['token'] == 'demo-main' ? 1 : 0,
    },
    _ => {
      'video_list': [video(1)],
    },
  });

  http.Response multiAccountResponse(http.Request req, {int? liveStatus, String? liveUid}) {
    final live = req.url.host == 'otoo.live';
    if (req.url.path == '/api/auth/login') {
      final uid = (jsonDecode(req.body) as Map)['uid_email'];
      return response(live ? {'session_token': 'live-$uid'} : {'uid': uid, 'token': 'main-$uid'});
    }
    if (req.url.path == '/api/auth/me') {
      if (liveStatus != null) return http.Response('{"status":"error"}', liveStatus);
      final uid = liveUid ?? req.headers['Authorization']!.split('-').last;
      return response({
        'user': {'uid': uid, 'username': '直播 $uid'},
      });
    }
    if (req.url.path == '/api/profile') {
      final uid = req.url.queryParameters['token']!.split('-').last;
      return response({
        'uid': uid,
        'username': '主站 $uid',
        'avatar_url': 'https://example.org/a.jpg',
      });
    }
    return response({});
  }

  test('默认切换对应直播账号，可关闭；未登录同 UID 时不带入旧身份，重启也不会', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = fakeApi(handler: (req) async => multiAccountResponse(req));
    addTearDown(client.close);
    final a = Accounts(client);
    addTearDown(a.dispose);
    await a.login(Site.main, '7', 'unused', remember: true, alsoLive: true);
    await a.login(Site.main, '9', 'unused', remember: true, add: true, followLive: false);
    expect(a.profile(Site.live)?.uid, '7');
    await a.login(Site.main, '8', 'unused', remember: true, add: true, alsoLive: true);
    expect(a.owner, '8');
    expect(a.profile(Site.live)?.uid, '8');
    await a.switchTo('7', followLive: false);
    expect(a.owner, '7');
    expect(client.liveToken, 'live-8');
    await a.switchTo('8');
    await a.switchTo('7');
    expect(a.profile(Site.live)?.uid, '7');
    await a.switchTo('9');
    expect(a.owner, '9');
    expect(a.profile(Site.live), isNull);
    expect(client.liveToken, isNull);
    expect(
      await storage.read(key: key),
      savedLive(active: '9', accounts: {'7': 'live-7', '8': 'live-8'}),
    );
    final b = Accounts(client);
    addTearDown(b.dispose);
    await b.restore();
    expect(b.owner, '9');
    expect(b.profile(Site.live), isNull);
    await b.switchTo('8');
    expect(b.profile(Site.live)?.uid, '8');
  });

  test('跟随验证暂时失败保留重试，401 只删除该 UID，错误 UID 不激活', () async {
    FlutterSecureStorage.setMockInitialValues({});
    int? status;
    String? wrongUid;
    final client = fakeApi(
      handler: (req) async => multiAccountResponse(req, liveStatus: status, liveUid: wrongUid),
    );
    addTearDown(client.close);
    final a = Accounts(client);
    addTearDown(a.dispose);
    await a.login(Site.main, '7', 'unused', remember: true, alsoLive: true);
    await a.login(Site.main, '8', 'unused', remember: true, add: true, alsoLive: true);
    status = 503;
    await a.switchTo('7');
    expect(a.owner, '7');
    expect(a.issue(Site.live), contains('服务暂不可用'));
    expect(client.liveToken, isNull);
    expect(a.canResumeLive, isTrue);
    status = 401;
    await a.resumeLive();
    expect(a.canResumeLive, isFalse);
    expect(a.issue(Site.live), contains('过期'));
    expect(await storage.read(key: key), savedLive(accounts: {'8': 'live-8'}));
    status = null;
    wrongUid = '7';
    await a.switchTo('8');
    expect(a.owner, '8');
    expect(client.liveToken, isNull);
    expect(a.issue(Site.live), contains('UID 不一致'));
  });

  test('旧直播会话在验证失败后跨重启保留，识别真实 UID 但不激活不匹配账号', () async {
    FlutterSecureStorage.setMockInitialValues({key: 'live-7'});
    int? status = 503;
    final client = fakeApi(handler: (req) async => multiAccountResponse(req, liveStatus: status));
    addTearDown(client.close);
    final a = Accounts(client);
    addTearDown(a.dispose);
    await a.restore(autoLive: false);
    await a.login(Site.main, '7', 'unused', remember: true);
    await a.login(Site.main, '8', 'unused', remember: true, add: true);
    expect(a.owner, '8');
    expect(a.canResumeLive, isTrue);
    expect(await storage.read(key: key), contains('"legacy":"live-7"'));
    final b = Accounts(client);
    addTearDown(b.dispose);
    status = null;
    await b.restore();
    expect(b.owner, '8');
    expect(b.profile(Site.live), isNull);
    expect(b.canResumeLive, isFalse);
    expect(await storage.read(key: key), savedLive(active: '8', accounts: {'7': 'live-7'}));
    await b.switchTo('7');
    expect(client.liveToken, 'live-7');
  });

  testWidgets('快切只列账号，在设置关闭跟随后切主站保留直播身份并保存偏好', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = fakeApi(handler: (req) async => multiAccountResponse(req));
    await mountApp(tester, client: client);
    final context = tester.element(find.byType(Shell));
    final a = context.read<Accounts>();
    await a.login(Site.main, '7', 'unused', remember: true, alsoLive: true);
    await a.login(Site.main, '8', 'unused', remember: true, add: true, alsoLive: true);
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await accountSettings(tester);
    final follow = find.widgetWithText(SwitchListTile, 'otoo.live 跟随 OTTOhub 切换');
    await tester.ensureVisible(follow);
    expect(tester.widget<SwitchListTile>(follow).value, isTrue);
    await tester.tap(follow);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(follow).value, isFalse);
    final stored = Preferences(await SharedPreferences.getInstance(), tv: false);
    addTearDown(stored.dispose);
    expect(stored.on(Option.followLiveAccount), isFalse);
    for (var i = 0; i < 2; i++) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
    final sheet = showAccountSwitcher(context);
    await tester.pumpAndSettle();
    expect(find.byType(SwitchListTile), findsNothing);
    expect(find.text('无痕浏览'), findsNothing);
    expect(find.text('添加账号'), findsNothing);
    expect(find.textContaining('直播 8 ·'), findsNothing);
    expect(find.byKey(const ValueKey('account-8')), findsOneWidget);
    final row = find.byKey(const ValueKey('account-7'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    await sheet;
    expect(a.owner, '7');
    expect(a.profile(Site.live)?.uid, '8');
  });

  testWidgets('直播聊天没有切号入口，从账号管理切换时保护主站图片、草稿和当前播放器', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    int? status;
    final client = fakeApi(
      handler: (request) async {
        if (request.url.path == '/api/live/list') {
          return response({
            'list': [
              {
                'uuid': 'sample',
                'owner_uid': 42,
                'title': '直播',
                'online': true,
                'hls': 'https://example.org/room.m3u8',
              },
            ],
          });
        }
        if (request.url.path.endsWith('/danmaku')) {
          return response({'bid': 12, 'list': <Object>[]});
        }
        return multiAccountResponse(request, liveStatus: status);
      },
    );
    await mountApp(t, client: client);
    final shell = t.element(find.byType(Shell));
    final accounts = shell.read<Accounts>();
    final l = shell.l10n;
    await accounts.login(Site.main, '7', 'unused', remember: true, alsoLive: true);
    await accounts.login(Site.main, '8', 'unused', remember: true, add: true, alsoLive: true);
    await t.pumpAndSettle();
    shell.read<Shelf>().toggleImage('https://img.test/live.jpg', sticker: true);
    unawaited(watch(shell, const Entry(kind: Kind.live, id: 'sample', title: '直播')));
    await t.pumpAndSettle();
    final player = shell.read<Playback>().controller;
    await t.tap(find.text(l.liveChat));
    await t.pumpAndSettle();
    expect(find.byTooltip(l.switchAccount), findsNothing);
    expect(find.byTooltip(l.insertImage), findsOneWidget);
    await t.tap(find.byTooltip(l.stickers));
    await t.pumpAndSettle();
    await t.tap(find.descendant(of: find.byType(StickerPicker), matching: find.byType(Photo)));
    await t.pumpAndSettle();
    String draft() => t.widget<TextField>(find.byType(TextField)).controller!.text;
    expect(draft(), '![](https://img.test/live.jpg)');
    Future<void> select(String uid) async {
      unawaited(openPage<void>(shell, const SettingsPage()));
      await t.pumpAndSettle();
      await t.tap(find.text(l.accounts));
      await t.pumpAndSettle();
      final switcher = find.widgetWithText(ListTile, l.switchAccount);
      await t.ensureVisible(switcher);
      await t.tap(switcher);
      await t.pumpAndSettle();
      final entry = find.byKey(ValueKey('account-$uid'));
      await t.ensureVisible(entry);
      await t.tap(entry);
      await t.pumpAndSettle();
      if (status != null) {
        expect(find.byType(AccountSwitcher), findsOneWidget);
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
      }
      expect(find.byType(AccountSwitcher), findsNothing);
      for (var i = 0; i < 2; i++) {
        await t.binding.handlePopRoute();
        await t.pumpAndSettle();
      }
      expect(find.byTooltip(l.switchAccount), findsNothing);
      expect(accounts.owner, '8');
      expect(shell.read<Playback>().controller, same(player));
    }

    status = 503;
    await select('7');
    expect(accounts.profile(Site.live)?.uid, '8');
    expect(draft(), '![](https://img.test/live.jpg)');
    status = null;
    await select('7');
    expect(accounts.profile(Site.live)?.uid, '7');
    expect(draft(), isEmpty);
    expect(find.byTooltip(l.stickers), findsNothing);
    expect(find.byTooltip(l.insertImage), findsNothing);
    await t.enterText(find.byType(TextField), '七的直播草稿');
    await select('8');
    expect(accounts.profile(Site.live)?.uid, '8');
    expect(draft(), '![](https://img.test/live.jpg)');
    await accounts.logout(Site.live);
    await t.pumpAndSettle();
    expect(shell.read<SessionDrafts>().live('8'), isEmpty);
    await t.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('用户关闭默认联登后，登录页不预选，但仍可勾选当次联登', (tester) async {
    await mountApp(tester, values: {'preferences': '{"signInLiveTogether":false}'});
    final pending = signIn(tester.element(find.byType(Shell)));
    await tester.pumpAndSettle();
    final link = find.byType(CheckboxListTile);
    expect(tester.widget<CheckboxListTile>(link).value, isFalse);
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(link).value, isTrue);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(await pending, isFalse);
  });

  for (final chat in [true, false]) {
    testWidgets('${chat ? "私信" : "新动态"}切号隔离草稿，切回可恢复，退出后清理且不写盘', (t) async {
      FlutterSecureStorage.setMockInitialValues({});
      await mountApp(
        t,
        client: fakeApi(
          handler: (req) async {
            if (req.url.path.startsWith('/api/im/')) return response({'message_list': <Object>[]});
            return multiAccountResponse(req);
          },
        ),
      );
      final shell = t.element(find.byType(Shell));
      final accounts = shell.read<Accounts>();
      final l = shell.l10n;
      await accounts.login(Site.main, '7', 'unused', remember: true);
      await accounts.login(Site.main, '8', 'unused', remember: true, add: true);
      await t.pumpAndSettle();
      if (chat) {
        unawaited(openConversation(shell, '42', '朋友', ''));
      } else {
        unawaited(
          openPage<void>(shell, const CreatorEditor(owner: '8', video: false, cloud: false)),
        );
      }
      await t.pumpAndSettle();
      final editor = find.widgetWithText(TextField, chat ? l.messageHint : l.postBody);
      String draft() => t.widget<TextField>(editor).controller!.text;
      Future<void> select(String uid) async {
        if (chat) {
          expect(find.byTooltip(l.switchAccount), findsNothing);
          await accounts.switchTo(uid);
          await t.pumpAndSettle();
          expect(accounts.owner, uid);
          return;
        }
        final button = find.byTooltip(l.switchAccount);
        await t.ensureVisible(button);
        await t.tap(button);
        await t.pumpAndSettle();
        final row = find.byKey(ValueKey('account-$uid'));
        await t.ensureVisible(row);
        await t.tap(row);
        await t.pumpAndSettle();
        expect(accounts.owner, uid);
        expect(find.byType(AccountSwitcher), findsNothing);
        expect(t.widget<TextField>(editor).focusNode!.hasFocus, isTrue);
        expect(t.testTextInput.isVisible, isTrue);
      }

      await t.enterText(editor, '八的未发草稿');
      await select('7');
      expect(draft(), isEmpty);
      await t.enterText(editor, '七的未发草稿');
      await select('8');
      expect(draft(), '八的未发草稿');
      await select('7');
      expect(draft(), '七的未发草稿');
      await accounts.logout(Site.main);
      await t.pumpAndSettle();
      await accounts.login(Site.main, '7', 'unused', remember: true);
      await t.pumpAndSettle();
      expect(draft(), isEmpty);
      final store = await SharedPreferences.getInstance();
      for (final key in store.getKeys()) {
        expect(store.get(key).toString(), isNot(contains('未发草稿')));
      }
    });
  }

  testWidgets('视频评论与弹幕编辑时暂停，换账号不带走另一个账号的草稿', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final playbackTokens = <String?>[];
    final writes = <Map<String, dynamic>>[];
    final videoBackend = await mountApp(
      t,
      values: {
        'preferences': '{"quickBullets":true}',
        'shelf.8': '{"phrases":["旧版快捷短语"]}',
      },
      client: fakeApi(
        handler: (req) async {
          if (req.url.path == '/api/video/1') {
            playbackTokens.add(req.url.queryParameters['token']);
            return response(video(1));
          }
          if (req.url.path == '/api/danmaku' && req.method == 'POST') {
            writes.add(jsonDecode(req.body) as Map<String, dynamic>);
            return response({});
          }
          if (req.url.path.startsWith('/api/auth/') || req.url.path == '/api/profile') {
            return multiAccountResponse(req);
          }
          return response({
            'video_list': [video(1)],
          });
        },
      ),
    );
    final shell = t.element(find.byType(Shell));
    final accounts = shell.read<Accounts>();
    final l = shell.l10n;
    await accounts.login(Site.main, '7', 'unused', remember: true);
    await accounts.login(Site.main, '8', 'unused', remember: true, add: true);
    await t.pumpAndSettle();
    await t.tap(find.text('片段 1'));
    await t.pumpAndSettle();
    final editor = find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField));
    String draft() => t.widget<TextField>(editor).controller!.text;
    Future<void> switchTo(String uid) async {
      await t.tap(find.byTooltip(l.switchAccount));
      await t.pumpAndSettle();
      final row = find.byKey(ValueKey('account-$uid'));
      await t.ensureVisible(row);
      await t.tap(row);
      await t.pumpAndSettle();
      expect(accounts.owner, uid);
      expect(t.widget<TextField>(editor).focusNode!.hasFocus, isTrue);
      expect(t.testTextInput.isVisible, isTrue);
    }

    for (final bullet in [false, true]) {
      final surface = t.element(find.byType(PlayerSurface));
      final player = surface.read<Playback>();
      final item = player.item!;
      await player.setPlaying(true);
      await player.seek(const Duration(seconds: 17));
      await t.pumpAndSettle();
      final editorContext = t.element(find.byType(PlayerSurface));
      if (bullet) {
        unawaited(writeBullet(editorContext, item));
      } else {
        unawaited(writeComment(editorContext, item));
      }
      await t.pumpAndSettle();
      expect(videoBackend.playing, isFalse);
      expect(draft(), isEmpty);
      expect(find.text('旧版快捷短语'), findsNothing);
      await t.enterText(editor, '账号八的草稿');
      await switchTo('7');
      expect(draft(), isEmpty);
      expect(player.position.inSeconds, 17);
      expect(playbackTokens.last, 'main-7');
      expect(find.text('缺的营养补上了'), findsNothing);
      await t.enterText(editor, '账号七的草稿');
      await switchTo('8');
      expect(draft(), '账号八的草稿');
      expect(playbackTokens.last, 'main-8');
      if (bullet) {
        await t.tap(find.descendant(of: find.byType(BottomSheet), matching: find.text(l.send)));
      } else {
        await t.tap(
          find.descendant(of: find.byType(BottomSheet), matching: find.byTooltip(l.close)),
        );
      }
      await t.pumpAndSettle();
      expect(videoBackend.playing, isFalse);
      expect(find.byType(PlayerSurface), findsOneWidget);
    }
    expect(writes.single, containsPair('token', 'main-8'));
    expect(writes.single, containsPair('text', '账号八的草稿'));
    expect(writes.single, containsPair('time', 17));
  });

  test('添加、切换、退出和恢复多账号，过期或错误身份不影响当前会话', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final invalid = <String>{};
    final mismatch = <String>{};
    final client = fakeApi(
      handler: (r) async {
        if (r.url.path == '/api/auth/login') {
          final id = (jsonDecode(r.body) as Map)['uid_email'];
          return response({'uid': id, 'token': 'demo-$id'});
        }
        if (r.url.path == '/api/profile') {
          final token = r.url.queryParameters['token']!;
          if (invalid.contains(token)) return http.Response('{"status":"error"}', 401);
          final uid = mismatch.contains(token) ? '99' : token.substring(5);
          return response({
            'uid': uid,
            'username': '用户$uid',
            'avatar_url': 'https://example.org/a.jpg',
          });
        }
        return response({});
      },
    );
    addTearDown(client.close);
    Accounts manager() {
      final model = Accounts(client);
      addTearDown(model.dispose);
      return model;
    }

    final a = manager();
    Future<void> signIn(String uid, {bool save = true}) =>
        a.login(Site.main, uid, 'unrecorded-password', add: true, remember: save);
    await signIn('7');
    expect(await storage.read(key: mainKey), 'demo-7');
    await signIn('8');
    expect(a.owner, '8');
    expect(a.savedAccounts.map((p) => p.uid), ['7', '8']);
    expect(await storage.read(key: mainKey), isNot(contains('unrecorded-password')));
    final generation = a.sessionVersion;
    mismatch.add('demo-7');
    await a.switchTo('7');
    expect(a.owner, '8');
    expect(client.token, 'demo-8');
    expect(a.sessionVersion, generation);
    expect(a.issue(Site.main), isNotNull);
    mismatch.clear();
    await a.switchTo('7');
    expect(a.owner, '7');
    expect(client.token, 'demo-7');
    expect(a.sessionVersion, greaterThan(generation));
    await signIn('9', save: false);
    expect(a.temporary, isTrue);
    expect(await storage.read(key: mainKey), isNot(contains('demo-9')));
    client.token = null;
    final b = manager();
    await b.restore();
    expect(b.signedIn, isFalse);
    expect(b.savedAccounts, hasLength(2));
    await b.switchTo('8');
    expect(b.owner, '8');
    invalid.add('demo-7');
    await b.switchTo('7');
    expect(b.owner, '8');
    expect(b.savedAccounts.single.uid, '8');
    expect(await storage.read(key: mainKey), 'demo-8');
    await b.login(Site.main, '10', 'unrecorded-password', add: true, remember: true);
    await b.logout(Site.main);
    expect(b.owner, 'guest');
    expect(await storage.read(key: mainKey), isNot(contains('demo-10')));
    final c = manager();
    await c.restore();
    expect(c.signedIn, isFalse);
    expect(c.savedAccounts.single.uid, '8');
    await c.switchTo('8');
    expect(c.owner, '8');
    await c.login(Site.main, '11', 'unrecorded-password', add: true, remember: true);
    await c.removeSaved('8');
    expect(await storage.read(key: mainKey), 'demo-11');
    await c.logout(Site.main);
    expect(await storage.read(key: mainKey), isNull);
  });

  testWidgets('默认联登只输入一次，两站独立验证和保存，退出主站后还原游客记录', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final requests = <http.Request>[];
    final client = fakeApi(
      handler: (req) async {
        requests.add(req);
        return authResponse(req);
      },
    );
    await mountApp(tester, client: client);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    BuildContext profileContext() => tester.element(find.byType(ProfilePage, skipOffstage: false));
    profileContext().read<Shelf>().search('仅游客可见');
    await tester.tap(find.text('登录 OTTOhub'));
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isTrue);
    await submitLogin(tester);
    expect(find.text('主站用户'), findsOneWidget);
    expect(find.byType(LiveAccountTile), findsNothing);
    expect(find.text('已登录 OTTOhub 和 otoo.live'), findsOneWidget);
    expect(profileContext().read<Shelf>().queries, isEmpty);
    expect(profileContext().read<Downloads>().owner, '72');
    expect(await storage.readAll(), {mainKey: 'demo-main', key: saved72});
    final posts = requests.where((req) => req.method == 'POST').toList();
    expect(posts, hasLength(2));
    expect(posts.first.url.host, endsWith('ottohub.cn'));
    expect(posts.last.url.host, 'otoo.live');
    for (final req in posts) {
      expect(req.url.scheme, 'https');
      expect(req.url.path, '/api/auth/login');
      expect(jsonDecode(req.body), {'uid_email': '72', 'pw': 'demo-password'});
    }
    final liveRequests = requests.where((r) => r.url.host == 'otoo.live').toList();
    expect(liveRequests, hasLength(2));
    expect(liveRequests.last.headers['Authorization'], 'Bearer demo-live');
    for (final r in liveRequests) {
      expect('${r.url}${r.body}${r.headers}', isNot(contains('demo-main')));
    }
    await tester.tap(find.text('主站用户'));
    await tester.pumpAndSettle();
    expect(find.byType(MemberPage), findsOneWidget);
    expect(find.text('退出'), findsNothing);
    expect(find.byType(LiveAccountTile), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await accountSettings(tester);
    expect(find.text('直播用户'), findsOneWidget);
    await tester.tap(find.text('退出 OTTOhub'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('退出'));
    await tester.pumpAndSettle();
    expect(find.text('直播用户'), findsOneWidget);
    expect(profileContext().read<Shelf>().queries, ['仅游客可见']);
    expect(profileContext().read<Downloads>().owner, 'guest');
    expect(await storage.readAll(), {key: saved72});
  });

  testWidgets('播放页发起登录会暂停，返回同一视频并刷新收藏状态，不自动提交互动', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final requests = <http.Request>[];
    final client = fakeApi(
      handler: (req) async {
        requests.add(req);
        return authResponse(req);
      },
    );
    final video = await mountApp(tester, client: client);
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('冷藏'));
    await tester.pumpAndSettle();
    await submitLogin(tester, syncLive: false);
    expect(find.byType(WatchPage), findsOneWidget);
    expect(video.created, 1);
    expect(video.playing, isFalse);
    expect(find.text('已冷藏'), findsOneWidget);
    expect(requests.where((req) => req.method == 'POST').map((r) => r.url.path), [
      '/api/auth/login',
    ]);
  });

  testWidgets('从我的收藏可取消当次联登，登录后留在原页，返回仍是个人中心', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final requests = <http.Request>[];
    final client = fakeApi(
      handler: (req) async {
        requests.add(req);
        return authResponse(req);
      },
    );
    await mountApp(tester, client: client);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('我的冷藏'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('登录'));
    await tester.pumpAndSettle();
    await submitLogin(tester, syncLive: false);
    expect(requests.where((r) => r.url.host == 'otoo.live'), isEmpty);
    expect(client.token, 'demo-main');
    expect(find.text('我的冷藏'), findsOneWidget);
    expect(find.text('片段 1'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('主站用户'), findsOneWidget);
    expect(find.text('云端历史'), findsNothing);
    expect(find.text('观看历史'), findsOneWidget);
  });

  testWidgets('小窗不遮挡登录，键盘弹出后能滚动勾选，取消登录恢复小窗', (tester) async {
    final video = await mountApp(
      tester,
      size: const Size(320, 640),
      values: {'preferences': '{"back":0}'},
    );
    await tester.tap(find.text('片段 1'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    final result = signIn(tester.element(find.byType(Shell)));
    await tester.pumpAndSettle();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pumpAndSettle();
    expect(find.byTooltip('关闭小窗'), findsNothing);
    final check = find.text('同时登录 otoo.live');
    await tester.ensureVisible(check);
    await tester.tap(check);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isFalse);
    tester.view.resetViewInsets();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(await result, isFalse);
    expect(find.byTooltip('关闭小窗'), findsOneWidget);
    expect(video.playing, isTrue);
    expect(video.created, 1);
  });

  testWidgets('电视可用遥控器切换直播登录选项', (tester) async {
    await mountApp(tester, tv: true);
    final result = signIn(tester.element(find.byType(Shell)));
    await tester.pumpAndSettle();
    final check = find.byType(CheckboxListTile);
    final fields = find.byType(EditableText);
    expect(tester.widget<EditableText>(fields.first).focusNode.hasFocus, isTrue);
    Future<void> down() async {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
    }

    await down();
    expect(tester.widget<EditableText>(fields.last).focusNode.hasFocus, isTrue);
    await down();
    expect(tester.getRect(check).contains(FocusManager.instance.primaryFocus!.rect.center), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.select);
    await tester.pumpAndSettle();
    expect(tester.widget<CheckboxListTile>(check).value, isFalse);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  test('登录资料缺头像时沿用登录返回的头像，恢复时从用户资料补全', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const avatar = 'https://example.org/avatar.jpg';
    final client = fakeApi(
      handler: (req) async => response(switch (req.url.path) {
        '/api/auth/login' => {'uid': 72, 'token': 'demo-main', 'avatar_url': avatar},
        '/api/user/72' => {'uid': 72, 'avatar_url': avatar},
        _ => {'uid': 72, 'username': '主站用户'},
      }),
    );
    addTearDown(client.close);
    final accounts = Accounts(client);
    addTearDown(accounts.dispose);
    await accounts.login(Site.main, '72', 'demo-password', remember: true);
    expect(accounts.profile(Site.main)?.avatar, avatar);
    final restored = Accounts(client);
    addTearDown(restored.dispose);
    await restored.restore();
    await pumpEventQueue();
    expect(restored.profile(Site.main)?.avatar, avatar);
  });

  testWidgets('直播服务不可用时展示部分成功，保留主站并可单独重试', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final client = fakeApi(
      handler: (req) async {
        if (req.url.host == 'otoo.live') return http.Response('{"status":"error"}', 503);
        return authResponse(req);
      },
    );
    await mountApp(tester, client: client);
    await tester.tap(find.text('我的'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('登录 OTTOhub'));
    await tester.pumpAndSettle();
    await submitLogin(tester, syncLive: true);
    expect(find.text('主站用户'), findsOneWidget);
    expect(find.textContaining('OTTOhub 已登录，otoo.live 未登录。服务暂不可用'), findsOneWidget);
    expect(client.token, 'demo-main');
    expect(client.liveToken, isNull);
    expect(await storage.readAll(), {mainKey: 'demo-main'});
    await accountSettings(tester);
    await tester.tap(find.text('登录 otoo.live'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckboxListTile), findsNothing);
    expect(tester.widget<TextField>(find.byType(TextField).last).controller!.text, isEmpty);
  });

  test('主站验证失败时不触发直播登录，重复提交只发出一次请求', () async {
    FlutterSecureStorage.setMockInitialValues({});
    final requests = <http.Request>[];
    final client = fakeApi(
      handler: (req) async {
        requests.add(req);
        if (req.url.path == '/api/profile') return http.Response('{"status":"error"}', 401);
        return authResponse(req);
      },
    );
    addTearDown(client.close);
    final accounts = Accounts(client);
    addTearDown(accounts.dispose);
    await Future.wait([
      for (var i = 0; i < 2; i++)
        accounts.login(Site.main, '72', 'demo-password', remember: true, alsoLive: true),
    ]);
    expect(requests.map((r) => r.url.path), ['/api/auth/login', '/api/profile']);
    expect(requests.every((r) => r.url.host.endsWith('ottohub.cn')), isTrue);
    expect(accounts.signedIn, isFalse);
    expect(accounts.issue(Site.main), isNotNull);
    expect(await storage.readAll(), isEmpty);
    expect(client.token, isNull);
    expect(client.liveToken, isNull);
  });

  test('直播 UID 不匹配时不接受新会话，保留原有可恢复的直播账号', () async {
    FlutterSecureStorage.setMockInitialValues({key: 'previous-live'});
    final client = fakeApi(
      handler: (req) async {
        if (req.url.path == '/api/auth/me') {
          return response({
            'user': {'uid': 65},
          });
        }
        return authResponse(req);
      },
    );
    addTearDown(client.close);
    final accounts = Accounts(client);
    addTearDown(accounts.dispose);
    await accounts.restore(autoLive: false);
    await accounts.login(Site.main, '72', 'demo-password', remember: true, alsoLive: true);
    expect(accounts.signedIn, isTrue);
    expect(accounts.canResumeLive, isTrue);
    expect(accounts.issue(Site.live), contains('UID 不一致'));
    expect(client.liveToken, isNull);
    expect(await storage.readAll(), {mainKey: 'demo-main', key: 'previous-live'});
  });

  test('已有直播会话时不会被主站登录覆盖，不保持登录时两站都不落盘', () async {
    FlutterSecureStorage.setMockInitialValues({key: 'previous-live', mainKey: 'previous-main'});
    final requests = <http.Request>[];
    final client = fakeApi(
      handler: (req) async {
        requests.add(req);
        return authResponse(req);
      },
    );
    addTearDown(client.close);
    final accounts = Accounts(client);
    addTearDown(accounts.dispose);
    await accounts.login(Site.main, '72', 'demo-password', remember: false, alsoLive: true);
    expect(await storage.readAll(), isEmpty);
    expect(accounts.profile(Site.live)?.uid, '72');
    await accounts.logout(Site.main);
    requests.clear();
    await accounts.login(Site.main, '72', 'demo-password', remember: true, alsoLive: true);
    expect(requests.where((r) => r.url.host == 'otoo.live'), isEmpty);
    expect(client.liveToken, 'demo-live');
    expect(await storage.readAll(), {mainKey: 'demo-main'});
  });

  testWidgets('首次登录保存直播凭据，下一次点按即可恢复，退出后不可恢复', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final requests = <http.Request>[];
    final client = fakeApi(
      handler: (req) async {
        requests.add(req);
        return response(req.url.path == '/api/auth/login' ? {'session_token': 'demo-live'} : user);
      },
    );
    addTearDown(client.close);
    client.token = 'demo-main';
    final first = Accounts(client);
    await first.login(Site.live, '72', 'demo-password', remember: true);
    expect(first.profile(Site.live)?.uid, '72');
    expect(await storage.readAll(), {key: saved72});
    first.dispose();
    client.otooLive.clearSession();
    requests.clear();

    final next = Accounts(client);
    addTearDown(next.dispose);
    await next.restore(autoLive: false);
    expect(requests, isEmpty);
    expect(client.liveToken, isNull);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: next,
        child: const MaterialApp(home: Scaffold(body: LiveAccountTile())),
      ),
    );
    await tester.tap(find.text('一键登录 otoo.live'));
    await tester.pumpAndSettle();
    expect(find.text('直播用户'), findsOneWidget);
    expect(requests, hasLength(1));
    final call = requests.single;
    expect(call.url.host, 'otoo.live');
    expect(call.url.path, '/api/auth/me');
    expect(call.headers['Authorization'], 'Bearer demo-live');
    expect(call.body, isEmpty);
    expect(client.token, 'demo-main');
    await tester.tap(find.text('直播用户'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确定'));
    await tester.pumpAndSettle();
    expect(find.text('登录 otoo.live'), findsOneWidget);
    expect(await storage.containsKey(key: key), isFalse);
    expect(client.liveToken, isNull);
    expect(client.token, 'demo-main');
  });

  test('短暂故障保留一键登录，重复点击只验证一次，401 后清除失效凭据', () async {
    FlutterSecureStorage.setMockInitialValues({key: 'demo-live'});
    var attempts = 0;
    final client = fakeApi(
      handler: (req) async {
        attempts++;
        return http.Response('{"status":"error"}', attempts == 1 ? 503 : 401);
      },
    );
    addTearDown(client.close);
    final accounts = Accounts(client);
    addTearDown(accounts.dispose);
    await accounts.restore(autoLive: true);
    expect(accounts.canResumeLive, isTrue);
    expect(accounts.profile(Site.live), isNull);
    expect(await storage.containsKey(key: key), isTrue);
    await Future.wait([accounts.resumeLive(), accounts.resumeLive()]);
    expect(attempts, 2);
    expect(accounts.canResumeLive, isFalse);
    expect(accounts.issue(Site.live), contains('过期'));
    expect(await storage.containsKey(key: key), isFalse);
    expect(client.liveToken, isNull);
  });

  test('不保存登录时清除旧账号，主站登录和直播登录互不覆盖', () async {
    FlutterSecureStorage.setMockInitialValues({key: 'previous-live'});
    final client = fakeApi(
      handler: (req) async =>
          response(req.url.path == '/api/auth/login' ? {'session_token': 'new-live'} : user),
    );
    addTearDown(client.close);
    client.token = 'main-only';
    final accounts = Accounts(client);
    addTearDown(accounts.dispose);
    await accounts.restore(autoLive: false);
    await accounts.login(Site.live, '72', 'demo-password', remember: false);
    expect(accounts.profile(Site.live)?.name, '直播用户');
    expect(client.token, 'main-only');
    expect(client.liveToken, 'new-live');
    expect(await storage.containsKey(key: key), isFalse);
  });
}
