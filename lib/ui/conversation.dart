import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/preferences.dart';
import '../data/unread.dart';
import '../domain/content.dart';
import '../domain/inline_images.dart';
import '../domain/message_quote.dart';
import 'chat_latest.dart';
import 'core.dart';
import 'input_panels.dart';
import 'member.dart';
import 'message_row.dart';
import 'motion.dart';

Future<void> openConversation(BuildContext context, String uid, String name, String avatar) {
  context.read<Unread?>()?.openThread(uid);
  return openPage<void>(
    context,
    Scaffold(
      appBar: AppBar(
        title: Text(name.isEmpty ? context.l10n.accountNumber(uid) : name),
        actions: [
          IconButton(
            tooltip: context.l10n.memberProfile,
            onPressed: () => openMember(context, uid, name, avatar),
            icon: Avatar(avatar, size: 32),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: Selector<Accounts, String>(
              selector: (_, accounts) => accounts.owner,
              builder: (_, owner, _) => Conversation(uid: uid, owner: owner),
            ),
          ),
        ),
      ),
    ),
  );
}

class Conversation extends StatelessWidget {
  const Conversation({required this.uid, required this.owner, super.key});
  final String uid, owner;
  @override
  Widget build(BuildContext context) {
    final (active, session) = context.select<Accounts, (String, int)>(
      (a) => (a.owner, a.sessionVersion),
    );
    if (active != owner || active == 'guest' || uid == active || (int.tryParse(uid) ?? 0) <= 0) {
      return StatusPanel(context.l10n.conversationUnavailable);
    }
    return _Thread(uid, owner, session, key: ValueKey((owner, session, uid)));
  }
}

class _Thread extends StatefulWidget {
  const _Thread(this.uid, this.owner, this.session, {super.key});
  final String uid, owner;
  final int session;
  @override
  State<_Thread> createState() => _ThreadState();
}

class _ThreadState extends State<_Thread> with InputPanels<_Thread> {
  final _scroll = ScrollController(keepScrollOffset: false);
  final _field = TextEditingController();
  final _rows = <Entry>[];
  final _sent = <Entry>[];
  final _recalled = <String>{};
  int _pending = 0;
  bool _recalling = false;
  late final _accounts = context.read<Accounts>();
  late final _shelf = context.read<Shelf>();
  late final _library = context.read<Library>();
  late final Timer _timer;
  OttohubCancellationToken? _request, _probe;
  bool _visible = false, _loaded = false;
  String? _error, _sendError;
  bool _more = false, _sending = false, _atEnd = true, _inserting = false;
  bool _olderError = false, _loadingOlder = false, _olderCheckQueued = false;
  int _offset = 0;
  ({String id, String text})? _quote;
  final _quoteAnchor = GlobalKey();
  String? _quoteTarget;
  bool _locating = false;
  String get _draftKey => 'message:${widget.uid}';

