import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../player/playback.dart';
import 'core.dart';
import 'document_page.dart';
import 'login.dart';
import 'motion.dart';
import 'quick_phrases.dart';
import 'input_panels.dart';

Future<bool> writeComment(BuildContext context, Entry item, {Entry? reply}) async {
  final playback = context.read<Playback?>();
  final player = playback?.item?.key == item.key ? playback : null;
  final ok = await _duringComposition(context, player, () async {
    if (!context.read<Accounts>().signedIn && (!await signIn(context) || !context.mounted)) {
      return false;
    }
    return _show(context, _Composer(item, reply: reply), player);
  });
  if (ok && context.mounted) {
    toast(context, reply == null ? context.l10n.commentSent : context.l10n.replySent);
  }
  return ok;
}

Future<void> writeBullet(BuildContext context, Entry item) async {
  final p = context.read<Playback>();
  if (p.item?.key != item.key || !p.ready || p.live || p.local) return;
  final at = p.position;
  final ok = await _duringComposition(context, p, () async {
    if (!context.read<Accounts>().signedIn && (!await signIn(context) || !context.mounted)) {
      return false;
    }
    if (p.item?.key != item.key || !p.ready) return false;
    return _show(context, _Composer(item, at: at), p);
  });
  if (context.mounted && ok) toast(context, context.l10n.bulletSent(durationLabel(at.inSeconds)));
}

Future<bool> _duringComposition(
  BuildContext context,
  Playback? player,
  Future<bool> Function() body,
) async {
  final controller = player?.controller;
  final session = context.read<Accounts>().sessionVersion;
  final resume = player?.playing == true;
  Future<bool> edit() async {
    if (resume) await player!.setPlaying(false);
    try {
      return context.mounted && await body();
    } finally {
      if (resume &&
          context.mounted &&
          context.read<Accounts>().sessionVersion == session &&
          player!.controller == controller &&
          player.ready &&
          ModalRoute.isCurrentOf(context) == true) {
        await player.setPlaying(true);
      }
    }
  }

  return player == null ? edit() : player.duringComposition(edit);
}

Future<bool> _show(BuildContext context, _Composer composer, Playback? player) async {
  final prefs = context.read<Preferences>();
  final duration = prefs.timing(context, 230);
  return await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        sheetAnimationStyle: AnimationStyle(duration: duration, reverseDuration: duration),
        constraints: const BoxConstraints(maxWidth: 680),
        builder: (_) => player == null
            ? composer
            : ChangeNotifierProvider.value(value: player, child: composer),
      ) ??
      false;
}

