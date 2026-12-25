import 'dart:async';

import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:sekiya/data/preferences.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/l10n/strings.dart';
import 'package:sekiya/ui/account_switcher.dart';
import 'package:sekiya/ui/composer.dart';
import 'package:sekiya/ui/conversation.dart';
import 'package:sekiya/ui/core.dart';
import 'package:sekiya/ui/creator_editor.dart';
import 'package:sekiya/ui/saved_images.dart';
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
  testWidgets('窄屏大字号仍能打开评论面板、切号及发送', (t) async {
    await login(t, (req) async => null, size: const Size(320, 568));
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final shell = t.element(find.byType(Shell));
    final l = shell.l10n;
    unawaited(writeComment(shell, const Entry(kind: Kind.video, id: '1', title: '视频')));
    await t.pumpAndSettle();
    final field = find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField));
    await t.enterText(field, '测试');
    await t.pumpAndSettle();
    await t.ensureVisible(find.byTooltip(l.stickers));
    await t.tap(find.byTooltip(l.stickers));
    await t.pumpAndSettle();
    expect(find.byType(StickerPicker), findsOneWidget);
    expect(find.byTooltip(l.switchAccount).hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.send_rounded).hitTestable(), findsOneWidget);
  });
  for (final chat in [false, true]) {
    testWidgets('${chat ? "私信" : "评论"}：面板先挂载，键盘收起时工具栏不跳动，保留选区', (t) async {
      var uploads = 0;
      await login(t, (req) async {
        if (req.url.path == '/api/image/upload') uploads++;
        if (req.url.path.startsWith('/api/im/')) return response({'message_list': <Object>[]});
        return null;
      }, size: const Size(320, 700));
      final shell = t.element(find.byType(Shell));
      final l = shell.l10n;
      shell.read<Shelf>().toggleImage(image, sticker: true);
      if (chat) {
        unawaited(openConversation(shell, '42', '橘子', ''));
      } else {
        unawaited(writeComment(shell, const Entry(kind: Kind.video, id: '1', title: '视频')));
      }
      await t.pumpAndSettle();
      final editor = find.descendant(
        of: find.byType(chat ? Conversation : BottomSheet),
        matching: find.byType(TextField),
      );
      await t.enterText(editor, '前中后');
      final field = t.widget<TextField>(editor);
      field.controller!.selection = const TextSelection(baseOffset: 1, extentOffset: 2);
      t.view.viewInsets = const FakeViewPadding(bottom: 260);
      await t.pumpAndSettle();
      final stickers = find.byTooltip(l.stickers);
      final accounts = find.byTooltip(l.switchAccount);
      final y = t.getCenter(stickers).dy;
      expect(t.getCenter(find.byTooltip(l.insertImage)).dy, y);
      if (chat) {
        expect(accounts, findsNothing);
      } else {
        expect(t.getCenter(accounts).dy, y);
      }
      await t.tap(stickers);
      expect(field.focusNode!.hasFocus, isTrue);
      await t.pump();
      expect(find.byType(StickerPicker), findsOneWidget);
      await t.pumpAndSettle();
      expect(field.focusNode!.hasFocus, isFalse);
      for (final inset in [260.0, 180.0, 60.0, 0.0]) {
        t.view.viewInsets = FakeViewPadding(bottom: inset);
        await t.pumpAndSettle();
        expect(t.getCenter(stickers).dy, closeTo(y, 1), reason: '键盘高度 $inset');
      }
      await t.tap(find.descendant(of: find.byType(StickerPicker), matching: find.byType(Photo)));
      await t.pumpAndSettle();
      expect(field.controller!.text, '前![]($image)后');
      expect(uploads, 0);
      if (!chat) {
        await t.tap(accounts);
        await t.pumpAndSettle();
        expect(find.byType(AccountSwitcher), findsOneWidget);
        expect(find.byType(StickerPicker), findsNothing);
      }
      await t.binding.handlePopRoute();
      await t.pump();
      await t.pump(const Duration(milliseconds: 32));
      expect(find.byType(StickerPicker), findsNothing);
      expect(find.byType(AccountSwitcher), findsNothing);
      expect(editor, findsOneWidget);
      expect(field.focusNode!.hasFocus, isTrue);
      expect(t.testTextInput.isVisible, isTrue);
      for (final inset in [0.0, 60.0, 180.0, 260.0]) {
        t.view.viewInsets = FakeViewPadding(bottom: inset);
        await t.pump(const Duration(milliseconds: 24));
        expect(t.getCenter(stickers).dy, closeTo(y, 1), reason: '恢复键盘高度 $inset');
      }
      await t.pump(const Duration(milliseconds: 650));
      expect(t.getCenter(stickers).dy, closeTo(y, 1));
      await t.tap(stickers);
      await t.pumpAndSettle();
      t.view.viewInsets = FakeViewPadding.zero;
      await t.pump();
      await t.tap(stickers);
      await t.pump();
      await t.pump(const Duration(milliseconds: 32));
      expect(t.testTextInput.isVisible, isTrue);
      expect(t.getCenter(stickers).dy, closeTo(y, 1));
      // An external keyboard may leave the inset at zero.
      await t.pump(const Duration(milliseconds: 650));
      expect(t.getCenter(stickers).dy, greaterThan(y + 200));
    });
  }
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
