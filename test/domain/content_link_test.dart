import 'package:flutter_test/flutter_test.dart';
import 'package:sekiya/domain/content.dart';
import 'package:sekiya/domain/content_link.dart';

void main() {
  test('官方编号、短路径、主站、静画和直播间能来回转换，去掉 URL 跟踪参数', () {
    const uuid = '0777cf40-3816-4bd3-841f-19614fc1423b';
    for (final (raw, kind, id) in [
      (' oId 0042 ', Kind.user, '42'),
      ('UID:42', Kind.user, '42'),
      ('OV12', Kind.video, '12'),
      ('ob19', Kind.post, '19'),
      ('omid5', Kind.media, '5'),
      ('/channel/2', Kind.channel, '2'),
      ('sekiya://v/3', Kind.video, '3'),
      ('https://seiga.ottohub.cn/seiga/19', Kind.image, '19'),
      ('ottohub.cn/v/42/', Kind.video, '42'),
      ('https://www.ottohub.cn/b/789?ref=12#reply', Kind.post, '789'),
      ('https://otoo.live/live/$uuid', Kind.live, uuid),
    ]) {
      final link = ContentLink.parse(raw)!;
      expect(link.kind, kind);
      expect(link.id, id);
      expect(link.url.hasQuery || link.url.hasFragment, isFalse);
      expect(ContentLink.parse(link.url.toString())!.entry.key, link.entry.key);
    }
    expect(ContentLink.parse('42'), isNull);
    expect(ContentLink.parse('42', numericVideo: true)!.kind, Kind.video);
  });

  test('不把第三方链接、无效编号和管理路径当成站内内容', () {
    for (final text in [
      'https://ottohub.cn.evil.test/v/1',
      'https://other@www.ottohub.cn/v/2',
      'https://otoo.live/settings',
      'https://api.ottohub.cn/v/2',
      '//other.example/u/4',
      'https://www.ottohub.cn/channel/2/manage',
      'https://seiga.ottohub.cn/v/1',
      'file:///v/3',
      'sekiya://delete/42',
      'OV0',
      'OID-1',
      'abcOV1',
      'OB123abc',
      'https://www.ottohub.cn/v/2%2F3',
      'https://www.ottohub.cn:1234/v/2',
    ]) {
      expect(ContentLink.parse(text), isNull, reason: text);
    }
  });

  test('保留代码和外链、含中文标点的内链只标记一次', () {
    const body = '看OV33、[作者](/u/4)，https://www.ottohub.cn/b/5。 `OV9` https://third.test/OV2';
    expect(ContentLink.matches(body).map((m) => m.link.id), ['33', '4', '5']);
    final md = ContentLink.markdown(body);
    expect(md, contains('[作者](https://www.ottohub.cn/u/4)'));
    expect(ContentLink.markdown(md), md);
  });
}
