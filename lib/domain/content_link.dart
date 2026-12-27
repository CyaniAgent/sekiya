import 'content.dart';

/// Only public detail routes are navigable. Never forward an incoming query,
/// fragment or arbitrary host to the player or API.
class ContentLink {
  const ContentLink._(this.kind, this.id);
  final Kind kind;
  final String id;

  static final _code = RegExp(r'^(oid|uid|ov|vid|ob|omid)[ :：#]*(\d{1,18})$', caseSensitive: false);
  static final _number = RegExp(r'^\d{1,18}$');
  static final _room = RegExp(
    r'^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$',
    caseSensitive: false,
  );
  static final _bareHost = RegExp(
    r'^(?:(?:www\.|seiga\.)?ottohub\.cn|otoo\.live)/',
    caseSensitive: false,
  );
  static const _paths = {
    'v': Kind.video,
    'b': Kind.post,
    'u': Kind.user,
    'channel': Kind.channel,
    'media': Kind.media,
    'seiga': Kind.image,
    'live': Kind.live,
  };

  static ContentLink? of(Kind kind, String id) {
    if (!_paths.containsValue(kind)) return null;
    if (kind == Kind.live) return _room.hasMatch(id) ? ContentLink._(kind, id) : null;
    if (!_number.hasMatch(id)) return null;
    final canonical = id.replaceFirst(RegExp('^0+'), '');
    return canonical.isEmpty ? null : ContentLink._(kind, canonical);
  }

  static ContentLink? parse(String raw, {bool numericVideo = false}) {
    final text = raw.trim();
    if (text.isEmpty || text.length > 4096 || text.contains('\\')) return null;
    if (numericVideo && _number.hasMatch(text)) return of(Kind.video, text);
    final code = _code.firstMatch(text);
    if (code != null) {
      final kind = switch (code[1]!.toLowerCase()) {
        'oid' || 'uid' => Kind.user,
        'ob' => Kind.post,
        'omid' => Kind.media,
        _ => Kind.video,
      };
      return of(kind, code[2]!);
    }
    if (text.contains(RegExp(r'\s'))) return null;
    final uri = Uri.tryParse(_bareHost.hasMatch(text) ? 'https://$text' : text);
    if (uri == null || uri.hasPort || uri.userInfo.isNotEmpty || uri.authority.contains('@')) {
      return null;
    }
    final relative = !uri.hasScheme && !uri.hasAuthority && text.startsWith('/');
    final custom = uri.isScheme('sekiya');
    if (!relative && !custom && !uri.isScheme('https') && !uri.isScheme('http')) return null;

    final path = uri.path;
    if (path.contains('%') || path.contains('//')) return null;
    final parts = [if (custom) uri.host, ...path.split('/').where((s) => s.isNotEmpty)];
    if (!custom && !relative) {
      switch (uri.host) {
        case 'otoo.live':
          if (parts.length == 1) {
            return of(Kind.live, parts.first);
          }
          if (parts.firstOrNull != 'live') return null;
        case 'seiga.ottohub.cn':
          if (parts.firstOrNull != 'seiga') return null;
        case 'ottohub.cn' || 'www.ottohub.cn':
          if (parts.firstOrNull == 'live' || parts.firstOrNull == 'seiga') return null;
        default:
          return null;
      }
    }
    if (parts.length != 2) return null;
    final kind = _paths[parts.first];
    return kind == null ? null : of(kind, parts.last);
  }

  String get path => _paths.entries.firstWhere((p) => p.value == kind).key;
  Uri get url => switch (kind) {
    Kind.live => Uri.https('otoo.live', '/$id'),
    Kind.image => Uri.https('seiga.ottohub.cn', '/seiga/$id'),
    _ => Uri.https('www.ottohub.cn', '/$path/$id'),
  };
  String get label => switch (kind) {
    Kind.user => '用户 OID$id',
    Kind.video => '视频 OV$id',
    Kind.post => '动态 OB$id',
    Kind.media => '素材 OMID$id',
    Kind.channel => '频道 $id',
    Kind.image => '静画 $id',
    Kind.live => '直播间 $id',
    _ => throw StateError('Unsupported content'),
  };
  Entry get entry => Entry(kind: kind, id: id, title: label);

  // Consume complete URLs (including unknown hosts) and code spans before
  // looking for IDs, so an OV number inside a foreign URL isn't a local link.
  static final _token = RegExp(
    r'```[\s\S]*?```|`[^`\n]*`|!?\[[^\]\n]*\]\([^\)\n]+\)|'
    r'<?(?:https?://|sekiya://|(?<![a-z0-9_./@-])(?:(?:www\.|seiga\.)?ottohub\.cn|otoo\.live)/)'
    r'[^\s<>\[\]，。！？；、（）【】「」”《》]+>?|'
    r'(?<![a-zA-Z0-9_/@.])(?:oid|ov|ob|omid)\d{1,18}(?![a-zA-Z0-9_])',
    caseSensitive: false,
  );

  static Iterable<({int start, int end, String text, ContentLink link})> matches(
    String source,
  ) sync* {
    for (final match in _token.allMatches(source)) {
      final full = match[0]!;
      String label, target;
      if (full.startsWith('[')) {
        final split = full.indexOf('](');
        label = full.substring(1, split);
        target = full.substring(split + 2, full.length - 1);
      } else if (full.startsWith('<') && full.endsWith('>')) {
        label = target = full.substring(1, full.length - 1);
      } else {
        label = target = full.replaceFirst(RegExp(r'[.,;:!?)>]+$'), '');
      }
      final link = parse(target);
      if (link == null) continue;
      final end = full.startsWith('[') || full.startsWith('<')
          ? match.end
          : match.start + label.length;
      yield (start: match.start, end: end, text: label, link: link);
    }
  }

  static String markdown(String text) {
    final result = StringBuffer();
    var cursor = 0;
    for (final match in matches(text)) {
      result.write(text.substring(cursor, match.start));
      result.write('[${match.text}](${match.link.url})');
      cursor = match.end;
    }
    return cursor == 0 ? text : (result..write(text.substring(cursor))).toString();
  }
}
