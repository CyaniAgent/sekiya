import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/accounts.dart';

import '../support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const storage = FlutterSecureStorage();
  const profile = {
    'uid': 7,
    'username': '小满',
    'intro': '原文',
    'avatar_url': 'https://example.org/user.png',
  };
  const login = {'uid': 7, 'token': 'sample'};
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  for (final remember in [true, false]) {
    test('编辑只提交改动的字段，更新会话时遵循保持登录选项 $remember', () async {
      final edits = <Map<String, dynamic>>[];
      final api = fakeApi(
        handler: (r) async {
          if (r.method == 'PATCH') {
            edits.add(jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
            return response({'uid': 7, 'username': '新名字', 'new_token': 'updated'});
          }
          return response(r.url.path == '/api/auth/login' ? login : profile);
        },
      );
      final auth = Accounts(api);
      addTearDown(auth.dispose);
      await auth.login(Site.main, '7', 'local', remember: remember);
      final version = auth.sessionVersion;
      final previous = await auth.publicProfile(version);
      expect(previous, (name: '小满', intro: '原文'));
      api.chatToken = 'old-room';
      const next = (name: '新名字', intro: '原文');
      await auth.editProfile(version, previous, next);
      expect(edits.single, {'username': '新名字', 'token': 'sample'});
      expect(auth.profile(Site.main)!.name, '新名字');
      expect(api.token, 'updated');
      expect(api.chatToken, isNull);
      expect(auth.current(version), isFalse);
      expect(await storage.read(key: 'sekiya.session.main'), remember ? 'updated' : null);
      await expectLater(
        auth.editProfile(version, next, previous),
        throwsA(isA<OttohubCancelledException>()),
      );
      await auth.editProfile(auth.sessionVersion, next, (name: '新名字', intro: ''));
      expect(edits.last, {'intro': '', 'token': 'updated'});
      await auth.logout(Site.main);
      expect(await storage.read(key: 'sekiya.session.main'), isNull);
    });
  }

  test('举报和主站黑名单使用正确对象，退出后拒绝旧页面写入', () async {
    final requests = <http.Request>[];
    final api = fakeApi(
      handler: (r) async {
        requests.add(r);
        return response(switch (r.url.path) {
          '/api/auth/login' => login,
          '/api/profile' => profile,
          '/api/block/list' => {
            'user_list': [
              {'uid': 42, 'username': '成员42'},
            ],
            'total_count': 1,
          },
          '/api/block/status/42' => {'i_blocked': true},
          _ => <String, Object>{},
        });
      },
    );
    final auth = Accounts(api);
    addTearDown(auth.dispose);
    await auth.login(Site.main, '7', 'demo', remember: false);
    final version = auth.sessionVersion;
    for (final (kind, path) in [
      (ReportKind.post, '/api/moderation/blogs/54/report'),
      (ReportKind.postComment, '/api/moderation/blog-comments/54/report'),
      (ReportKind.bullet, '/api/moderation/danmakus/54/report'),
      (ReportKind.media, '/api/media/54/report'),
    ]) {
      await auth.report(version, kind, '54', ' 原因 ');
      expect(requests.last.method, 'POST');
      expect(requests.last.url.path, path);
      expect(jsonDecode(utf8.decode(requests.last.bodyBytes)), {'reason': '原因', 'token': 'sample'});
    }
    await auth.setBlocked(version, '42', blocked: true);
    expect(requests.last.url.path, '/api/block');
    expect(jsonDecode(requests.last.body), containsPair('blocked_id', '42'));
    expect(await auth.isBlocked(version, '42'), isTrue);
    final page = await auth.blockedUsers(version);
    expect(page.items.single.uid, '42');
    expect(page.more, isFalse);
    await auth.setBlocked(version, '42', blocked: false);
    expect(requests.last.method, 'DELETE');
    expect(requests.last.url.path, '/api/block/42');
    final count = requests.length;
    await expectLater(auth.setBlocked(version, '7', blocked: true), throwsFormatException);
    await expectLater(auth.report(version, ReportKind.post, '0', '原因'), throwsFormatException);
    await expectLater(auth.report(version, ReportKind.post, '42', '  '), throwsFormatException);
    await auth.logout(Site.main);
    await expectLater(
      auth.report(version, ReportKind.post, '42', '原因'),
      throwsA(isA<OttohubCancelledException>()),
    );
    expect(requests.length, count);
  });

  test('主站黑名单按原始记录数翻页，解析被屏蔽者并去重，异常响应不冒充空名单', () async {
    final pages = [
      {
        'block_list': [
          {'uid': 7, 'blocked_id': '42', 'blocked_username': '甲'},
          {
            'id': 89,
            'blocked_user': {'uid': 43, 'username': '乙'},
          },
          {'uid': 7, 'blocked_id': '42', 'blocked_username': '甲'},
          {'id': 103},
        ],
        'total_count': 5,
      },
      {'block_list': <Object>[]},
      {'wrong_list': <Object>[]},
      {
        'user_list': [
          {'uid': '0'},
        ],
      },
    ];
    final offsets = <String?>[];
    final api = fakeApi(
      handler: (r) async {
        if (r.url.path == '/api/auth/login') return response(login);
        if (r.url.path == '/api/profile') return response(profile);
        expect(r.url.path, '/api/block/list');
        expect(r.url.queryParameters['num'], '10');
        offsets.add(r.url.queryParameters['offset']);
        return response(pages.removeAt(0));
      },
    );
    final auth = Accounts(api);
    addTearDown(auth.dispose);
    await auth.login(Site.main, '7', 'sample', remember: false);
    final version = auth.sessionVersion;
    final first = await auth.blockedUsers(version);
    expect(first.items.map((p) => (p.uid, p.name)), [('42', '甲'), ('43', '乙')]);
    expect(first.more, isTrue);
    final last = await auth.blockedUsers(version, offset: first.next);
    expect(offsets, ['0', '4']);
    expect(last.more, isFalse);
    expect(last.items, isEmpty);
    await expectLater(auth.blockedUsers(version), throwsFormatException);
    await expectLater(auth.blockedUsers(version), throwsFormatException);
  });

  test('文件临时地址失效后重新取清单，无需登录或手动刷新', () async {
    var manifest = 0;
    final api = fakeApi(
      handler: (r) async => response({
        'documents': {'privacy_policy_url': 'https://file.ottohub.cn/privacy?v=${++manifest}'},
      }),
    );
    final auth = Accounts(api);
    addTearDown(auth.dispose);
    final result = await http.runWithClient(
      () => auth.document(ServiceDocument.privacy),
      () => MockClient((r) async {
        if (r.url.queryParameters['v'] == '1') return http.Response('expired', 403);
        return http.Response.bytes(utf8.encode('# 隐私政策'), 200);
      }),
    );
    expect(manifest, 2);
    expect(result, (markdown: '# 隐私政策', fromDownloadCenter: false));
  });

  test('文件下载异常时标明下载中心版本，拒绝 HTML 页面，审核规范无替代文件', () async {
    var downloads = 0;
    final api = fakeApi(
      handler: (r) async {
        expect(r.url.queryParameters.containsKey('token'), isFalse);
        if (r.url.path == '/api/data') {
          downloads++;
          expect(r.url.host, 'download.ottohub.cn');
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'legal': {
                  'hub': {'userAgreement': '# 协议', 'privacyPolicy': '# 隐私'},
                },
              }),
            ),
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return response({
          'documents': {
            'terms_of_service_url': 'https://file.ottohub.cn/terms',
            'privacy_policy_url': 'https://file.ottohub.cn/privacy',
            'platform_content_review_specification_url': 'https://file.ottohub.cn/rules',
          },
        });
      },
    );
    api.token = 'sample';
    final auth = Accounts(api);
    addTearDown(auth.dispose);
    Future<DocumentBody> read(ServiceDocument type) => http.runWithClient(
      () => auth.document(type),
      () => MockClient((r) async {
        if (r.url.path == '/terms') throw http.ClientException('offline');
        return http.Response('<!DOCTYPE html><html>bad gateway</html>', 200);
      }),
    );
    expect(await read(ServiceDocument.terms), (markdown: '# 协议', fromDownloadCenter: true));
    expect(await read(ServiceDocument.privacy), (markdown: '# 隐私', fromDownloadCenter: true));
    await expectLater(read(ServiceDocument.content), throwsFormatException);
    expect(downloads, 2);
  });

  test('平台协议限定 HTTPS、主机和端口，拒绝重定向或超长响应，文档请求不携带凭据', () async {
    var url = '';
    var status = 200;
    var text = '平台规则';
    var reads = 0;
    final api = fakeApi(
      handler: (r) async => response({
        'documents': {'platform_content_review_specification_url': url},
      }),
    );
    final auth = Accounts(api);
    addTearDown(auth.dispose);
    api.token = 'sample';
    Future<String> read() => http.runWithClient(
      () async => (await auth.document(ServiceDocument.content)).markdown,
      () => MockClient((r) async {
        reads++;
        expect(r.followRedirects, isFalse);
        expect(r.headers.containsKey('authorization'), isFalse);
        return http.Response.bytes(utf8.encode(text), status);
      }),
    );
    for (final value in [
      'http://ottohub.cn/rules',
      'https://ottohub.cn.example.test/rules',
      'https://me@ottohub.cn/p',
      'https://ottohub.cn:444/p',
      'file:///rules',
    ]) {
      url = value;
      await expectLater(read(), throwsFormatException);
    }
    expect(reads, 0);
    url = 'https://www.ottohub.cn/rules';
    expect(await read(), '平台规则');
    status = 302;
    await expectLater(read(), throwsFormatException);
    status = 200;
    text = 'x' * (2 * 1024 * 1024 + 1);
    await expectLater(read(), throwsFormatException);
    expect(reads, 3);
  });
}