  @override
  void initState() {
    super.initState();
    _field.text = _shelf.draft(_draftKey);
    _field.addListener(() => _shelf.setDraft(_draftKey, _field.text));
    _scroll.addListener(_onScroll);
    _timer = Timer.periodic(const Duration(seconds: 12), (_) => _poll());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible =
        (ModalRoute.isCurrentOf(context) ?? true) && TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_loaded) {
          _maybeLoadOlder();
        } else {
          _poll();
        }
      });
    }
    _visible = visible;
  }

  bool get _sameSession =>
      _accounts.owner == widget.owner && _accounts.sessionVersion == widget.session;

  bool get _canRead =>
      mounted &&
      _visible &&
      (ModalRoute.of(context)?.isCurrent ?? true) &&
      (WidgetsBinding.instance.lifecycleState ?? AppLifecycleState.resumed) ==
          AppLifecycleState.resumed &&
      _sameSession;

  void _poll() {
    if (!_canRead || _request != null || _probe != null || _sending || _recalling || _locating) {
      return;
    }
    if (_atEnd) {
      unawaited(_load(background: _loaded));
    } else {
      unawaited(_checkUnread());
    }
  }

  Future<void> _checkUnread() async {
    // Only the conversation list is read-only. Fetching message history can mark the thread read.
    final request = _probe = OttohubCancellationToken();
    try {
      final page = await _library.load((feed: Feed.inbox, argument: ''), 0, request);
      if (!mounted || _probe != request || !_sameSession || _atEnd) return;
      final count = page.entries.where((e) => e.id == widget.uid).firstOrNull?.unread;
      if (count != null && count > _pending) setState(() => _pending = count);
    } on Exception {
      // Keep the existing indicator if the summary is temporarily unavailable.
    } finally {
      if (_probe == request) _probe = null;
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _request?.cancel();
    _probe?.cancel();
    _request = null;
    _probe = null;
    _scroll.dispose();
    _field.dispose();
    super.dispose();
  }

  void _onScroll() {
    final end = _scroll.offset < 64;
    if (end != _atEnd) {
      setState(() => _atEnd = end);
      if (end && _pending > 0 && _request == null) {
        unawaited(_load(background: true));
      }
    }
    _maybeLoadOlder();
  }

  void _maybeLoadOlder() {
    if (!_more ||
        _rows.isEmpty ||
        _error != null ||
        _request != null ||
        _sending ||
        _recalling ||
        _locating ||
        !_scroll.hasClients ||
        !_canRead) {
      return;
    }
    // With a reversed list, extentAfter measures the distance to older rows.
    final position = _scroll.position;
    if (position.hasContentDimensions && position.extentAfter <= 160) {
      unawaited(_load(older: true));
    }
  }

  void _queueOlderCheck() {
    if (!_more || _olderCheckQueued) return;
    _olderCheckQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _olderCheckQueued = false;
      if (mounted) _maybeLoadOlder();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _load({bool older = false, bool background = false}) async {
    if (_recalling || !_canRead || !older && !_atEnd) return;
    _probe?.cancel();
    _probe = null;
    _request?.cancel();
    final request = _request = OttohubCancellationToken();
    if (!background) {
      setState(() {
        _error = null;
        _olderError = false;
        _loadingOlder = older;
      });
    } else {
      _loadingOlder = false;
    }
    try {
      final page = await _library.load(
        (feed: Feed.conversation, argument: widget.uid),
        older ? _offset : 0,
        request,
      );
      if (!mounted || _request != request || !_sameSession) return;
      // Pages are newest first. Offset counts server rows, never local echoes.
      final entries = page.entries.where((e) => !_recalled.contains(e.id)).toList();
      final next = page.next - (page.entries.length - entries.length);
      final known = {for (final row in _rows) row.id: row};
      if (older) {
        final before = known.length;
        for (final row in entries) {
          known.putIfAbsent(row.id, () => row);
        }
        _more = page.more && next > _offset && known.length > before;
        _offset = next;
      } else {
        final incoming = entries
            .takeWhile((row) => !known.containsKey(row.id))
            .where((row) => row.uid != widget.owner)
            .length;
        if (!_loaded || incoming > 0 || _pending > 0) {
          // Invalidate only after the server has accepted a detail request.
          _shelf.invalidateInbox();
          unawaited(context.read<Unread?>()?.refresh(afterRead: true));
        }
        _loaded = true;
        if (!_atEnd && _rows.isNotEmpty) {
          // The user scrolled away after the request started. Keep their current position.
          if (incoming > _pending) _pending = incoming;
          return;
        }
        _pending = 0;
        if (!_olderError) _error = null;
        for (final row in entries.reversed) {
          if (row.uid != widget.owner || known.containsKey(row.id)) continue;
          if (_sent.isEmpty) break;
          final i = _sent.lastIndexWhere((e) => e.description == row.description);
          if (i >= 0) _sent.removeAt(i);
        }
        // Keep already fetched pages only when the refreshed head overlaps them.
        // Otherwise the next request must fill the gap before older rows can reappear.
        final boundary = entries.isEmpty
            ? -1
            : _rows.indexWhere((row) => row.id == entries.last.id);
        final tail = page.more && boundary >= 0 ? _rows.skip(boundary + 1) : const <Entry>[];
        known.clear();
        for (final row in entries) {
          known[row.id] = row;
        }
        for (final row in tail) {
          known.putIfAbsent(row.id, () => row);
        }
        _offset = next + known.length - entries.map((e) => e.id).toSet().length;
        _more = page.more && (boundary < 0 || _more);
      }
      _rows
        ..clear()
        ..addAll(known.values);
    } catch (e) {
      if (mounted && _request == request && (!background || _rows.isEmpty)) {
        _error = errorText(e);
        _olderError = older;
      }
    } finally {
      if (mounted && _request == request) {
        setState(() {
          _request = null;
          _loadingOlder = false;
        });
        if (older && _atEnd && _pending > 0) unawaited(_load(background: true));
        _queueOlderCheck();
      }
    }
  }

  void _bottom() {
    if (!_scroll.hasClients) return;
    final duration = context.read<Preferences>().timing(context, 220);
    if (duration == Duration.zero) {
      _scroll.jumpTo(0);
    } else {
      _scroll.animateTo(0, duration: duration, curve: Curves.easeOutCubic);
    }
    if (_atEnd && _pending > 0 && _request == null) unawaited(_load(background: true));
  }

  void _reply(Entry row) {
    final plain = InlineImages(MessageQuote.parse(row.description)?.body ?? row.description)
        .preview()
        .split('\n')
        .lastWhere((l) => l.trim().isNotEmpty, orElse: () => '')
        .trim();
    setState(() => _quote = (id: row.id, text: plain.characters.take(80).toString()));
    focusInput();
  }

  Future<void> _locateQuote(String id) async {
    if (_locating || !_canRead || !_scroll.hasClients) return;
    _locating = true;
    final start = _scroll.offset;
    final duration = context.read<Preferences>().timing(context, 220);
    var found = false;
    try {
      bool available() => _rows.any((row) => row.id == id);
      for (var i = 0; !available() && _more && _request == null && i < 8; i++) {
        await _load(older: true);
        if (!_canRead || _error != null) return;
      }
      if (!available() || !_canRead) return;
      setState(() => _quoteTarget = id);
      // A reversed, variable-height list only builds visible children. Walk
      // bounded viewport steps until the target row actually has a context.
      await WidgetsBinding.instance.endOfFrame;
      if (!_canRead || !_scroll.hasClients) return;
      if (_quoteAnchor.currentContext == null) _scroll.jumpTo(0);
      for (var i = 0; _canRead && _scroll.hasClients && i < 100; i++) {
        await WidgetsBinding.instance.endOfFrame;
        if (!_canRead || !_scroll.hasClients) return;
        final target = _quoteAnchor.currentContext;
        if (target != null && target.mounted) {
          found = true;
          await Scrollable.ensureVisible(
            target,
            alignment: .42,
            duration: duration,
            curve: Curves.easeOutCubic,
          );
          return;
        }
        final position = _scroll.position;
        final next = (position.pixels + position.viewportDimension * .75).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        );
        if (next <= position.pixels) break;
        position.jumpTo(next);
      }
    } finally {
      _locating = false;
      if (mounted && !found) {
        setState(() => _quoteTarget = null);
        if (_scroll.hasClients) _scroll.jumpTo(start.clamp(0, _scroll.position.maxScrollExtent));
        if (mounted && _canRead) toast(context, context.l10n.quotedMessageUnavailable);
      }
    }
  }

  int? _recallId(Entry row) {
    if (row.uid != widget.owner || _sending || _recalling) return null;
    final id = int.tryParse(row.id, radix: 10);
    return id != null && id > 0 && id.toString() == row.id ? id : null;
  }

  Future<void> _recall(Entry row, int id) async {
    if (_recallId(row) != id || !_sameSession) return;
    final allowed = await confirm(
      context,
      context.l10n.recallQuestion,
      context.l10n.confirmRecall,
      body: context.l10n.recallNotice,
    );
    if (!allowed ||
        !mounted ||
        _recallId(row) != id ||
        !_sameSession ||
        !_rows.any((e) => e.id == row.id && e.uid == widget.owner)) {
      return;
    }
    // An older request may still contain this message. Pause polling until the
    // server acknowledges the recall, then resume at the corrected offset.
    _request?.cancel();
    _request = null;
    setState(() {
      _recalling = true;
      _loadingOlder = false;
    });
    try {
      await _library.recallMessage(id);
      if (!_sameSession) return;
      _shelf.invalidateInbox();
      if (!mounted) return;
      _recalled.add(row.id);
      _rows.removeWhere((e) => e.id == row.id);
      if (_offset > 0) _offset--;
      if (_quote?.id == row.id) _quote = null;
      toast(context, context.l10n.messageRecalled);
    } catch (e) {
      if (mounted && _sameSession) {
        toast(context, context.l10n.recallFailed(context.l10n.issue(errorText(e))));
      }
    } finally {
      if (mounted) {
        setState(() => _recalling = false);
        if (_rows.isEmpty && _more) unawaited(_load());
      }
    }
  }

  Future<void> _send() async {
    final body = _field.text.trim();
    if (_sending ||
        _inserting ||
        _recalling ||
        body.isEmpty ||
        !_sameSession ||
        _accounts.busy(Site.main)) {
      return;
    }
    context.touch(TouchStrength.medium);
    final quote = _quote;
    final text = quote == null ? body : MessageQuote.write(quote.id, quote.text, body);
    final avatar = context.read<Accounts>().profile(Site.main)?.avatar ?? '';
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await _library.sendMessage(widget.uid, text);
      if (!_sameSession) return;
      _shelf.setDraft(_draftKey, '');
      _shelf.invalidateInbox();
      if (!mounted) return;
      _field.clear();
      _quote = null;
      _sent.insert(
        0,
        Entry(
          kind: Kind.message,
          id: 'local:${DateTime.now().microsecondsSinceEpoch}',
          uid: widget.owner,
          avatar: avatar,
          title: '',
          description: text,
          when: DateTime.now().toIso8601String(),
        ),
      );
      if (_scroll.hasClients) _scroll.jumpTo(0);
      _atEnd = true;
      unawaited(_load());
    } catch (e) {
      if (mounted) _sendError = context.l10n.notSent(context.l10n.issue(errorText(e)));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _history() {
    final count = _rows.length + _sent.length;
    if (count == 0) {
      if (_request != null) return const Center(child: CircularProgressIndicator());
      return StatusPanel(
        context.l10n.optionalIssue(_error) ?? context.l10n.firstMessage,
        icon: Icons.forum_outlined,
        onTap: _error == null ? null : _load,
      );
    }
    return Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<ScrollMetricsNotification>(
            onNotification: (notification) {
              if (notification.depth == 0) _queueOlderCheck();
              return false;
            },
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              itemCount: count + 1,
              itemBuilder: (context, i) {
                if (i == count) {
                  if (_error != null) {
                    return Center(
                      child: TextButton(
                        onPressed: () => _load(older: _olderError),
                        child: Text(context.l10n.retryIssue(context.l10n.issue(_error!))),
                      ),
                    );
                  }
                  if (!_more) return const SizedBox.shrink();
                  return SizedBox(
                    height: 48,
                    child: _loadingOlder
                        ? Center(
                            child: SizedBox.square(
                              dimension: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                semanticsLabel: context.l10n.earlierMessages,
                              ),
                            ),
                          )
                        : null,
                  );
                }
                final item = i < _sent.length ? _sent[i] : _rows[i - _sent.length];
                final id = _recallId(item);
                final target = item.id == _quoteTarget;
                return ColoredBox(
                  key: ValueKey(item.id),
                  color: target
                      ? Theme.of(context).colorScheme.secondaryContainer.withValues(alpha: .35)
                      : Colors.transparent,
                  child: MessageRow(
                    item,
                    Feed.conversation,
                    key: target ? _quoteAnchor : null,
                    onReply: _sending ? null : () => _reply(item),
                    onRecall: id == null ? null : () => _recall(item, id),
                    onQuoteTap: _locateQuote,
                  ),
                );
              },
            ),
          ),
        ),
        if (!_atEnd || _pending > 0)
          Positioned(
            right: 12,
            bottom: 10,
            child: ChatLatestButton(pending: _pending, onPressed: _bottom),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final switching = context.select<Accounts, bool>((a) => a.busy(Site.main));
    final locked = switching || _sending || _inserting || _recalling;
    return Column(
      children: [
        Expanded(child: _history()),
        if (_sendError != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _sendError!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c.error),
              ),
            ),
          ),
        if (_quote != null)
          ListTile(
            dense: true,
            leading: const Icon(Icons.format_quote_rounded),
            title: Text(_quote!.text, maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: IconButton(
              tooltip: context.l10n.cancelQuote,
              onPressed: context.touchAction(_sending ? null : () => setState(() => _quote = null)),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              panelButtons(
                _field,
                owner: widget.owner,
                enabled: !locked,
                onBusy: (busy) => setState(() => _inserting = busy),
              ),
              Expanded(
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(LogicalKeyboardKey.enter, control: true): _send,
                    const SingleActivator(LogicalKeyboardKey.enter, meta: true): _send,
                  },
                  child: TextField(
                    controller: _field,
                    focusNode: panelFocus,
                    onTap: resumeTyping,
                    // Keep the focused field editable while the request is in
                    // flight. Toggling readOnly during send makes desktop and
                    // mobile IMEs dismiss and reopen, which looks like a
                    // keyboard flicker.
                    readOnly: _inserting || switching,
                    keyboardType: TextInputType.multiline,
                    minLines: 1,
                    maxLines: MediaQuery.sizeOf(context).height < 450 ? 1 : 4,
                    decoration: InputDecoration(
                      hintText: context.l10n.messageHint,
                      filled: true,
                      fillColor: c.surfaceContainerHigh,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(23),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ValueListenableBuilder(
                valueListenable: _field,
                builder: (context, value, _) => IconButton.filled(
                  tooltip: context.l10n.sendMessage,
                  onPressed: locked || value.text.trim().isEmpty ? null : _send,
                  icon: _sending
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ),
            ],
          ),
        ),
        inputPanel(_field, owner: widget.owner, enabled: !locked),
      ],
    );
  }
}
