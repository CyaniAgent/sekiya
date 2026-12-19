import 'content.dart';

/// Some OTTOhub clients escape the parentheses of Markdown image links.
/// Keep these local to the image syntax; ordinary Markdown escapes are significant.
final _image = RegExp(
  r'!\[([^\]\n]*)\]\\?\(\s*<?(https://(?:[^\s()<>\\]|\([^()\s]*\))+)>?(?:[ \t]+"[^"\n]*")?\s*\\?\)',
  caseSensitive: false,
);

class InlineImages {
  InlineImages(this.source) {
    if (!source.contains('![')) return;
    for (final match in _image.allMatches(source)) {
      final uri = webUri(match[2]);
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
