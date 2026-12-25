import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/chat_room.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'chat_latest.dart';
import 'chat_quote.dart';
import 'browse.dart';
import 'reading_selection.dart';
import 'core.dart';
import 'document_page.dart';
import 'input_panels.dart';
import 'member.dart';
import 'motion.dart';

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({required this.owner, this.tab, super.key});
  final String owner;
  final int? tab;
  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

enum _MessageAction { copy, reply, profile, delete, block }

class _ChatRoomPageState extends State<ChatRoomPage>
    with WidgetsBindingObserver, InputPanels<ChatRoomPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController(keepScrollOffset: false);
  final _reading = ChatReadingPosition();
  final _locator = ChatQuoteLocator();
  late final _shelf = context.read<Shelf>();
  late final _room = context.read<Library>().chatRoom(widget.owner);
  TabController? _tabs;
  RoomMessage? _quote;
  int _received = 0;
  bool _overlay = false, _inserting = false;
  bool _visible = false, _inFront = true, _foreground = true;
  String? _sent;

  @override
  void initState() {
    super.initState();
    _foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    _input.text = _shelf.draft('chat:main');
    _input.addListener(() => _shelf.setDraft('chat:main', _input.text));
    _room.addListener(_updated);
    _scroll.addListener(_scrolled);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final tabs = DefaultTabController.maybeOf(context);
    if (_tabs != tabs) {
      _tabs?.removeListener(_sync);
      _tabs = tabs;
      _tabs?.addListener(_sync);
    }
    _inFront = ModalRoute.isCurrentOf(context) ?? true;
    _visible = TickerMode.valuesOf(context).enabled;
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    final selected = widget.tab == null || _tabs == null || _tabs!.index == widget.tab;
    if (panelOpen && (!selected || !_visible)) {
      WidgetsBinding.instance.addPostFrameCallback((_) => closePanel());
    }
    _room.setActive(_visible && _foreground && selected && (_inFront || _overlay || _inserting));
  }

  void _updated() {
    if (!mounted) return;
    if (_received != _room.delivered) {
      _received = _room.delivered;
      if (_input.text == _sent) _input.clear();
      _sent = null;
      _quote = null;
      _latest();
    }
    if (_quote != null && !_room.contains(_quote!.id)) _quote = null;
    setState(() {});
  }

  void _scrolled() {
    final near = _scroll.position.extentBefore < 72;
    if (near != _reading.paused) return;
    setState(() => _reading.update(following: near, newest: _room.messages.firstOrNull?.id));
  }

  void _latest() {
    _locator.cancel();
    if (!_scroll.hasClients || _scroll.offset == 0) {
      if (_reading.paused) setState(() => _reading.update(following: true, newest: null));
      return;
    }
    final duration = context.read<Preferences>().timing(context, 220);
    if (duration == Duration.zero) {
      _scroll.jumpTo(0);
    } else {
      unawaited(_scroll.animateTo(0, duration: duration, curve: Curves.easeOut));
    }
  }

  Future<void> _revealQuote(RoomMessage source, RoomQuote quote) => _locator.reveal(
    id: quote.id,
    source: source.id,
    scroll: _scroll,
    active: () =>
        mounted &&
        _visible &&
        _inFront &&
        _foreground &&
        (widget.tab == null || _tabs == null || _tabs!.index == widget.tab) &&
        !_room.hidden(quote),
    contains: () => _room.contains(quote.id),
    loadEarlier: () async {
      final oldest = _room.messages.lastOrNull?.id;
      if (!_room.canManage ||
          !_room.hasOlder ||
          _room.olderBusy ||
          (oldest != null && quote.id >= oldest)) {
        return false;
      }
      await _room.earlier();
      return !_room.historyFailed;
    },
    rebuild: () => setState(() {}),
    unavailable: () => toast(context, context.l10n.quotedMessageUnavailable),
    duration: context.read<Preferences>().timing(context, 220),
  );

  void _send() {
    if (!_room.canSend || _inserting || context.read<Accounts>().busy(Site.main)) return;
    _sent = _input.text;
    if (!_room.send(_input.text, replyTo: _quote?.id)) return;
    context.touch(TouchStrength.medium);
    if (!panelOpen) panelFocus.requestFocus();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabs?.removeListener(_sync);
    _room.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // Local overlays still belong to the room. Navigating to a different page
  // suspends the socket even while the tab remains in the page cache.
  Future<T?> _show<T>(Future<T?> Function() show) async {
    _overlay = true;
    try {
      return await show();
    } finally {
      _overlay = false;
      if (mounted) {
        _inFront = ModalRoute.of(context)?.isCurrent ?? true;
        _sync();
      }
    }
  }

  Future<void> _actions(RoomMessage message) async {
    final l = context.l10n;
    final mine = message.uid == widget.owner;
    final action = await _show(
      () => showDialog<_MessageAction>(
        context: context,
        builder: (ctx) => SimpleDialog(
          title: Text(message.name, maxLines: 2, overflow: TextOverflow.ellipsis),
          children: [
            for (final (value, icon, label) in [
              if (_room.canSend) (_MessageAction.reply, Icons.reply_rounded, l.reply),
              (_MessageAction.copy, Icons.copy_rounded, l.copy),
              (_MessageAction.profile, Icons.person_outline_rounded, l.memberProfile),
              if (_room.canManage && mine) (_MessageAction.delete, Icons.delete_outline, l.delete),
              if (_room.canManage && !mine) (_MessageAction.block, Icons.block, l.chatBlock),
            ])
              ListTile(
                leading: Icon(icon),
                title: Text(label),
                onTap: ctx.touchAction(() => Navigator.pop(ctx, value), TouchStrength.selection),
              ),
          ],
        ),
      ),
    );
    await _perform(message, action);
  }

  Future<void> _perform(RoomMessage message, _MessageAction? action) async {
    if (!mounted || !_room.contains(message.id)) return;
    final l = context.l10n;
    switch (action) {
      case null:
        return;
      case _MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: message.text));
        if (mounted) toast(context, l.messageCopied);
      case _MessageAction.reply:
        setState(() => _quote = message);
        focusInput();
      case _MessageAction.profile:
        await openMember(context, message.uid, message.name, '');
      case _MessageAction.delete:
      case _MessageAction.block:
        final delete = action == _MessageAction.delete;
        final confirmed = await _show(
          () => confirm(
            context,
            delete ? l.chatDelete : l.chatBlock,
            delete ? l.delete : l.chatBlock,
            body: delete ? null : l.chatBlockHelp(message.name),
          ),
        );
        if (!mounted || confirmed != true || !_room.canManage) return;
        final ok = delete
            ? await _room.delete(message.id)
            : await _room.block(message.uid, message.name);
        if (mounted && !ok) toast(context, l.chatActionFailed);
    }
  }

  Future<void> _options() async {
    final l = context.l10n;
    final rules = await _show(
      () => showDialog<bool>(
        context: context,
        builder: (ctx) {
          final prefs = ctx.watch<Preferences>();
          return AlertDialog(
            title: Text(l.chatOptions),
            scrollable: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            content: SizedBox(
              width: 420,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(padding: const EdgeInsets.all(8), child: Text(l.chatRoomHelp)),
                  for (final (id, title) in [
                    (Option.chatPinned, l.chatPinned),
                    (Option.chatTime, l.chatTime),
                    (Option.chatCompact, l.chatCompact),
                    (Option.chatEnter, l.chatEnter),
                  ])
                    SwitchListTile(
                      autofocus: prefs.tv && id == Option.chatPinned,
                      title: Text(title),
                      value: prefs.on(id),
                      onChanged: ctx.touchChange((v) => prefs.toggle(id, v), TouchStrength.light),
                    ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.policy_outlined),
                    title: Text(l.serviceRules),
                    onTap: () => Navigator.pop(ctx, true),
                  ),
                  ListenableBuilder(
                    listenable: _room,
                    builder: (context, _) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ListTile(
                          title: Text(l.chatBlocked),
                          leading: const Icon(Icons.block),
                          subtitle: _room.blocks.isEmpty
                              ? Text(_room.canManage ? l.chatNoBlocks : l.chatOffline)
                              : null,
                        ),
                        for (final entry in _room.blocks.entries)
                          ListTile(
                            title: Text(entry.value),
                            subtitle: Text('UID ${entry.key}'),
                            trailing: TextButton(
                              onPressed: !_room.canManage
                                  ? null
                                  : () async {
                                      final ok = await _room.block(
                                        entry.key,
                                        entry.value,
                                        remove: true,
                                      );
                                      if (ctx.mounted && !ok) {
                                        Navigator.pop(ctx);
                                        if (mounted) toast(this.context, l.chatActionFailed);
                                      }
                                    },
                              child: Text(l.unblock),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.close))],
          );
        },
      ),
    );
    if (mounted && rules == true) {
      await openPage<void>(context, const DocumentPage(ServiceDocument.content));
    }
  }

  Widget _status(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final state = _room.state;
    final ok = state == RoomState.online;
    final label = switch (state) {
      RoomState.online => _room.online == null ? l.chatReady : l.chatOnline(_room.online!),
      RoomState.readOnly => l.chatReadOnly,
      RoomState.retrying => l.chatRetrying,
      RoomState.denied => l.chatDenied,
      RoomState.connecting => l.chatConnecting,
      _ => l.chatOffline,
    };
    return Row(
      children: [
        const SizedBox(width: 12),
        Icon(
          ok ? Icons.forum_outlined : Icons.cloud_off_outlined,
          color: ok ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelLarge,
          ),
        ),
        if (state == RoomState.offline || state == RoomState.retrying || state == RoomState.denied)
          IconButton(
            tooltip: l.chatReconnect,
            onPressed: _room.sending || _room.changing ? null : _room.retry,
            icon: const Icon(Icons.refresh_rounded),
          ),
        IconButton(
          tooltip: l.chatOptions,
          onPressed: context.touchAction(_options),
          icon: const Icon(Icons.tune_rounded),
        ),
      ],
    );
  }

  Widget _messages(BuildContext context, Preferences prefs) {
    final all = _room.messages;
    final pending = _reading.pending(all, (row) => row.id);
    final rows = pending == 0 ? all : all.sublist(pending);
    final l = context.l10n;
    if (rows.isEmpty && !_reading.paused && !_room.hasOlder) {
      return Center(
        child: Text(switch (_room.state) {
          RoomState.online || RoomState.readOnly => l.noChatMessages,
          RoomState.connecting => l.chatConnecting,
          RoomState.denied => l.loginExpired,
          _ => l.noConnection,
        }, textAlign: TextAlign.center),
      );
    }
    return Stack(
      children: [
        _locator.watchScroll(
          ListView.builder(
            reverse: true,
            controller: _scroll,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            itemCount: rows.length + (_room.hasOlder ? 1 : 0),
            findChildIndexCallback: (key) {
              if (key is! ValueKey<int>) return null;
              final i = rows.indexWhere((row) => row.id == key.value);
              return i < 0 ? null : i;
            },
            itemBuilder: (context, i) {
              if (i == rows.length) {
                return Center(
                  child: TextButton(
                    onPressed: _room.olderBusy || !_room.canManage ? null : _room.earlier,
                    child: Text(_room.historyFailed ? l.loadRetry : l.earlierMessages),
                  ),
                );
              }
              final row = rows[i];
              final quote = row.quote;
              final hidden = quote != null && _room.hidden(quote);
              return _Bubble(
                key: ValueKey(row.id),
                anchor: row.id == _locator.target ? _locator.anchor : null,
                row: row,
                mine: row.uid == widget.owner,
                compact: prefs.on(Option.chatCompact),
                time: prefs.on(Option.chatTime),
                hideQuote: hidden,
                onTap: () => _actions(row),
                onQuote: quote != null && !hidden && quote.id > 0 && quote.id != row.id
                    ? () => unawaited(_revealQuote(row, quote))
                    : null,
                onReply: _room.canSend ? () => _perform(row, _MessageAction.reply) : null,
                onDelete: _room.canManage && row.uid == widget.owner
                    ? () => _perform(row, _MessageAction.delete)
                    : null,
              );
            },
          ),
        ),
        if (_reading.paused)
          Positioned(
            right: 14,
            bottom: 8,
            child: ChatLatestButton(pending: pending, onPressed: _latest),
          ),
      ],
    );
  }

  Widget _composer(BuildContext context, Preferences prefs, bool short) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final enter = prefs.on(Option.chatEnter);
    final locked = _inserting || _room.sending || context.watch<Accounts>().busy(Site.main);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 8, 6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_quote case final quote?)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${l.replyTo(quote.name)} · ${quote.text}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  onPressed: context.touchAction(
                    _room.sending ? null : () => setState(() => _quote = null),
                  ),
                  tooltip: l.cancelQuote,
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
              ],
            ),
          if (_room.muted || _room.issue != null)
            Text(
              _issue(context),
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              maxLines: short ? 1 : 3,
              overflow: TextOverflow.ellipsis,
            ),
          Row(
            children: [
              panelButtons(
                _input,
                owner: widget.owner,
                enabled: !locked,
                maxCodeUnits: ChatRoom.limit,
                onBusy: (busy) {
                  setState(() => _inserting = busy);
                  _sync();
                },
              ),
              Expanded(
                child: TextField(
                  controller: _input,
                  focusNode: panelFocus,
                  readOnly: _inserting,
                  onTap: resumeTyping,
                  minLines: 1,
                  maxLines: short ? 1 : 3,
                  onTapOutside: (_) => panelFocus.unfocus(),
                  textInputAction: enter ? TextInputAction.send : TextInputAction.newline,
                  onSubmitted: enter ? (_) => _send() : null,
                  decoration: InputDecoration(
                    isDense: true,
                    filled: true,
                    hintText: l.chatHint,
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              ValueListenableBuilder(
                valueListenable: _input,
                builder: (context, value, _) {
                  final n = value.text.trim().length;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filled(
                        tooltip: l.send,
                        onPressed: !locked && _room.canSend && n > 0 && n <= ChatRoom.limit
                            ? _send
                            : null,
                        icon: _room.sending
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.arrow_upward_rounded),
                      ),
                      if (n > 240)
                        Tooltip(
                          message: l.chatLimit,
                          child: Text(
                            '$n/300',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: n > 300 ? theme.colorScheme.error : null,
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

  String _issue(BuildContext context) {
    final l = context.l10n;
    if (_room.muted) {
      final until = _room.mutedUntil;
      return [
        until == null ? l.chatMuted : l.chatUntil(until.toString().split('.').first),
        if (_room.muteReason.isNotEmpty) _room.muteReason,
      ].join(' · ');
    }
    return switch (_room.issue) {
      SendIssue.uncertain => l.chatUnknown,
      SendIssue.invalidReply => l.chatQuoteInvalid,
      SendIssue.rateLimited => l.chatTooFast,
      SendIssue.sensitive => l.chatSensitive,
      SendIssue.tooLong => l.chatLimit,
      SendIssue.muted => l.chatMuted,
      _ => l.chatRefused,
    };
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final l = context.l10n;
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, box) {
                    final short = box.maxHeight < 360;
                    final pin = _room.announcement;
                    return Column(
                      children: [
                        if (box.maxHeight >= 220) _status(context),
                        if (!short && prefs.on(Option.chatPinned) && pin.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Material(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(16),
                              child: ListTile(
                                leading: const Icon(Icons.campaign_outlined),
                                dense: true,
                                title: Text(pin, maxLines: 1, overflow: TextOverflow.ellipsis),
                                onTap: () => _show(
                                  () => showDialog<void>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      scrollable: true,
                                      title: Text(l.chatPin),
                                      content: SelectableText(pin),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(ctx),
                                          child: Text(l.close),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        Expanded(child: _messages(context, prefs)),
                        ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: box.maxHeight * .68),
                          child: SingleChildScrollView(
                            reverse: true,
                            child: _composer(context, prefs, short),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              inputPanel(
                _input,
                owner: widget.owner,
                maxCodeUnits: ChatRoom.limit,
                enabled: !_inserting && !_room.sending,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    super.key,
    required this.row,
    required this.mine,
    required this.compact,
    required this.time,
    required this.hideQuote,
    required this.onTap,
    this.anchor,
    this.onQuote,
    this.onReply,
    this.onDelete,
  });
  final Key? anchor;
  final VoidCallback? onReply, onDelete, onQuote;
  final RoomMessage row;
  final bool mine, compact, time, hideQuote;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final sent = DateTime.tryParse(row.time)?.toLocal();
    final clock = sent == null ? row.time : TimeOfDay.fromDateTime(sent).format(context);
    return Padding(
      key: anchor,
      padding: EdgeInsets.symmetric(vertical: compact ? 2 : 5),
      child: Align(
        alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Material(
            color: anchor != null
                ? c.secondaryContainer
                : mine
                ? c.primaryContainer
                : c.surfaceContainer,
            borderRadius: BorderRadius.circular(compact ? 12 : 18),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              enableFeedback: false,
              onTap: context.touchAction(onTap),
              onLongPress: context.touchAction(onTap, TouchStrength.medium),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 5 : 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      [row.name, if (time && clock.isNotEmpty) clock].join('  ·  '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: mine ? c.onPrimaryContainer : c.primary,
                      ),
                    ),
                    if (row.quote case final quote?)
                      ChatQuotePreview(
                        hideQuote ? context.l10n.chatQuoteHidden : '${quote.name} · ${quote.text}',
                        onTap: onQuote,
                      ),
                    ReadingSelection(
                      fullText: row.text,
                      onReply: onReply,
                      onRecall: onDelete,
                      child: GestureDetector(
                        onTap: context.touchAction(onTap),
                        child: BodyText(
                          row.text,
                          chat: true,
                          selectable: false,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            color: mine ? c.onPrimaryContainer : c.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
