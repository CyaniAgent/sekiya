/// The private-message quote header remains a readable Markdown blockquote
/// in other clients. IDs are conversation-local and are never opened as URLs.
class MessageQuote {
  const MessageQuote(this.id, this.preview, this.body);

  final String id, preview, body;

  static final _id = RegExp(r'^[1-9][0-9]{0,17}$');
  static final _header = RegExp(
    r'^> \[((?:\\[^\r\n]|[^\]\\\r\n])*)\]\((?:message-quote|sekiya-quote):([1-9][0-9]{0,17})\)\r?\n\r?\n',
  );
  static final _escapes = RegExp(r'[\\\[\]()*_`<>!#~]');

  static String write(String id, String preview, String body) {
    final line = preview.replaceAll(RegExp(r'[\r\n]+'), ' ').trim();
    final label = line.replaceAllMapped(_escapes, (match) => '\\${match[0]}');
    if (!_id.hasMatch(id)) return '> $label\n\n$body';
    return '> [$label](message-quote:$id)\n\n$body';
  }

  static MessageQuote? parse(String text) {
    final match = _header.firstMatch(text);
    if (match == null) return null;
    final label = match[1]!.replaceAllMapped(RegExp(r'\\(.)'), (match) => match[1]!);
    return MessageQuote(match[2]!, label, text.substring(match.end));
  }
}
