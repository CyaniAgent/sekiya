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
import 'package:sekiya/player/watch.dart';
import 'package:sekiya/ui/login.dart';
import 'package:sekiya/ui/member.dart';
import 'package:sekiya/ui/profile.dart';
import 'package:sekiya/ui/shell.dart';

import 'support.dart';

Future<void> submitLogin(WidgetTester tester, {bool syncLive = false}) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, ' 72 ');
  await tester.enterText(fields.last, 'demo-password');
  if (syncLive) await tester.tap(find.text('同时登录 otoo.live'));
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

  testWidgets('勾选同步登录只输入一次，两站独立验证和保存，退出主站后还原游客记录', (tester) async {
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
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isFalse);
    await submitLogin(tester, syncLive: true);
    expect(find.text('主站用户'), findsOneWidget);
    expect(find.byType(LiveAccountTile), findsNothing);
    expect(find.text('已登录 OTTOhub 和 otoo.live'), findsOneWidget);
    expect(profileContext().read<Shelf>().queries, isEmpty);
    expect(profileContext().read<Downloads>().owner, '72');
    expect(await storage.readAll(), {mainKey: 'demo-main', key: 'demo-live'});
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
    expect(await storage.readAll(), {key: 'demo-live'});
  });

  testWidgets('播放页发起登录后继续同一视频，刷新收藏状态，不自动提交互动', (tester) async {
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
    await submitLogin(tester);
    expect(find.byType(WatchPage), findsOneWidget);
    expect(video.created, 1);
    expect(video.playing, isTrue);
    expect(find.text('已冷藏'), findsOneWidget);
    expect(requests.where((req) => req.method == 'POST').map((r) => r.url.path), [
      '/api/auth/login',
    ]);
  });

  testWidgets('从我的收藏登录后留在原页，返回仍是个人中心，默认只登录主站', (tester) async {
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
    await submitLogin(tester);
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
    final video = await mountApp(tester, size: const Size(320, 640));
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
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, isTrue);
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
    expect(tester.widget<CheckboxListTile>(check).value, isTrue);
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
    expect(await storage.readAll(), {key: 'demo-live'});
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
