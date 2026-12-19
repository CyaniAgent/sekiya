import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/library.dart';
import '../data/live_chat.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import '../ui/core.dart';
import '../ui/login.dart';

class LiveChatPanel extends StatefulWidget {
  const LiveChatPanel({required this.room, required this.owner, required this.tab, super.key});
  final String room;
  final String? owner;
  final int tab;

  @override
  State<LiveChatPanel> createState() => _LiveChatPanelState();
}

class _LiveChatPanelState extends State<LiveChatPanel>
    with WidgetsBindingObserver, AutomaticKeepAliveClientMixin {
  late final _chat = context.read<Library>().liveChat(widget.room, signedIn: widget.owner != null);
  final _input = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController(keepScrollOffset: false);
  TabController? _tabs;
  LiveComment? _reply;
  bool _visible = false, _nearEnd = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(_scrolled);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = DefaultTabController.of(context);
    if (_tabs != tabs) {
      _tabs?.removeListener(_sync);
      _tabs = tabs..addListener(_sync);
    }
    _visible = TickerMode.valuesOf(context).enabled && (ModalRoute.isCurrentOf(context) ?? true);
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _sync();

  void _sync() {
    final state = WidgetsBinding.instance.lifecycleState;
    final selected = _visible && _tabs?.index == widget.tab;
    if (!selected && _focus.hasFocus) _focus.unfocus();
    _chat.setActive(selected && (state == null || state == AppLifecycleState.resumed));
  }

  void _scrolled() {
    final near = _scroll.position.extentBefore < 72;
    if (near != _nearEnd) setState(() => _nearEnd = near);
  }

  void _latest() {
    if (_scroll.hasClients) {
      unawaited(
        _scroll.animateTo(0, duration: const Duration(milliseconds: 200), curve: Curves.easeOut),
      );
    }
  }

  Future<void> _send() async {
    final draft = _input.text;
    if (!await _chat.send(draft, reply: _reply) || !mounted) return;
    if (_input.text == draft) _input.clear();
    setState(() => _reply = null);
    _latest();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabs?.removeListener(_sync);
    _chat.dispose();
    _focus.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final prefs = context.watch<Preferences>();
    final l = context.l10n;
    final auth = context.watch<Accounts>();
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: _chat,
      builder: (context, _) => LayoutBuilder(
        builder: (context, box) {
          final short = box.maxHeight < 210;
          final issue = switch (_chat.sendIssue ?? _chat.readIssue) {
            LiveChatIssue.expired => l.liveExpired,
            LiveChatIssue.unavailable => l.liveChatUnavailable,
            LiveChatIssue.refused => l.chatRefused,
            LiveChatIssue.unconfirmed => l.chatUnknown,
            LiveChatIssue.tooFast => l.chatTooFast,
            LiveChatIssue.tooLong => l.chatLimit,
            null => null,
          };
          final messages = _chat.comments;
          final busy = auth.busy(Site.live);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (messages.isNotEmpty)
                      ListView.builder(
                        controller: _scroll,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        reverse: true,
                        itemCount: messages.length,
                        findChildIndexCallback: (key) {
                          final i = messages.indexWhere((e) => ValueKey(e.id) == key);
                          return i < 0 ? null : i;
                        },
                        itemBuilder: (context, i) {
                          final row = messages[i];
                          return _CommentRow(
                            key: ValueKey(row.id),
                            message: row,
                            mine: widget.owner == row.uid,
                            compact: prefs.on(Option.chatCompact),
                            showTime: prefs.on(Option.chatTime),
                            reply:
                                widget.owner == null ||
                                    _chat.disabled ||
                                    _chat.sending ||
                                    _chat.expired
                                ? null
                                : () {
                                    setState(() => _reply = row);
                                    _focus.requestFocus();
                                  },
                          );
                        },
                      )
                    else if (!_chat.loaded && issue == null)
                      const Center(child: CircularProgressIndicator())
                    else if (issue == null && !_chat.disabled)
                      Center(child: Text(l.noComments, style: theme.textTheme.bodyMedium)),
                    if (!_nearEnd && messages.isNotEmpty)
                      Positioned(
                        right: 12,
                        bottom: 6,
                        child: IconButton.filledTonal(
                          tooltip: l.chatLatest,
                          onPressed: _latest,
                          icon: const Icon(Icons.keyboard_double_arrow_down_rounded),
                        ),
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: box.maxHeight),
                child: SingleChildScrollView(
                  primary: false,
                  reverse: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (issue != null || _chat.disabled)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(start: 14, end: 6),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  issue ?? l.liveChatDisabled,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: issue != null ? theme.colorScheme.error : null,
                                  ),
                                ),
                              ),
                              if (!_chat.expired)
                                IconButton(
                                  tooltip: l.refresh,
                                  icon: const Icon(Icons.refresh_rounded),
                                  onPressed: _chat.refresh,
                                ),
                            ],
                          ),
                        ),
                      if (_chat.expired)
                        const LiveAccountTile()
                      else if (!_chat.disabled && widget.owner == null)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                          child: FilledButton.tonalIcon(
                            onPressed: busy
                                ? null
                                : () async {
                                    if (auth.canResumeLive) {
                                      await auth.resumeLive();
                                      if (!context.mounted || auth.profile(Site.live) != null) {
                                        return;
                                      }
                                    }
                                    await signIn(context, Site.live);
                                  },
                            icon: const Icon(Icons.login_rounded, size: 18),
                            label: Text(busy ? l.checkingLive : l.liveChatSignIn),
                          ),
                        )
                      else if (!_chat.disabled)
                        _composer(context, short, prefs.on(Option.chatEnter), busy),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _composer(BuildContext context, bool short, bool enter, bool busy) {
    final l = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 8, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_reply case final row?)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l.replyTo(row.author)} · ${row.text}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                IconButton(
                  tooltip: l.cancelQuote,
                  onPressed: _chat.sending ? null : () => setState(() => _reply = null),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  focusNode: _focus,
                  minLines: 1,
                  maxLines: short ? 1 : 3,
                  textInputAction: enter ? TextInputAction.send : TextInputAction.newline,
                  onSubmitted: enter && !busy ? (_) => _send() : null,
                  onTapOutside: (_) => _focus.unfocus(),
                  decoration: InputDecoration(
                    filled: true,
                    isDense: true,
                    hintText: l.liveChatHint,
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder(
                valueListenable: _input,
                builder: (context, value, _) {
                  final length = value.text.trim().length;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filled(
                        tooltip: _chat.cooling ? l.liveChatCooldown : l.send,
                        onPressed: !busy && _chat.canSend && length > 0 && length <= LiveChat.limit
                            ? _send
                            : null,
                        icon: _chat.sending
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                _chat.cooling ? Icons.timer_outlined : Icons.arrow_upward_rounded,
                              ),
                      ),
                      if (length > 240)
                        Tooltip(
                          message: l.chatLimit,
                          child: Text(
                            '$length/${LiveChat.limit}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: length > LiveChat.limit ? theme.colorScheme.error : null,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  const _CommentRow({
    required this.message,
    required this.mine,
    required this.compact,
    required this.showTime,
    required this.reply,
    super.key,
  });
  final LiveComment message;
  final bool mine, compact, showTime;
  final VoidCallback? reply;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final author = message.author.isEmpty ? l.accountNumber(message.uid) : message.author;
    return InkWell(
      onLongPress: () async {
        await Clipboard.setData(ClipboardData(text: message.text));
        if (context.mounted) toast(context, l.messageCopied);
      },
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, compact ? 2 : 7, 6, compact ? 2 : 7),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (message.pinned)
                        Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.push_pin_rounded,
                            size: 14,
                            color: colors.primary,
                            semanticLabel: l.pinned,
                          ),
                        ),
                      Flexible(
                        child: Text(
                          author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: mine ? colors.primary : colors.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (showTime && message.time.isNotEmpty)
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Text(
                              l.dateText(message.time),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelSmall?.copyWith(color: colors.outline),
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (message.quote case final quote?)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        quote,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  Text(
                    message.text,
                    style: compact ? theme.textTheme.bodySmall : theme.textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
            if (reply != null)
              IconButton(
                tooltip: l.reply,
                onPressed: reply,
                icon: const Icon(Icons.reply_rounded, size: 19),
              ),
          ],
        ),
      ),
    );
  }
}
