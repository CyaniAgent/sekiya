import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/error_log.dart';
import 'package:sekiya/ui/error_log_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

OttohubErrorEvent failure({String code = 'error_color'}) => OttohubErrorEvent(
  method: 'POST',
  uri: Uri.parse('https://private.example/api/danmaku/12345?token=private&text=private'),
  attempt: 1,
  willRetry: false,
  errorType: 'OttohubApiException',
  message: 'private content',
  stackTrace: StackTrace.fromString('private stack trace'),
  statusCode: 400,
  apiCode: code,
);

void main() {
  late SharedPreferences store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = await SharedPreferences.getInstance();
  });

  test('脱敏日志按时间倒序保留最近 100 条，停用与清空状态可恢复', () async {
    final log = ErrorLog()..initialize(store);
    for (var i = 0; i < 101; i++) {
      log.recordPlayer(PlayerFailure.initialization);
    }
    log.recordRequest(failure());
    log.recordRequest(failure(code: 'private'));
    log.recordRuntime(StateError('private'), framework: false);
    await Future<void>.delayed(Duration.zero);
    final restored = ErrorLog()..initialize(store);
    expect(restored.entries, hasLength(100));
    expect(restored.entries.first, contains('Dart · StateError'));
    expect(restored.entries[2], contains('POST /api/danmaku · HTTP 400 · error_color'));
    expect(restored.entries.join(), isNot(contains('private')));
    expect(restored.entries.join(), isNot(contains('/12345')));
    restored.setEnabled(false);
    restored.clear();
    await Future<void>.delayed(Duration.zero);
    final disabled = ErrorLog()..initialize(store);
    disabled.recordRequest(failure());
    expect(disabled.enabled, isFalse);
    expect(disabled.entries, isEmpty);
  });

  testWidgets('错误日志只复制脱敏记录，清空前需要确认', (tester) async {
    final log = ErrorLog.instance..initialize(store);
    log.recordRequest(failure());
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map<Object?, Object?>)['text'] as String?;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await tester.pumpWidget(const MaterialApp(home: ErrorLogPage()));
    expect(find.textContaining('error_color'), findsOneWidget);
    await tester.tap(find.byTooltip('复制'));
    await tester.pumpAndSettle();
    expect(copied, log.entries.single);
    expect(copied, isNot(contains('private')));
    await tester.tap(find.byTooltip('清空'));
    await tester.pumpAndSettle();
    expect(log.entries, isNotEmpty);
    await tester.tap(find.widgetWithText(FilledButton, '清空'));
    await tester.pumpAndSettle();
    expect(find.text('暂无错误记录'), findsOneWidget);
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(log.enabled, isFalse);
  });
}
