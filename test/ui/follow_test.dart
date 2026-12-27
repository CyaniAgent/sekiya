import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sekiya/ui/member_actions.dart';
import 'package:sekiya/ui/shell.dart';
import 'package:sekiya/ui/core.dart';

import '../support.dart';
import 'social_flow_test.dart' show login;

void main() {
  testWidgets('多处作者共用一次查询和写入，自己不显示，失败后只能重新查询', (t) async {
    int reads = 0, writes = 0;
    await login(t, (req) async {
      if (req.url.path == '/api/following/status/42') {
        reads++;
        return response({'follow_status': reads == 1 ? 1 : 2});
      }
      if (req.url.path == '/api/following/follow/42') {
        writes++;
        return response({'follow_status': writes == 1 ? 2 : 99});
      }
      return null;
    });
    openPage<void>(
      t.element(find.byType(Shell)),
      const Scaffold(
        body: Column(
          children: [FollowButton('42', '小禾'), FollowButton('42', '小禾'), FollowButton('7', '小满')],
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(reads, 1);
    expect(find.text('关注'), findsNWidgets(2));
    await t.tap(find.text('关注').first);
    await t.pumpAndSettle();
    expect(find.text('已关注'), findsNWidgets(2));
    expect(writes, 1);
    await t.tap(find.text('已关注').last);
    await t.pumpAndSettle();
    await t.tap(find.text('取消关注'));
    await t.pumpAndSettle();
    expect(find.text('重试'), findsNWidgets(2));
    await t.tap(find.text('重试').first);
    await t.pumpAndSettle();
    expect(reads, 2);
    expect(writes, 2);
    expect(find.text('已关注'), findsNWidgets(2));
  });
}
