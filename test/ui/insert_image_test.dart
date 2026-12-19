import 'dart:async';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/ui/composer.dart';
import 'package:sekiya/ui/conversation.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/creator_editor.dart';
import 'package:sekiya/ui/shell.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

class _Picker extends FileSelectorPlatform {
  bool cancelled = false;
  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) async => cancelled
      ? null
      : XFile.fromData(
          Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10, 0, 0, 0, 1]),
          path: 'private.png',
          mimeType: 'image/png',
        );
}

void main() {
  late _Picker picker;
  setUp(() {
    final old = FileSelectorPlatform.instance;
    picker = _Picker();
    FileSelectorPlatform.instance = picker;
    addTearDown(() => FileSelectorPlatform.instance = old);
  });

  Future<void> choose(WidgetTester t, {bool pending = false, bool post = false}) async {
    await t.tap(post ? find.text('插入图片') : find.byTooltip('插入图片'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 550));
    await t.tap(find.text('从设备选择图片'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 550));
    if (!pending) await t.pumpAndSettle();
  }

  const image = 'https://img.test/a.png';
  testWidgets('评论：取消和失败保留草稿，上传未完成时阻止快捷键发送，成功替换选区', (t) async {
    var uploads = 0, sends = 0;
    final pending = Completer<http.Response>();
    await login(t, (r) async {
      if (r.url.path == '/api/image/upload') {
        uploads++;
        return uploads == 1 ? http.Response('{"status":"error"}', 500) : pending.future;
      }
      if (r.url.path.startsWith('/api/comment/') && r.method == 'POST') sends++;
      return null;
    });
    unawaited(
      writeComment(
        t.element(find.byType(Shell)),
        const Entry(kind: Kind.video, id: '1', title: '视频'),
      ),
    );
    await t.pumpAndSettle();
    final editor = find.widgetWithText(TextField, '我觉得人与人之间的交流要多点善意吧');
    await t.enterText(editor, '前中后');
    final field = t
        .widget<TextField>(
          find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)),
        )
        .controller!;
    picker.cancelled = true;
    await choose(t);
    expect(uploads, 0);
    picker.cancelled = false;
    await choose(t);
    expect(field.text, '前中后');
    expect(uploads, 1);
    field.selection = const TextSelection(baseOffset: 1, extentOffset: 2);
    await choose(t, pending: true);
    expect(find.byTooltip('取消插入图片'), findsOneWidget);
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(sends, 0);
    pending.complete(response({'image_url': image}));
    await t.pumpAndSettle();
    expect(field.text, '前![]($image)后');
    expect(field.selection.baseOffset, field.text.length - 1);
    expect(uploads, 2);
    expect(sends, 0);
  });

  for (final post in [false, true]) {
    testWidgets('${post ? "动态" : "私信"}插图支持顶层 image_url，无需发送或发布', (t) async {
      var sent = false;
      await login(t, (req) async {
        if (req.url.path == '/api/image/upload') {
          return http.Response('{"image_url":"$image"}', 200);
        }
        if (req.url.path.startsWith('/api/im/')) {
          if (req.method == 'POST') sent = true;
          return response({'message_list': <Object>[]});
        }
        if (req.url.path == '/api/blog/submit') sent = true;
        return null;
      });
      final context = t.element(find.byType(Shell));
      if (post) {
        openPage<void>(context, const CreatorEditor(owner: '7', video: false, cloud: false));
      } else {
        unawaited(openConversation(context, '42', '橘子', ''));
      }
      await t.pumpAndSettle();
      await choose(t, post: post);
      expect(find.text('![]($image)'), findsOneWidget);
      expect(sent, isFalse);
    });
  }
}
