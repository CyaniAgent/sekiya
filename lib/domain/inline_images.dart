import 'package:markdown/markdown.dart' as md;

import 'content.dart';

/// Some OTTOhub clients escape the parentheses of Markdown image links.
/// Keep these local to the image syntax; ordinary Markdown escapes are significant.
const _imagePattern =
    r'!\[([^\]\n]*)\](\\?)\(\s*<?(https://(?:[^\s()<>\\]|\([^()\s]*\))+)>?(?:[ \t]+"[^"\n]*")?\s*(\\?)\)';
final _image = RegExp(_imagePattern, caseSensitive: false);

/// Recognizes old chat attachments within Markdown, without splitting the
/// document or interpreting literal image syntax inside code.
class EscapedChatImageSyntax extends md.InlineSyntax {
  EscapedChatImageSyntax() : super(_imagePattern, startCharacter: 0x21, caseSensitive: false);

  @override
  bool tryMatch(md.InlineParser parser, [int? startMatchPos]) {
    final start = startMatchPos ?? parser.pos;
    if (parser.source.codeUnitAt(start) != 0x21) return false;
    final match = pattern.matchAsPrefix(parser.source, start);
    if (match == null || (match[2]!.isEmpty && match[4]!.isEmpty)) return false;
    if (webUri(match[3]) == null) return false;
    return super.tryMatch(parser, start);
  }

  @override
  bool onMatch(md.InlineParser parser, Match match) {
    parser.addNode(
      md.Element.empty('img')
        ..attributes['alt'] = match[1]!
        ..attributes['src'] = match[3]!,
    );
    return true;
  }
}

class InlineImages {
  InlineImages(this.source) {
    if (!source.contains('![')) return;
    for (final match in _image.allMatches(source)) {
      final uri = webUri(match[3]);
      if (uri == null) continue;
      _matches.add(match);
      _urls.add(uri.toString());
    }
  }
  final String source;
  final _matches = <RegExpMatch>[];
  final _urls = <String>[];
  List<String> get urls => _urls.toSet().toList();
  bool get hasImages => _urls.isNotEmpty;

  Iterable<({String text, String? url})> get parts sync* {
    var end = 0;
    for (final (i, match) in _matches.indexed) {
      if (end < match.start) yield (text: source.substring(end, match.start), url: null);
      yield (text: match[1]!, url: _urls[i]);
      end = match.end;
    }
    if (end < source.length) yield (text: source.substring(end), url: null);
  }

  String preview({String marker = '[图片]'}) =>
      hasImages ? parts.map((part) => part.url == null ? part.text : marker).join() : source;
}
