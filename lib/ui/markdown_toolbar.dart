import 'package:material_ui/material_ui.dart';

import '../domain/markdown_edit.dart';
import '../l10n/strings.dart';

class MarkdownToolbar extends StatelessWidget {
  const MarkdownToolbar({
    required this.field,
    required this.focus,
    required this.undo,
    required this.enabled,
    required this.onChanged,
    super.key,
  });
  final TextEditingController field;
  final FocusNode focus;
  final UndoHistoryController undo;
  final bool enabled;
  final VoidCallback onChanged;

  void _apply(MarkdownEdit edit) {
    final next = edit.apply(field.value);
    focus.requestFocus();
    field.value = next;
    onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final tools = [
      (MarkdownEdit.bold, Icons.format_bold_rounded, l.mdBold),
      (MarkdownEdit.italic, Icons.format_italic_rounded, l.mdItalic),
      (MarkdownEdit.heading, Icons.title_rounded, l.mdHeading),
      (MarkdownEdit.link, Icons.link_rounded, l.mdLink),
      (MarkdownEdit.quote, Icons.format_quote_rounded, l.mdQuote),
      (MarkdownEdit.unordered, Icons.format_list_bulleted_rounded, l.mdList),
      (MarkdownEdit.ordered, Icons.format_list_numbered_rounded, l.mdOrdered),
      (MarkdownEdit.strike, Icons.strikethrough_s_rounded, l.mdStrike),
      (MarkdownEdit.code, Icons.code_rounded, l.mdCode),
      (MarkdownEdit.block, Icons.integration_instructions_outlined, l.mdBlock),
    ];
    return TextFieldTapRegion(
      child: LayoutBuilder(
        builder: (context, box) {
          final slots = (box.maxWidth / 48).floor();
          final history = slots >= 5;
          final available = slots - (history ? 2 : 0);
          final visible = available >= tools.length
              ? tools.length
              : (available - 1).clamp(0, tools.length);
          return Row(
            children: [
              for (final (action, icon, label) in tools.take(visible))
                IconButton(
                  tooltip: label,
                  icon: Icon(icon, size: 21),
                  onPressed: enabled ? () => _apply(action) : null,
                ),
              if (visible < tools.length)
                PopupMenuButton<MarkdownEdit>(
                  enabled: enabled,
                  tooltip: l.moreActions,
                  icon: const Icon(Icons.more_horiz_rounded),
                  onSelected: _apply,
                  itemBuilder: (_) => [
                    for (final (action, icon, label) in tools.skip(visible))
                      PopupMenuItem(
                        value: action,
                        child: Row(
                          children: [
                            Icon(icon, size: 20),
                            const SizedBox(width: 12),
                            Flexible(child: Text(label)),
                          ],
                        ),
                      ),
                  ],
                ),
              if (history) ...[
                const Spacer(),
                ValueListenableBuilder(
                  valueListenable: undo,
                  builder: (context, state, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l.mdUndo,
                        icon: const Icon(Icons.undo_rounded),
                        onPressed: enabled && state.canUndo ? undo.undo : null,
                      ),
                      IconButton(
                        tooltip: l.mdRedo,
                        icon: const Icon(Icons.redo_rounded),
                        onPressed: enabled && state.canRedo ? undo.redo : null,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
