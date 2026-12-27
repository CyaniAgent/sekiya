import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:sekiya/data/accounts.dart';
import 'package:sekiya/data/library.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const enabled = bool.fromEnvironment('SEKIYA_TEST_DANMAKU');
  const allowPost = bool.fromEnvironment('SEKIYA_POST_TEST_DANMAKU');
  testWidgets('在作者的专用测试视频验证 SDK 弹幕发送和回读', (tester) async {
    const id = '38378';
    const message = 'ONLY TEST - Sekiya Windows danmaku';
    final client = newClient();
    final accounts = Accounts(client);
    addTearDown(client.close);
    addTearDown(accounts.dispose);
    final video = (await client.videos.detail(id, noHistory: true)).data;
    expect(video.id, id);
    expect(video.title, '【仅用于测试】Sekiya 播放器：弹幕定位与后台听视频');
    Future<List<Danmaku>> matches() async {
      final result = await client.comments.danmaku(id);
      expect(result.status, 'success');
      expect(result.data.items.any((d) => d.id == '78960'), isTrue, reason: '缺少已知的网页测试弹幕');
      return result.data.items.where((d) => d.text == message).toList();
    }

    var items = await matches();
    if (items.isEmpty && allowPost) {
      await accounts.restore(autoLive: false);
      expect(accounts.signedIn, isTrue, reason: '发送测试弹幕需要 Sekiya 保存作者登录状态');
      expect(video.userId == accounts.owner, isTrue, reason: '仅限视频作者');
      try {
        final response = await client.comments.sendDanmaku(
          videoId: id,
          text: message,
          time: 0,
          mode: 1,
          color: 0xffffff,
          fontSize: 25,
          render: 0,
        );
        expect(response.status, 'success');
      } on OttohubApiException catch (e) {
        final code = RegExp(r'^(error_[a-z_]+|system_error)$').hasMatch(e.message)
            ? e.message
            : 'unknown';
        fail('Danmaku POST failed HTTP ${e.statusCode} $code');
      }
      items = await matches();
    }
    expect(items, hasLength(1), reason: '专用测试视频应恰好有一条匹配的 SDK 弹幕');
    final saved = items.single;
    expect(saved.time, 0);
    expect(saved.string('color'), '#ffffff');
    expect(saved.string('mode'), 'scroll');
    expect(saved.string('font_size'), '25px');
    expect(saved.id, isNotEmpty);
  }, skip: !enabled);
}
