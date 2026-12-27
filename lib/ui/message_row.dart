import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/unread.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/inline_images.dart';
import '../domain/message_quote.dart';
import 'inline_body.dart';
import 'chat_quote.dart';
import 'browse.dart';
import 'core.dart';
import 'motion.dart';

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
    this.onPinChanged,
    this.onQuoteTap,
    this.pinned = false,
    this.selected = false,
    this.autofocus = false,
    super.key,
  });
  final Entry item;
  final Feed feed;
  final VoidCallback? open, onReply, onRecall;
  final ValueChanged<bool>? onPinChanged;
  final ValueChanged<String>? onQuoteTap;
  final bool autofocus, selected, pinned;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant);
    final date = _stamp(context, item.when);
    final l = context.l10n;
    final name = switch (feed) {
      Feed.inbox when item.isSystemConversation => l.notifications,
      Feed.notices => l.notifications,
      Feed.moderation => switch (item.format) {
        'video' => l.videos,
        'blog' => l.posts,
        'seiga' => l.illustrations,
        'avatar' => l.auditAvatar,
        'cover' || 'cover_h' || 'cover_v' => l.cover,
        'video_comment' || 'blog_comment' || 'seiga_comment' => l.comments,
        'danmaku' => l.danmaku,
        _ => l.moderationLog,
      },
      Feed.staffInvites => item.title.isEmpty ? l.staffInvites : item.title,
      _ => item.title.isNotEmpty ? item.title : l.accountNumber(item.uid),
    };
    if (feed == Feed.inbox) {
      final unread = context.select<Unread?, int>((u) => u?.conversationCount(item) ?? item.unread);
      final prefs = context.watch<Preferences>();
      final preview = prefs.on(Option.messagePreview) && !prefs.on(Option.privateMode);
      final pin = onPinChanged;
      Future<void> menu() async {
        if (pin == null) return;
        final choice = await showActionSheet<bool>(
          context,
          title: name,
          actions: [
            (
              !pinned,
              pinned ? Icons.push_pin_outlined : Icons.push_pin_rounded,
              pinned ? context.l10n.unpinConversation : context.l10n.pinConversation,
            ),
          ],
        );
        if (choice != null && context.mounted) pin(choice);
      }

      final tile = ListTile(
        enableFeedback: false,
        selected: selected,
        selectedTileColor: c.secondaryContainer,
        selectedColor: c.onSecondaryContainer,
        autofocus: autofocus,
        onTap: context.touchAction(open),
        onLongPress: pin == null ? null : menu,
        contentPadding: const EdgeInsetsDirectional.only(start: 16, end: 20),
        leading: item.isSystemConversation
            ? const CircleAvatar(radius: 21, child: Icon(Icons.notifications_outlined))
            : Avatar(item.avatar, size: 42),
        title: Row(
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(
                  fontSize: 15,
                  fontWeight: unread > 0 ? FontWeight.w600 : null,
                ),
              ),
            ),
            if (pinned)
              Tooltip(
                message: context.l10n.pinnedConversation,
                child: Icon(Icons.push_pin_rounded, size: 16, color: c.onSurfaceVariant),
              ),
            if (date.isNotEmpty)
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(date, style: label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ),
          ],
        ),
        subtitle: Row(
          children: [
            Expanded(
              child: Text(
                item.description.isEmpty
                    ? ''
                    : preview
                    ? InlineImages(MessageQuote.parse(item.description)?.body ?? item.description)
                          .preview()
                    : context.l10n.messageHidden,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: label,
              ),
            ),
            if (unread > 0) Badge(label: Text(unread > 99 ? '99+' : '$unread')),
          ],
        ),
      );
      return pin == null
          ? tile
          : CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.contextMenu): menu,
                const SingleActivator(LogicalKeyboardKey.f10, shift: true): menu,
              },
              child: GestureDetector(onSecondaryTap: menu, child: tile),
            );
    }
    final conversation = feed == Feed.conversation;
    final own = conversation && item.uid == context.select<Accounts, String>((a) => a.owner);
    final badgeIcon = switch (feed) {
      Feed.notices => Icons.notifications_outlined,
      Feed.moderation => Icons.fact_check_outlined,
      Feed.staffInvites => Icons.movie_outlined,
      _ => null,
    };
    final align = own ? CrossAxisAlignment.end : CrossAxisAlignment.start;
    final quote = conversation ? MessageQuote.parse(item.description) : null;
    final style = theme.textTheme.bodyMedium?.copyWith(
      height: 1.52,
      color: own ? c.onPrimaryContainer : c.onSurface,
    );
    Widget body([VoidCallback? onImageMenu]) => InlineBody(
      onImageMenu: onImageMenu,
      item.description,
      selectable: !conversation,
      style: style,
    );
    Widget message(VoidCallback onImageMenu) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (quote != null)
          ChatQuotePreview(
            quote.preview.isEmpty ? context.l10n.quotedMessage : quote.preview,
            onTap: onQuoteTap == null ? null : () => onQuoteTap!(quote.id),
          ),
        BodyText(
          quote?.body ?? item.description,
          chat: true,
          selectable: false,
          style: style,
          onImageMenu: onImageMenu,
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        textDirection: own ? TextDirection.rtl : TextDirection.ltr,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badgeIcon != null)
            CircleAvatar(
              radius: 19,
              backgroundColor: c.tertiaryContainer,
              child: Icon(badgeIcon, size: 20, color: c.onTertiaryContainer),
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
                if (feed == Feed.moderation) ...[
                  Text(
                    switch (item.audit) {
                      1 => l.approved,
                      2 => l.rejected,
                      3 => l.auditReported,
                      4 => l.auditAppealed,
                      _ => l.moderationLog,
                    },
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: item.audit == 2 ? c.error : c.primary,
                    ),
                  ),
                  if (item.title.isNotEmpty) Text(item.title, style: style),
                ],
                if (feed == Feed.staffInvites && (int.tryParse(item.videoId) ?? 0) > 0)
                  TextButton.icon(
                    onPressed: context.touchAction(
                      () => openEntry(
                        context,
                        Entry(kind: Kind.video, id: item.videoId, title: name),
                      ),
                    ),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text('OV${item.videoId}'),
                  ),
                if (conversation)
                  _MessageBubble(
                    text: item.description,
                    own: own,
                    onReply: onReply,
                    onRecall: own ? onRecall : null,
                    child: message,
                  )
                else if (item.description.isNotEmpty)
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
    final l = context.l10n;
    final choice = await showActionSheet<_Action>(
      context,
      title: l.messageActions,
      actions: [
        if (onReply != null) (_Action.reply, Icons.reply_rounded, l.quoteReply),
        (_Action.copy, Icons.copy_rounded, l.copy),
        (_Action.select, Icons.text_fields_rounded, l.selectMessageText),
        if (onRecall != null) (_Action.recall, Icons.undo_rounded, l.recall),
      ],
    );
    if (!context.mounted) return;
    switch (choice) {
      case _Action.reply:
        onReply?.call();
      case _Action.copy:
        await Clipboard.setData(ClipboardData(text: text));
        if (context.mounted) toast(context, context.l10n.messageCopied);
      case _Action.select:
        final quote = MessageQuote.parse(text);
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: Text(l.selectMessageText),
            content: SingleChildScrollView(
              child: SelectableText(quote == null ? text : '> ${quote.preview}\n\n${quote.body}'),
            ),
            actions: [
              TextButton(
                onPressed: dialog.touchAction(() => Navigator.pop(dialog)),
                child: Text(l.close),
              ),
            ],
          ),
        );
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
          enableFeedback: false,
          onLongPress: open,
          onSecondaryTap: open,
          borderRadius: radius,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: child(open),
          ),
        ),
      ),
    );
  }
}

enum _Action { reply, copy, select, recall }
