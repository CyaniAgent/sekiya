import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart' show FollowingAutoReply;
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/unread.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import 'browse.dart';
import 'conversation.dart';
import 'core.dart';
import 'feeds.dart';
import 'motion.dart';
import 'unread_badge.dart';

enum _Action { chat, reply }

class MessageActions extends StatelessWidget {
  const MessageActions({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.select<Accounts, int?>((a) => a.signedIn ? a.sessionVersion : null);
    if (session == null) return const SizedBox.shrink();
    final l = context.l10n;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l.markAllRead,
          icon: const Icon(Icons.done_all_rounded),
          onPressed: context.touchAction(() => context.read<Unread>().markAllMessages()),
        ),
        PopupMenuButton<_Action>(
          tooltip: l.moreActions,
          icon: const Icon(Icons.more_vert_rounded),
          position: PopupMenuPosition.under,
          onOpened: () => context.touch(TouchStrength.light),
          itemBuilder: (_) => [
            for (final (action, icon, title) in [
              (_Action.chat, Icons.chat_outlined, l.startConversation),
              (_Action.reply, Icons.auto_awesome_outlined, l.followingAutoReply),
            ])
              PopupMenuItem(
                value: action,
                child: Row(
                  children: [
                    Icon(icon, size: 20),
                    const SizedBox(width: 12),
                    Flexible(child: Text(title)),
                  ],
                ),
              ),
          ],
          onSelected: (action) async {
            if (context.read<Accounts>().sessionVersion != session) return;
            switch (action) {
              case _Action.chat:
                final value = await inputText(context, l.recipientId, max: 20);
                if (!context.mounted || value == null) return;
                final accounts = context.read<Accounts>();
                if (accounts.sessionVersion != session) return;
                final uid = int.tryParse(value);
                if (uid == null || uid <= 0 || uid.toString() == accounts.owner) {
                  toast(context, l.conversationUnavailable);
                  return;
                }
                await openConversation(context, uid.toString(), '', '');
              case _Action.reply:
                await _editFollowingAutoReply(context, session);
            }
          },
        ),
      ],
    );
  }
}

Future<void> _editFollowingAutoReply(BuildContext context, int session) async {
  final library = context.read<Library>();
  final accounts = context.read<Accounts>();
  try {
    final current = await library.followingAutoReply();
    if (!context.mounted || accounts.sessionVersion != session) return;
    final result = await showDialog<({bool enabled, String message})>(
      context: context,
      builder: (_) => _AutoReplyDialog(current),
    );
    if (!context.mounted || accounts.sessionVersion != session || result == null) return;
    if (result.message.isEmpty) {
      await library.deleteFollowingAutoReply();
    } else {
      await library.saveFollowingAutoReply(enabled: result.enabled, message: result.message);
    }
    if (context.mounted && accounts.sessionVersion == session) {
      toast(context, context.l10n.savedToCloud);
    }
  } on Exception catch (error) {
    if (context.mounted && accounts.sessionVersion == session) toast(context, errorText(error));
  }
}

class _AutoReplyDialog extends StatefulWidget {
  const _AutoReplyDialog(this.current);
  final FollowingAutoReply current;

  @override
  State<_AutoReplyDialog> createState() => _AutoReplyDialogState();
}

class _AutoReplyDialogState extends State<_AutoReplyDialog> {
  late String message = widget.current.message ?? '';
  late bool enabled = widget.current.configured != true || widget.current.enabled == true;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const limit = FollowingAutoReply.maxLength;
    final text = message.trim();
    final canSave =
        message.length <= limit && (text.isNotEmpty || widget.current.configured == true);
    return AlertDialog(
      scrollable: true,
      title: Text(l.followingAutoReply),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: enabled,
            title: Text(l.autoReplyEnabled),
            onChanged: (value) => setState(() => enabled = value),
          ),
          TextFormField(
            initialValue: widget.current.message,
            minLines: 1,
            maxLines: 5,
            onChanged: (value) => setState(() => message = value),
            decoration: InputDecoration(
              helperText: l.followingAutoReplyHint,
              helperMaxLines: 3,
              counterText: '${message.length}/$limit',
              counterStyle: message.length > limit
                  ? TextStyle(color: Theme.of(context).colorScheme.error)
                  : null,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(
          onPressed: canSave
              ? () => Navigator.pop(context, (enabled: enabled, message: text))
              : null,
          child: Text(text.isEmpty && widget.current.configured == true ? l.delete : l.save),
        ),
      ],
    );
  }
}

class Messages extends StatefulWidget {
  const Messages({super.key});

  @override
  State<Messages> createState() => _MessagesState();
}

class _MessagesState extends State<Messages> {
  @override
  void initState() {
    super.initState();
    context.read<Unread>().refresh(ifStale: true);
  }

  @override
  Widget build(BuildContext context) => const FeedView(Feed.inbox, header: _MessageShortcuts());
}

class _MessageShortcuts extends StatelessWidget {
  const _MessageShortcuts();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    Widget shortcut(Feed feed, IconData icon) {
      final title = l.feed(feed);
      final circle = CircleAvatar(
        radius: 22,
        backgroundColor: colors.onInverseSurface,
        child: Icon(icon, size: 20, color: colors.primary),
      );
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: context.touchAction(() {
            context.read<Unread>().acknowledge(feed);
            openPage<void>(context, BrowsePage(title, [feed]));
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                UnreadBadge(feed: feed, child: circle),
                const SizedBox(height: 6),
                Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 840),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              shortcut(Feed.replies, Icons.message_outlined),
              shortcut(Feed.mentions, Icons.alternate_email_outlined),
              shortcut(Feed.moderation, Icons.fact_check_outlined),
              shortcut(Feed.staffInvites, Icons.movie_outlined),
            ],
          ),
        ),
      ),
    );
  }
}
