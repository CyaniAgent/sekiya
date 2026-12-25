import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/app_updates.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/ui/about.dart';
import 'package:sekiya/ui/app_update_dialog.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/settings.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

const _channel = MethodChannel('dev.skono.sekiya/updates');

class _Updates extends AppUpdates {
  _Updates(this.host)
    : super(
        client: () => MockClient(host.fetch),
        cache: () async => throw const FileSystemException('Test cache unavailable'),
      );
  final _Host host;

  @override
  Future<void> download(AppRelease release, ValueChanged<int> progress) async {
    host.downloads++;
    progress(2);
    await host.waitForDownload?.future;
    progress(release.size);
  }

  @override
  void cancel() => host.cancelled = true;
}

class _Host {
  final requests = <Uri>[];
  int downloads = 0;
  bool valid = true, allowed = false, cancelled = false, offline = false, current = false;
  Completer<void>? waitForCheck, waitForDownload;
  final calls = <String>[];
  final digest = 'b' * 64;

  Future<http.Response> fetch(http.Request request) async {
    requests.add(request.url);
    if (waitForCheck != null) await waitForCheck!.future;
    if (offline) return http.Response('', 503);
    return http.Response.bytes(
      utf8.encode(
        jsonEncode({
          'tag_name': current ? 'v0.1.8' : 'v1.0.0',
          'draft': false,
          'prerelease': false,
          'body': '更新说明',
          'assets': [
            {
              'name': 'Sekiya-mobile-1.0.0-universal.apk',
              'size': 4,
              'digest': 'sha256:$digest',
              'state': 'uploaded',
            },
          ],
        }),
      ),
      200,
    );
  }

  Future<BuildContext> mount(WidgetTester t, {bool tv = false}) async {
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    final messenger = t.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.method);
      if (call.method == 'info') {
        return {'version': '0.1.8', 'tv': tv, 'abi': 'universal'};
      }
      if (call.method == 'permission') {
        allowed = true;
        return null;
      }
      expect(call.arguments, {'version': '1.0.0', 'size': 4, 'digest': digest});
      if (!valid) throw PlatformException(code: 'invalid');
      if (call.method == 'verify') return 'verified';
      if (call.method == 'install') return allowed ? 'opened' : 'permission';
      throw StateError('Unexpected method');
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    await mountApp(t, tv: tv, size: tv ? null : const Size(320, 600));
    unawaited(
      openPage<void>(
        t.element(find.byType(Shell)),
        Provider<AppUpdates>.value(value: _Updates(this), child: const AboutSekiya()),
      ),
    );
    await t.pumpAndSettle();
    return t.element(find.byType(AboutSekiya));
  }
}

Future<void> _tap(WidgetTester t, String title) async {
  final target = find.text(title);
  await t.ensureVisible(target);
  await t.tap(target);
  await t.pumpAndSettle();
}

void main() {
  testWidgets('设置搜索更新可直达关于页，不触发网络检查', (t) async {
    await mountApp(t);
    unawaited(openPage<void>(t.element(find.byType(Shell)), const SettingsPage()));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('搜索设置'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, '更新');
    await t.pumpAndSettle();
    await _tap(t, '关于 Sekiya');
    expect(find.text('检查更新'), findsOneWidget);
    expect(find.text('自动检查更新'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('手动检查不受开关限制；稍后不下载，校验后等待授权并再次点击才安装', (t) async {
    final host = _Host();
    final ctx = await host.mount(t);
    expect(find.textContaining('0.1.8'), findsOneWidget);
    await _tap(t, '自动检查更新');
    expect(ctx.read<Preferences>().on(Option.autoCheckUpdates), isFalse);
    await _tap(t, '检查更新');
    expect(find.text('更新说明'), findsOneWidget);
    await _tap(t, '稍后再说');
    expect(host.downloads, 0);
    await _tap(t, '检查更新');
    await _tap(t, '下载更新');
    expect(host.calls.last, 'verify');
    expect(host.calls, isNot(contains('install')));
    await _tap(t, '安装更新');
    await _tap(t, '前往授权');
    expect(host.calls.last, 'permission');
    await _tap(t, '安装更新');
    expect(host.calls.last, 'install');
    expect(host.downloads, 1);
    expect(host.requests.map((uri) => uri.host), ['api.github.com', 'api.github.com']);
  });

  testWidgets('电视版手动检查失败可重试，最新版本不提供下载', (t) async {
    final host = _Host()..offline = true;
    await host.mount(t, tv: true);
    await _tap(t, '检查更新');
    expect(find.text('复制发布页链接'), findsOneWidget);
    host.offline = false;
    host.current = true;
    await _tap(t, '重试');
    expect(find.text('已是最新正式版'), findsOneWidget);
    expect(host.downloads, 0);
  });

  testWidgets('安装包不符时阻止安装，重试后才再次交给系统校验', (t) async {
    final host = _Host()..valid = false;
    await host.mount(t);
    await _tap(t, '检查更新');
    await _tap(t, '下载更新');
    expect(find.textContaining('校验未通过'), findsOneWidget);
    expect(find.text('安装更新'), findsNothing);
    host.valid = true;
    await _tap(t, '重试');
    expect(find.text('安装更新'), findsOneWidget);
    expect(host.downloads, 2);
    expect(host.calls, isNot(contains('install')));
  });

  testWidgets('自动检查跳过无痕，等待期间切回无痕也不弹窗', (t) async {
    final host = _Host()..waitForCheck = Completer<void>();
    final ctx = await host.mount(t);
    final prefs = ctx.read<Preferences>();
    prefs.toggle(Option.privateMode, true);
    await checkForUpdates(ctx, automatic: true);
    expect(host.requests, isEmpty);
    prefs.toggle(Option.privateMode, false);
    final attempt = checkForUpdates(ctx, automatic: true);
    await t.pump();
    expect(host.requests, hasLength(1));
    prefs.toggle(Option.privateMode, true);
    host.waitForCheck!.complete();
    await t.pump();
    await attempt;
    await t.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    prefs.toggle(Option.privateMode, false);
    await checkForUpdates(ctx, automatic: true);
    expect(host.requests, hasLength(1));
  });

  for (final back in [false, true]) {
    testWidgets('自动只提示，${back ? "系统返回" : "点击取消"}后即使传输迟到也不进入校验或安装', (t) async {
      final host = _Host()..waitForDownload = Completer<void>();
      final ctx = await host.mount(t);
      final checking = checkForUpdates(ctx, automatic: true);
      await t.pumpAndSettle();
      expect(find.text('更新说明'), findsOneWidget);
      expect(host.downloads, 0);
      await t.tap(find.text('下载更新'));
      await t.pump();
      expect(find.textContaining('50%'), findsOneWidget);
      if (back) {
        await t.binding.handlePopRoute();
      } else {
        await t.tap(find.text('取消'));
      }
      // The download finishes while the route is still animating out.
      host.waitForDownload!.complete();
      await t.pump();
      expect(host.cancelled, isTrue);
      await t.pumpAndSettle();
      await checking;
      expect(find.byType(AlertDialog), findsNothing);
      expect(host.calls, isNot(contains('verify')));
      expect(host.calls, isNot(contains('install')));
    });
  }
}
