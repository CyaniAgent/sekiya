import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'reading_selection.dart';
import '../domain/content_link.dart';
import 'browse.dart';

import '../domain/inline_images.dart';
import 'gallery.dart';

/// Select text within the reading surface only, keeping parent gestures intact.
class InlineBody extends StatelessWidget {
  const InlineBody(
    this.source, {
    this.style,
    this.renderer,
    this.selectable = true,
    this.onImageMenu,
    super.key,
  });
  final String source;
  final bool selectable;
  final VoidCallback? onImageMenu;
  final TextStyle? style;
  final Widget Function(String)? renderer;
  @override
  Widget build(BuildContext context) {
    final images = InlineImages(source);
    Widget body(String text) => renderer?.call(text) ?? LinkedText(text, style: style);
    final content = !images.hasImages
        ? body(source)
        : Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              for (final part in images.parts)
                if (part.url case final String url)
                  Semantics(
                    image: true,
                    label: part.text.isEmpty ? context.l10n.viewImage : part.text,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: renderer == null ? 284 : 600),
                        child: GestureDetector(
                          onLongPress: onImageMenu,
                          onSecondaryTap: onImageMenu,
                          child: PhotoLink(url, ratio: renderer == null ? 1.45 : 1.8),
                        ),
                      ),
                    ),
                  )
                else if (part.text.trim().isNotEmpty)
                  body(part.text.trim()),
            ],
          );
    return selectable ? ReadingSelection(child: content) : content;
  }
}

class LinkedText extends StatefulWidget {
  const LinkedText(this.text, {this.style, this.maxLines, this.expandable = false, super.key});
  final String text;
  final TextStyle? style;
  final int? maxLines;
  final bool expandable;
  @override
  State<LinkedText> createState() => _LinkedTextState();
}

class _LinkedTextState extends State<LinkedText> {
  final _links = <TapGestureRecognizer>[];
  bool _expanded = false;

  @override
  void didUpdateWidget(LinkedText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text || oldWidget.maxLines != widget.maxLines) {
      _expanded = false;
    }
  }

  void _clear() {
    for (final link in _links) {
      link.dispose();
    }
    _links.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final text = widget.text;
    final spans = <TextSpan>[];
    var cursor = 0;
    for (final match in ContentLink.matches(text)) {
      final tap = TapGestureRecognizer()..onTap = () => openContentLink(context, match.link);
      _links.add(tap);
      spans.add(TextSpan(text: text.substring(cursor, match.start)));
      spans.add(
        TextSpan(
          text: match.text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontWeight: FontWeight.w600,
          ),
          recognizer: tap,
          mouseCursor: SystemMouseCursors.click,
        ),
      );
      cursor = match.end;
    }
    spans.add(TextSpan(text: text.substring(cursor)));
    final span = TextSpan(children: spans);
    Widget content(int? lines) {
      final overflow = lines == null ? null : TextOverflow.ellipsis;
      return cursor == 0
          ? Text(text, style: widget.style, maxLines: lines, overflow: overflow)
          : Text.rich(span, style: widget.style, maxLines: lines, overflow: overflow);
    }

    final limit = widget.maxLines;
    if (!widget.expandable || limit == null) return content(limit);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(
            style: DefaultTextStyle.of(context).style.merge(widget.style),
            children: spans,
          ),
          textDirection: Directionality.of(context),
          locale: Localizations.maybeLocaleOf(context),
          textScaler: MediaQuery.textScalerOf(context),
          maxLines: limit,
          ellipsis: '…',
        )..layout(maxWidth: constraints.maxWidth);
        final more = painter.didExceedMaxLines;
        painter.dispose();
        if (!more) return content(limit);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            content(_expanded ? null : limit),
            TextButton.icon(
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                visualDensity: VisualDensity.compact,
              ),
              onPressed: () => setState(() => _expanded = !_expanded),
              iconAlignment: IconAlignment.end,
              icon: Icon(
                _expanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                size: 18,
              ),
              label: Text(_expanded ? context.l10n.collapseText : context.l10n.expandText),
            ),
          ],
        );
      },
    );
  }
}
