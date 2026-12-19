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
import '../domain/content.dart';
import '../domain/inline_images.dart';
import 'core.dart';
import 'insert_image.dart';
import 'member.dart';
import 'message_row.dart';
import 'motion.dart';

Future<void> openConversation(BuildContext context, String uid, String name, String avatar) {
  final owner = context.read<Accounts>().owner;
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
            child: Conversation(uid: uid, owner: owner),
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
    final active = context.select<Accounts, String>((a) => a.owner);
    if (active != owner || active == 'guest' || uid == active || (int.tryParse(uid) ?? 0) <= 0) {
      return StatusPanel(context.l10n.conversationUnavailable);
    }
    return _Thread(uid, owner, key: ValueKey((owner, uid)));
  }
}

class _Thread extends StatefulWidget {
  const _Thread(this.uid, this.owner, {super.key});
  final String uid, owner;
  @override
  State<_Thread> createState() => _ThreadState();
}

class _ThreadState extends State<_Thread> {
  final _scroll = ScrollController(keepScrollOffset: false);
  final _field = TextEditingController();
  final _focus = FocusNode();
  final _rows = <Entry>[];
  final _sent = <Entry>[];
  final _recalled = <String>{};
  bool _recalling = false;
  late final _shelf = context.read<Shelf>();
  late final _library = context.read<Library>();
  late final Timer _timer;
  OttohubCancellationToken? _request;
  String? _error, _sendError;
  bool _more = false, _sending = false, _atEnd = true, _inserting = false;
  int _offset = 0;
  ({String id, String text})? _quote;
  String get _draftKey => 'message:${widget.uid}';

  @override
  void initState() {
    super.initState();
    _field.text = _shelf.draft(_draftKey);
    _field.addListener(() => _shelf.setDraft(_draftKey, _field.text));
    _scroll.addListener(_onScroll);
    unawaited(_load());
    _timer = Timer.periodic(const Duration(seconds: 12), (_) {
      if (_atEnd &&
          _request == null &&
          !_sending &&
          !_recalling &&
          _error == null &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed &&
          ModalRoute.of(context)?.isCurrent == true) {
        unawaited(_load());
      }
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _request?.cancel();
    _request = null;
    _scroll.dispose();
    _field.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onScroll() {
    final end = _scroll.offset < 64;
    if (end != _atEnd) setState(() => _atEnd = end);
    if (_scroll.position.extentAfter < 160 && _more && _request == null && _error == null) {
      unawaited(_load(older: true));
    }
  }

  Future<void> _load({bool older = false}) async {
    if (_recalling) return;
    _request?.cancel();
    final request = _request = OttohubCancellationToken();
    setState(() => _error = null);
    try {
      final page = await _library.load(
        (feed: Feed.conversation, argument: widget.uid),
        older ? _offset : 0,
        request,
      );
      if (!mounted || _request != request) return;
      // Pages are newest first. Offset counts server rows, never local echoes.
      final entries = page.entries.where((e) => !_recalled.contains(e.id)).toList();
      final next = page.next - (page.entries.length - entries.length);
      final known = {for (final row in _rows) row.id: row};
      if (older) {
        final before = known.length;
        for (final row in entries) {
          known[row.id] = row;
        }
        _more = page.more && next > _offset && known.length > before;
        _offset = next;
      } else {
        if (!_atEnd && _rows.isNotEmpty) return;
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
      if (mounted && _request == request) _error = errorText(e);
    } finally {
      if (mounted && _request == request) setState(() => _request = null);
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
  }

  void _reply(Entry row) {
    final plain = InlineImages(row.description)
        .preview()
        .split('\n')
        .lastWhere((l) => l.trim().isNotEmpty, orElse: () => '')
        .trim();
    setState(() => _quote = (id: row.id, text: plain.characters.take(80).toString()));
    _focus.requestFocus();
  }

  int? _recallId(Entry row) {
    if (row.uid != widget.owner || _sending || _recalling) return null;
    final id = int.tryParse(row.id, radix: 10);
    return id != null && id > 0 && id.toString() == row.id ? id : null;
  }

  Future<void> _recall(Entry row, int id) async {
    if (_recallId(row) != id || context.read<Accounts>().owner != widget.owner) return;
    final allowed = await confirm(
      context,
      context.l10n.recallQuestion,
      context.l10n.confirmRecall,
      body: context.l10n.recallNotice,
    );
    if (!allowed ||
        !mounted ||
        _recallId(row) != id ||
        context.read<Accounts>().owner != widget.owner ||
        !_rows.any((e) => e.id == row.id && e.uid == widget.owner)) {
      return;
    }
    // An older request may still contain this message. Pause polling until the
    // server acknowledges the recall, then resume at the corrected offset.
    _request?.cancel();
    _request = null;
    setState(() => _recalling = true);
    try {
      await _library.recallMessage(id);
      _shelf.invalidateInbox();
      if (!mounted || context.read<Accounts>().owner != widget.owner) return;
      _recalled.add(row.id);
      _rows.removeWhere((e) => e.id == row.id);
      if (_offset > 0) _offset--;
      if (_quote?.id == row.id) _quote = null;
      toast(context, context.l10n.messageRecalled);
    } catch (e) {
      if (mounted && context.read<Accounts>().owner == widget.owner) {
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
        context.read<Accounts>().owner != widget.owner) {
      return;
    }
    final text = _quote == null ? body : '> ${_quote!.text}\n$body';
    final avatar = context.read<Accounts>().profile(Site.main)?.avatar ?? '';
    setState(() {
      _sending = true;
      _sendError = null;
    });
    try {
      await _library.sendMessage(widget.uid, text);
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
                      onPressed: () => _load(older: !_atEnd),
                      child: Text(context.l10n.retryIssue(context.l10n.issue(_error!))),
                    ),
                  );
                }
                if (!_more) return const SizedBox.shrink();
                return Center(
                  child: TextButton(
                    onPressed: _request == null && !_recalling ? () => _load(older: true) : null,
                    child: Text(context.l10n.earlierMessages),
                  ),
                );
              }
              final item = i < _sent.length ? _sent[i] : _rows[i - _sent.length];
              final id = _recallId(item);
              return MessageRow(
                item,
                Feed.conversation,
                key: ValueKey(item.id),
                onReply: _sending ? null : () => _reply(item),
                onRecall: id == null ? null : () => _recall(item, id),
              );
            },
          ),
        ),
        if (!_atEnd)
          Positioned(
            right: 12,
            bottom: 10,
            child: IconButton.filledTonal(
              tooltip: context.l10n.latestMessage,
              onPressed: _bottom,
              icon: const Icon(Icons.arrow_downward_rounded),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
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
              onPressed: _sending ? null : () => setState(() => _quote = null),
              icon: const Icon(Icons.close_rounded),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              InsertImage(
                field: _field,
                owner: widget.owner,
                enabled: !_sending && !_recalling,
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
                    focusNode: _focus,
                    readOnly: _sending || _inserting,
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
                  onPressed: _sending || _inserting || _recalling || value.text.trim().isEmpty
                      ? null
                      : _send,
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
      ],
    );
  }
}
