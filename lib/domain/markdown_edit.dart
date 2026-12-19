import 'package:flutter/services.dart';

enum MarkdownEdit {
  bold,
  italic,
  strike,
  heading,
  quote,
  unordered,
  ordered,
  code,
  block,
  link;

  TextEditingValue apply(TextEditingValue value) {
    final text = value.text;
    final selection = value.selection;
    final start = selection.isValid ? selection.start.clamp(0, text.length) : text.length;
    final end = selection.isValid ? selection.end.clamp(start, text.length) : start;
    final chosen = text.substring(start, end);

    TextEditingValue replace(int a, int b, String result, int left, int right) {
      return TextEditingValue(
        text: text.replaceRange(a, b, result),
        selection: TextSelection(baseOffset: a + left, extentOffset: a + right),
      );
    }

    TextEditingValue wrap(String before, [String? after]) {
      final suffix = after ?? before;
      if (start >= before.length &&
          text.startsWith(before, start - before.length) &&
          text.startsWith(suffix, end)) {
        return replace(start - before.length, end + suffix.length, chosen, 0, chosen.length);
      }
      return replace(
        start,
        end,
        '$before$chosen$suffix',
        before.length,
        before.length + chosen.length,
      );
    }

    switch (this) {
      case bold:
        return wrap('**');
      case italic:
        return wrap('_');
      case strike:
        return wrap('~~');
      case code:
        return wrap(chosen.contains('`') ? '``' : '`');
      case block:
        final fence = chosen.contains('```') ? '````' : '```';
        return wrap('$fence\n', '\n$fence');
      case link:
        const url = 'https://';
        final isUrl = Uri.tryParse(chosen)?.hasAuthority == true && chosen.startsWith(url);
        if (isUrl) return replace(start, end, '[]($chosen)', 1, 1);
        final result = '[$chosen]($url)';
        final offset = chosen.isEmpty ? 1 : chosen.length + 3;
        return replace(start, end, result, offset, chosen.isEmpty ? offset : offset + url.length);
      case heading:
      case quote:
      case unordered:
      case ordered:
        final a = start == 0 ? 0 : text.lastIndexOf('\n', start - 1) + 1;
        final last = start != end && text[end - 1] == '\n' ? end - 1 : end;
        final boundary = text.indexOf('\n', last);
        final b = boundary < 0 ? text.length : boundary;
        final lines = text.substring(a, b).split('\n');
        final pattern = switch (this) {
          heading => RegExp(r'^## '),
          quote => RegExp(r'^> '),
          ordered => RegExp(r'^\d+\. '),
          _ => RegExp(r'^- '),
        };
        final clear = lines.every(pattern.hasMatch);
        final updated = [
          for (final (i, line) in lines.indexed)
            if (clear)
              line.replaceFirst(pattern, '')
            else if (this == ordered)
              '${i + 1}. $line'
            else if (this == heading)
              '## $line'
            else if (this == quote)
              '> $line'
            else
              '- $line',
        ].join('\n');
        if (start == end) {
          final caret = (start - a + updated.length - (b - a)).clamp(0, updated.length);
          return replace(a, b, updated, caret, caret);
        }
        return replace(a, b, updated, 0, updated.length);
    }
  }
}
