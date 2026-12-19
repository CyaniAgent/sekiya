import 'package:flutter/rendering.dart' show SelectedContent;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// A single selection for the visible paragraphs of one post or message.
class ReadingSelection extends StatefulWidget {
  const ReadingSelection({
    required this.child,
    this.onReply,
    this.onRecall,
    this.fullText,
    super.key,
  });
  final Widget child;
  final String? fullText;
  final VoidCallback? onReply, onRecall;

  @override
  State<ReadingSelection> createState() => _ReadingSelectionState();
}

class _ReadingSelectionState extends State<ReadingSelection> {
  final _paragraphs = _ParagraphSelection();
  final _area = GlobalKey<SelectionAreaState>();
  String _selected = '';

  void _changed(SelectedContent? selection) {
    final wasActive = _selected.isNotEmpty;
    _selected = selection?.plainText ?? '';
    if (wasActive != _selected.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _paragraphs.dispose();
    super.dispose();
  }

  Widget _menu(BuildContext context, SelectableRegionState state) {
    final l = context.l10n;
    final buttons = state.contextMenuButtonItems;
    void finish(VoidCallback action) {
      state.hideToolbar();
      state.clearSelection();
      action();
    }

    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: state.contextMenuAnchors,
      buttonItems: [
        ContextMenuButtonItem(
          type: ContextMenuButtonType.copy,
          label: l.copy,
          onPressed: () {
            final value = _selected.isEmpty ? widget.fullText! : _selected;
            finish(() => Clipboard.setData(ClipboardData(text: value)));
          },
        ),
        if (widget.onReply case final reply?)
          ContextMenuButtonItem(label: l.quoteReply, onPressed: () => finish(reply)),
        if (widget.onRecall case final recall?)
          ContextMenuButtonItem(label: l.recall, onPressed: () => finish(recall)),
        ...buttons.where((b) => b.type != ContextMenuButtonType.copy),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final content = SelectionContainer(delegate: _paragraphs, child: widget.child);
    if (widget.fullText == null) return SelectionArea(child: content);
    return PopScope(
      canPop: _selected.isEmpty,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _selected.isNotEmpty) {
          _area.currentState?.selectableRegion
            ?..hideToolbar()
            ..clearSelection();
        }
      },
      child: SelectionArea(
        key: _area,
        onSelectionChanged: _changed,
        contextMenuBuilder: _menu,
        child: content,
      ),
    );
  }
}

class _ParagraphSelection extends StaticSelectionContainerDelegate {
  @override
  SelectedContent? getSelectedContent() {
    final buffer = StringBuffer();
    var newline = false;
    for (final part in selectables) {
      final text = part.getSelectedContent()?.plainText;
      if (text == null || text.isEmpty) continue;
      if (buffer.isNotEmpty && !newline && !text.startsWith('\n')) buffer.writeln();
      buffer.write(text);
      newline = text.endsWith('\n');
    }
    return buffer.isEmpty ? null : SelectedContent(plainText: buffer.toString());
  }
}
