import 'dart:convert';
import 'dart:ui' as ui;

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/profile_editor.dart';
import 'package:sekiya/ui/profile_images.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';

class _ImagePicker extends FileSelectorPlatform {
  _ImagePicker(this.png);

  final Uint8List png;
  bool cancel = false;

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => cancel ? null : XFile.fromData(png, path: 'personal.png', mimeType: 'image/png');
}

void main() {
  testWidgets('资料图片分别预览和提交，失败保留选择，成功后刷新公开头像', (t) async {
    FlutterSecureStorage.setMockInitialValues({});
    final originalPicker = FileSelectorPlatform.instance;
    final png = (await t.runAsync(() async {
      final recorder = ui.PictureRecorder();
      ui.Canvas(recorder).drawColor(const ui.Color(0xff336699), ui.BlendMode.src);
      final picture = recorder.endRecording();
      final image = await picture.toImage(16, 12);
      try {
        return (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
      } finally {
        image.dispose();
        picture.dispose();
      }
    }))!;
    final picker = _ImagePicker(png);
    FileSelectorPlatform.instance = picker;
    addTearDown(() => FileSelectorPlatform.instance = originalPicker);
    final writes = <http.Request>[];
    var avatar = 'https://example.org/old.png';
    var failHorizontal = true;
    final client = fakeApi(
      handler: (r) async {
        final path = r.url.path;
        if (path.startsWith('/api/profile/') && r.method == 'POST') {
          writes.add(r);
          if (path.endsWith('/avatar')) avatar = 'https://example.org/new.png';
          if (path.endsWith('/cover-h') && failHorizontal) {
            failHorizontal = false;
            return http.Response('{"status":"error"}', 503);
          }
          return response({});
        }
        return response(switch (path) {
          '/api/auth/login' => {'uid': 7, 'token': 'sample'},
          '/api/profile' || '/api/user/7' => {'uid': 7, 'username': '小满', 'avatar_url': avatar},
          _ => {
            'video_list': [video(1)],
          },
        });
      },
    );
    await mountApp(t, client: client, size: const Size(440, 920));
    final shell = t.element(find.byType(Shell));
    final auth = shell.read<Accounts>();
    await auth.login(Site.main, '7', 'password', remember: false);
    await t.pumpAndSettle();
    final editing = openPage<bool>(shell, const ProfileEditor());
    await t.pumpAndSettle();
    Future<void> tap(String label) async {
      final button = find.text(label);
      await t.ensureVisible(button);
      await t.tap(button);
      await t.pumpAndSettle();
    }

    await tap('头像与空间封面');
    expect(find.byType(ProfileImagesPage), findsOneWidget);
    picker.cancel = true;
    await tap('头像');
    expect(find.text('提交图片'), findsNothing);
    expect(writes, isEmpty);
    picker.cancel = false;
    Future<void> stage(String title) async {
      // The local preview probes the image using the real engine codec.
      final row = find.text(title);
      await t.runAsync(() async {
        await t.tap(row);
        final preview = find.text('$title预览');
        for (var i = 0; i < 100 && preview.evaluate().isEmpty; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          await t.pump();
        }
      });
      await t.pumpAndSettle();
      expect(find.text('$title预览'), findsOneWidget);
    }

    await stage('头像');
    expect(writes, isEmpty);
    await tap('取消');
    expect(writes, isEmpty);
    await stage('头像');
    await tap('提交图片');
    expect(auth.profile(Site.main)?.avatar, 'https://example.org/new.png');
    await stage('横版封面');
    await tap('提交图片');
    expect(find.textContaining('未能确认图片已提交'), findsOneWidget);
    expect(find.text('横版封面预览'), findsOneWidget);
    await tap('提交图片');
    await stage('竖版封面');
    await tap('提交图片');
    expect(writes.map((r) => r.url.path), [
      '/api/profile/avatar',
      '/api/profile/cover-h',
      '/api/profile/cover-h',
      '/api/profile/cover-v',
    ]);
    for (final r in writes) {
      expect(r.url.host, 'api.ottohub.cn');
      expect(r.url.queryParameters, isEmpty);
      expect(r.headers['content-type'], startsWith('multipart/form-data; boundary='));
      final body = latin1.decode(r.bodyBytes);
      expect(body, contains('name="token"\r\n\r\nsample'));
      expect(body, contains('name="file_jpg"; filename="image.png"'));
      expect(body, contains(latin1.decode(png)));
      expect(body, isNot(contains('personal.png')));
    }
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(ProfileEditor), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(await editing, isTrue);
    expect(t.takeException(), isNull);
  });
}
