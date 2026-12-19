import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'unread_badge.dart';
import '../l10n/strings.dart';
import 'reading_selection.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/inline_images.dart';
import 'inline_body.dart';
import 'core.dart';

String _stamp(BuildContext context, String raw) {
  final n = int.tryParse(raw);
  if (n == null) return context.l10n.dateText(raw);
  if (n <= 0 || n > 8640000000000000) return '';
  final time = DateTime.fromMillisecondsSinceEpoch(n < 1000000000000 ? n * 1000 : n);
  return context.l10n.dateText(time.toIso8601String());
}

class MessageRow extends StatelessWidget {
  const MessageRow(
    this.item,
    this.feed, {
    this.open,
    this.onReply,
    this.onRecall,
    this.selected = false,
    this.autofocus = false,
    super.key,
  });
  final Entry item;
  final Feed feed;
  final VoidCallback? open, onReply, onRecall;
  final bool autofocus, selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant);
    final date = _stamp(context, item.when);
    final name = item.title.isNotEmpty ? item.title : context.l10n.accountNumber(item.uid);
    if (feed == Feed.inbox) {
      final prefs = context.watch<Preferences>();
      final preview = prefs.on(Option.messagePreview) && !prefs.on(Option.privateMode);
      return ListTile(
        selected: selected,
        selectedTileColor: c.secondaryContainer,
        selectedColor: c.onSecondaryContainer,
        autofocus: autofocus,
        onTap: open,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: UnreadBadge(count: item.unread, child: Avatar(item.avatar, size: 46)),
        title: LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxWidth < MediaQuery.textScalerOf(context).scale(192);
            final stamp = Text(date, style: label, maxLines: 1, overflow: TextOverflow.ellipsis);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: item.unread > 0 ? FontWeight.bold : null,
                        ),
                      ),
                    ),
                    if (!compact && date.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: BoxConstraints(maxWidth: box.maxWidth * .48),
                        child: stamp,
                      ),
                    ],
                  ],
                ),
                if (item.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    preview ? InlineImages(item.description).preview() : context.l10n.messageHidden,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                  ),
                ],
                if (compact && date.isNotEmpty) stamp,
              ],
            );
          },
        ),
      );
    }
    final conversation = feed == Feed.conversation;
    final own = conversation && item.uid == context.select<Accounts, String>((a) => a.owner);
    final system = feed == Feed.notices;
    final align = own ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    Widget body([VoidCallback? onImageMenu]) => InlineBody(
      onImageMenu: onImageMenu,
      item.description,
      selectable: !conversation,
      style: theme.textTheme.bodyMedium?.copyWith(
        height: 1.52,
        color: own ? c.onPrimaryContainer : c.onSurface,
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        textDirection: own ? TextDirection.rtl : TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (system)
            CircleAvatar(
              radius: 19,
              backgroundColor: c.tertiaryContainer,
              child: Icon(Icons.notifications_outlined, size: 20, color: c.onTertiaryContainer),
            )
          else
            Avatar(item.avatar, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: align,
              children: [
                if (!conversation) ...[
                  Row(
                    children: [
                      if (item.unread > 0) ...[
                        Badge(backgroundColor: c.error, smallSize: 9),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(color: c.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                ],
                if (conversation)
                  _MessageBubble(
                    text: item.description,
                    own: own,
                    onReply: onReply,
                    onRecall: own ? onRecall : null,
                    child: body,
                  )
                else
                  body(),
                if (item.sourceTitle.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      context.l10n.messageSource(item.sourceTitle),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: label,
                    ),
                  ),
                if (date.isNotEmpty || own)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (date.isNotEmpty) Text(date, style: label),
                        if (own)
                          Tooltip(
                            message: item.readByPeer ? context.l10n.read : context.l10n.sent,
                            child: Icon(
                              item.readByPeer ? Icons.done_all_rounded : Icons.done_rounded,
                              size: 17,
                              color: item.readByPeer ? c.primary : c.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.text,
    required this.own,
    required this.child,
    required this.onReply,
    required this.onRecall,
  });

  final String text;
  final bool own;
  final Widget Function(VoidCallback) child;
  final VoidCallback? onReply, onRecall;

  Future<void> _open(BuildContext context) async {
    final box = context.findRenderObject()! as RenderBox;
    final overlay = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final bounds = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    final c = Theme.of(context).colorScheme;
    const gap = 6.0;
    final rowHeight = (MediaQuery.textScalerOf(context).scale(14) * 1.5 + 16).clamp(48.0, 120.0);
    final height = 16 + rowHeight * (onRecall == null ? 2 : 3);
    final below = overlay.size.height - MediaQuery.paddingOf(context).bottom - bounds.bottom;
    final above = bounds.top - MediaQuery.paddingOf(context).top;
    final y = below >= height + gap + 8 || below > above
        ? bounds.bottom + gap
        : bounds.top - height - gap;
    final anchor = Offset(own ? bounds.right : bounds.left, y);
    PopupMenuItem<_Action> option(
      _Action action,
      IconData icon,
      String label, {
      bool enabled = true,
    }) {
      final color = action == _Action.recall ? c.error : null;
      return PopupMenuItem(
        value: action,
        height: rowHeight,
        enabled: enabled,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 12),
            Flexible(
              child: Text(label, style: TextStyle(color: color)),
            ),
          ],
        ),
      );
    }

    final choice = await showMenu<_Action>(
      context: context,
      requestFocus: true,
      semanticLabel: context.l10n.messageActions,
      position: RelativeRect.fromRect(anchor & Size.zero, Offset.zero & overlay.size),
      constraints: const BoxConstraints(minWidth: 148, maxWidth: 280),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      elevation: 3,
      shadowColor: c.shadow.withValues(alpha: .22),
      color: c.surfaceContainerHigh,
      items: [
        option(
          _Action.reply,
          Icons.reply_rounded,
          context.l10n.quoteReply,
          enabled: onReply != null,
        ),
        option(_Action.copy, Icons.copy_rounded, context.l10n.copy),
        if (onRecall != null) option(_Action.recall, Icons.undo_rounded, context.l10n.recall),
      ],
    );
    if (!context.mounted) return;
    switch (choice) {
      case _Action.reply:
        onReply?.call();
      case _Action.copy:
        await Clipboard.setData(ClipboardData(text: text));
        if (context.mounted) toast(context, context.l10n.messageCopied);
      case _Action.recall:
        onRecall?.call();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final radius = BorderRadius.circular(16);
    void open() => _open(context);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.select): open,
        const SingleActivator(LogicalKeyboardKey.enter): open,
        const SingleActivator(LogicalKeyboardKey.contextMenu): open,
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): open,
      },
      child: Material(
        color: own ? c.primaryContainer : c.surfaceContainerHigh,
        borderRadius: radius,
        child: InkWell(
          onLongPress: open,
          onSecondaryTap: open,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: ReadingSelection(
              fullText: text,
              onReply: onReply,
              onRecall: onRecall,
              child: child(open),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Action { reply, copy, recall }