class _Composer extends StatefulWidget {
  const _Composer(this.item, {this.reply, this.at});
  final Entry item;
  final Entry? reply;
  final Duration? at;

  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends State<_Composer> with InputPanels<_Composer> {
  Map<int, String> get colors => <int, String>{
    0xffffff: context.l10n.white,
    0xff6961: context.l10n.coral,
    0xffd54f: context.l10n.gold,
    0x80ed99: context.l10n.mint,
    0x64d8ff: context.l10n.skyBlue,
    0xc09aff: context.l10n.lilac,
    0xff9dc9: context.l10n.pink,
  };
  final _focus = FocusNode();
  late Shelf _shelf;
  late final _key = _bullet
      ? 'bullet:${widget.item.key}'
      : 'comment:${widget.item.key}:${widget.reply?.id ?? 0}';
  late final _field = TextEditingController(text: _shelf.draft(_key));
  bool get _bullet => widget.at != null;
  bool _sending = false, _inserting = false;
  String? _error;
  int _color = 0xffffff, _mode = 1;

  @override
  void initState() {
    super.initState();
    _shelf = context.read<Shelf>();
    _field.selection = TextSelection.collapsed(offset: _field.text.length);
    _field.addListener(() {
      _shelf.setDraft(_key, _field.text);
      if (_error != null) setState(() => _error = null);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The active identity and its draft must change together.
    final shelf = context.watch<Shelf>();
    if (shelf == _shelf) return;
    _shelf = shelf;
    _error = null;
    final draft = shelf.draft(_key);
    _field.value = TextEditingValue(
      text: draft,
      selection: TextSelection.collapsed(offset: draft.length),
    );
  }

  @override
  void dispose() {
    _focus.dispose();
    _field.dispose();
    super.dispose();
  }

  void _insert(String phrase, int limit) {
    final value = _field.value;
    final selection = value.selection;
    final start = selection.isValid ? selection.start : value.text.length;
    final end = selection.isValid ? selection.end : start;
    final text = value.text.replaceRange(start, end, phrase);
    if (text.characters.length > limit) {
      setState(() => _error = context.l10n.phraseTooLong);
      return;
    }
    _field.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + phrase.length),
    );
    if (!context.read<Preferences>().tv) _focus.requestFocus();
  }

  Future<void> _submit() async {
    final body = _field.text.trim();
    if (body.isEmpty || _sending || _inserting || context.read<Accounts>().busy(Site.main)) return;
    final current = context.read<Accounts>().owner;
    if (current == 'guest' || current != _shelf.owner) {
      setState(() => _error = context.l10n.accountSwitched);
      return;
    }
    final item = widget.item;
    final api = context.read<Library>();
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      if (widget.at case final Duration position) {
        final playback = context.read<Playback>();
        if (playback.item?.key != item.key || !playback.ready) {
          if (mounted) setState(() => _error = context.l10n.videoSwitched);
          return;
        }
        await api.sendBullet(item.id, body, position, mode: _mode, color: _color);
        playback.echoBullet(item, body, position, _mode, _color);
      } else {
        final parent = widget.reply == null ? 0 : int.parse(widget.reply!.id);
        await api.comment(item, body, parent: parent);
      }
      _shelf.setDraft(_key, '');
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = context.l10n.composerIssue(errorText(e), bullet: _bullet));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Widget _bulletStyle() {
    final c = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.bulletPosition, style: Theme.of(context).textTheme.labelMedium),
        Wrap(
          spacing: 8,
          children: [
            for (final (value, label, icon) in [
              (1, context.l10n.scrolling, Icons.arrow_back_rounded),
              (5, context.l10n.top, Icons.vertical_align_top_rounded),
              (4, context.l10n.bottom, Icons.vertical_align_bottom_rounded),
            ])
              ChoiceChip(
                avatar: Icon(icon, size: 16),
                label: Text(label),
                showCheckmark: false,
                selected: _mode == value,
                onSelected: _sending ? null : (_) => setState(() => _mode = value),
              ),
          ],
        ),
        Text(context.l10n.bulletColor, style: Theme.of(context).textTheme.labelMedium),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final entry in colors.entries)
                IconButton(
                  isSelected: _color == entry.key,
                  tooltip: entry.value,
                  onPressed: _sending ? null : () => setState(() => _color = entry.key),
                  icon: Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xff000000 | entry.key),
                      border: Border.all(
                        color: _color == entry.key ? c.primary : c.outlineVariant,
                        width: _color == entry.key ? 2 : 1,
                      ),
                    ),
                    child: _color == entry.key
                        ? const Icon(Icons.done_rounded, size: 18, color: Colors.black87)
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final reply = widget.reply;
    final title = _bullet
        ? context.l10n.sendBulletAt(durationLabel(widget.at!.inSeconds))
        : reply == null
        ? context.l10n.writeComment
        : context.l10n.replyTo(
            reply.author.isEmpty ? context.l10n.accountNumber(reply.uid) : reply.author,
          );
    final limit = _bullet ? 100 : 500;
    final prefs = context.watch<Preferences>();
    final currentShelf = _bullet ? context.watch<Shelf>() : null;
    final phrases = !_bullet
        ? const <String>[]
        : !prefs.on(Option.privateMode) && currentShelf == _shelf && _shelf.phrases.isNotEmpty
        ? _shelf.phrases
        : defaultPhrases(context);
    final switching = context.select<Accounts, bool>((a) => a.busy(Site.main));
    final locked = _sending || _inserting || switching;
    return PopScope(
      canPop: !_sending,
      child: Padding(
        padding: EdgeInsets.only(bottom: panelOpen ? 0 : MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: theme.textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (!_sending) const ContentRulesIcon(),
                          IconButton(
                            tooltip: context.l10n.close,
                            onPressed: _sending ? null : () => Navigator.pop(context),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                      if (reply != null && reply.description.isNotEmpty && !reply.sensitive)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            reply.description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                          ),
                        ),
                      CallbackShortcuts(
                        bindings: {
                          const SingleActivator(LogicalKeyboardKey.enter, control: true): _submit,
                          const SingleActivator(LogicalKeyboardKey.enter, meta: true): _submit,
                        },
                        child: TextField(
                          controller: _field,
                          focusNode: _focus,
                          autofocus: true,
                          onTap: closePanel,
                          readOnly: locked,
                          maxLength: limit,
                          minLines: _bullet ? 1 : 3,
                          maxLines: _bullet ? 1 : 6,
                          keyboardType: _bullet ? TextInputType.text : TextInputType.multiline,
                          textInputAction: _bullet ? TextInputAction.send : TextInputAction.newline,
                          onSubmitted: _bullet ? (_) => _submit() : null,
                          decoration: InputDecoration(
                            hintText: _bullet
                                ? context.l10n.bulletPrompt
                                : reply == null
                                ? context.l10n.commentPrompt
                                : context.l10n.replyPrompt,
                            counterText: '',
                            filled: true,
                            fillColor: c.surfaceContainerHigh,
                            border: OutlineInputBorder(
                              borderSide: BorderSide.none,
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                      if (_bullet && prefs.on(Option.quickBullets))
                        QuickPhraseRow(
                          phrases: phrases,
                          onInsert: _sending || _inserting
                              ? null
                              : (value) => _insert(value, limit),
                        ),
                      if (_bullet) _bulletStyle(),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _error!,
                            style: theme.textTheme.bodySmall?.copyWith(color: c.error),
                          ),
                        ),
                      const SizedBox(height: 8),
                      ValueListenableBuilder(
                        valueListenable: _field,
                        builder: (context, value, _) => Row(
                          children: [
                            panelButtons(
                              _field,
                              owner: _shelf.owner,
                              enabled: !locked,
                              accounts: true,
                              limit: limit,
                              onBusy: _bullet ? null : (busy) => setState(() => _inserting = busy),
                            ),
                            Expanded(
                              child: Text(
                                '${value.text.characters.length} / $limit',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                            ),
                            FilledButton.icon(
                              onPressed: locked || value.text.trim().isEmpty ? null : _submit,
                              icon: _sending
                                  ? const SizedBox.square(
                                      dimension: 16,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : const Icon(Icons.send_rounded, size: 18),
                              label: Text(_error != null ? context.l10n.retry : context.l10n.send),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              inputPanel(
                _field,
                owner: _shelf.owner,
                limit: limit,
                resizeForKeyboard: false,
                enabled: !locked,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
