import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';
import 'package:provider/provider.dart';

import 'motion.dart';
import '../l10n/strings.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'feeds.dart';
import 'browse.dart';
import '../domain/content_link.dart';
import 'settings.dart';
import 'filters.dart';
import 'tv_number_pad.dart';

const _categories = <Feed, IconData>{
  Feed.videosFound: Icons.smart_display_outlined,
  Feed.postsFound: Icons.forum_outlined,
  Feed.imagesFound: Icons.photo_library_outlined,
  Feed.usersFound: Icons.person_outline_rounded,
  Feed.channelsFound: Icons.tag_rounded,
  Feed.mediaFound: Icons.folder_open_rounded,
};

class SearchPage extends StatefulWidget {
  const SearchPage({this.initial = '', this.tag, super.key});
  final Object? tag;
  final String initial;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> with SingleTickerProviderStateMixin {
  late final _text = TextEditingController(text: widget.initial.trim());
  late final _categoriesShown = context.read<Preferences>().tabs(TabArea.search);
  late final _tabs = TabController(
    length: _categoriesShown.length,
    initialIndex: context.read<Preferences>().firstTab(TabArea.search),
    vsync: this,
  );
  late String _query = widget.initial.trim();
  final _field = FocusNode();
  final _request = OttohubCancellationToken();
  late final _tags = context.read<Library>().artTags(_request);
  bool _editHistory = false, _expanded = false;
  int _revision = 0;

  Future<void> _openNumber([String initial = '']) async {
    final result = await showDialog<ContentLink>(
      context: context,
      builder: (dialog) => TvNumberPad(
        title: dialog.l10n.enterVideoId,
        prefix: 'OV',
        initial: initial,
        isValid: (digits) => ContentLink.of(Kind.video, digits) != null,
        onSubmit: (digits) => Navigator.pop(dialog, ContentLink.of(Kind.video, digits)),
      ),
    );
    if (result != null && mounted) await openContentLink(context, result);
  }

  void _search(String value, [Feed? category]) {
    final word = value.trim();
    if (word.isEmpty) {
      _clear();
      return;
    }
    _field.unfocus();
    _text.value = TextEditingValue(
      text: word,
      selection: TextSelection.collapsed(offset: word.length),
    );
    final direct = category == null
        ? ContentLink.parse(word, numericVideo: _categoriesShown[_tabs.index] == Feed.videosFound)
        : null;
    if (direct != null) {
      openContentLink(context, direct);
      return;
    }
    final prefs = context.read<Preferences>();
    if (!prefs.on(Option.privateMode) && prefs.on(Option.recordSearch)) {
      context.read<Shelf>().search(word);
    }
    if (category != null) _tabs.index = _categoriesShown.indexOf(category);
    setState(() {
      _editHistory = false;
      _query = word;
      _revision++;
    });
  }

  void _clear() {
    _text.clear();
    setState(() {
      _query = '';
      _editHistory = false;
    });
    _field.requestFocus();
  }

  @override
  void dispose() {
    _request.cancel();
    _tabs.dispose();
    _text.dispose();
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final scale = MediaQuery.textScalerOf(context);
    final hasInput = _text.text.isNotEmpty;
    final category = _categoriesShown[_tabs.index];
    final page = Scaffold(
      appBar: AppBar(
        toolbarHeight: 62 + (scale.scale(16) - 16).clamp(0, 40),
        titleSpacing: 0,
        leadingWidth: 48,
        centerTitle: true,
        title: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Row(
            children: [
              Expanded(
                child: SharedVisual(
                  tag: widget.tag,
                  option: Option.heroSearch,
                  keep: true,
                  child: Material(
                    color: c.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(32),
                    child: TextField(
                      focusNode: _field,
                      controller: _text,
                      autofocus:
                          widget.initial.trim().isEmpty &&
                          !prefs.tv &&
                          prefs.on(Option.searchFocus),
                      onSubmitted: _search,
                      onChanged: (value) => setState(() {
                        if (value.trim() != _query) _query = '';
                        _editHistory = false;
                      }),
                      textInputAction: TextInputAction.search,
                      style: prefs.tv ? theme.textTheme.titleLarge : theme.textTheme.bodyLarge,
                      textAlignVertical: TextAlignVertical.center,
                      decoration: InputDecoration(
                        hintText: prefs.tv
                            ? context.l10n.tvSearchHint(context.l10n.feed(category))
                            : MediaQuery.sizeOf(context).width < 360 || scale.scale(14) > 18
                            ? context.l10n.searchIn(context.l10n.feed(category))
                            : context.l10n.searchHint(context.l10n.feed(category)),
                        hintStyle: theme.textTheme.bodyMedium?.copyWith(
                          color: c.onSurfaceVariant,
                          fontSize: prefs.tv ? 18 : null,
                        ),
                        isDense: true,
                        constraints: const BoxConstraints(minHeight: 48),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                        border: InputBorder.none,
                        suffixIcon: !hasInput
                            ? null
                            : IconButton(
                                tooltip: context.l10n.clear,
                                onPressed: _clear,
                                icon: const Icon(Icons.cancel_rounded, size: 20),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: context.l10n.search,
                color: c.primary,
                onPressed: () => _search(_text.text),
                icon: const Icon(Icons.search_rounded),
              ),
            ],
          ),
        ),
        actions: const [SizedBox(width: 6)],
      ),
      body: SafeArea(
        child: _query.isNotEmpty
            ? FeedTabs(
                _categoriesShown,
                argument: _query,
                controller: _tabs,
                key: ValueKey(_revision),
                tv: prefs.tv,
              )
            : _suggestions(context, prefs),
      ),
    );
    if (!prefs.tv) return page;
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (_, event) {
        if (_field.hasFocus || event is KeyUpEvent) return KeyEventResult.ignored;
        final digit = remoteDigit(event.logicalKey);
        if (digit == null) return KeyEventResult.ignored;
        if (event is KeyDownEvent) _openNumber(digit);
        return KeyEventResult.handled;
      },
      child: page,
    );
  }

  Widget _suggestions(BuildContext context, Preferences prefs) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final shelf = context.watch<Shelf>();
    final hidden = prefs.on(Option.privateMode);
    final input = _text.text.trim();
    final current = _categoriesShown[_tabs.index];
    final roomy = MediaQuery.sizeOf(context).width >= MediaQuery.textScalerOf(context).scale(360);
    final direct = ContentLink.parse(input, numericVideo: current == Feed.videosFound);
    final history = hidden || !prefs.on(Option.showSearchHistory)
        ? <String>[]
        : shelf.queries.where((word) => word.toLowerCase().contains(input.toLowerCase())).toList();
    final all = _expanded || _editHistory;
    Widget heading(String title, IconData icon, [List<Widget> actions = const []]) =>
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(icon, size: 20, color: c.primary),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: theme.textTheme.titleSmall)),
              ...actions,
            ],
          ),
        );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 860),
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            if (prefs.tv)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Wrap(
                  spacing: 16,
                  runSpacing: 8,
                  children: [
                    FilledButton.tonalIcon(
                      autofocus: true,
                      icon: const Icon(Icons.keyboard_outlined),
                      label: Text(context.l10n.showKeyboard),
                      onPressed: () {
                        _field.requestFocus();
                        SystemChannels.textInput.invokeMethod<void>('TextInput.show');
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.dialpad_rounded),
                      label: Text(context.l10n.enterVideoId),
                      onPressed: _openNumber,
                    ),
                  ],
                ),
              ),
            if (input.isEmpty) ...[
              heading(context.l10n.searchScope, Icons.manage_search_rounded),
              FilterBar<Feed>(
                value: current,
                options: {
                  for (final category in _categoriesShown) category: context.l10n.feed(category),
                },
                onChanged: (v) {
                  setState(() => _tabs.index = _categoriesShown.indexOf(v));
                  if (!prefs.tv) _field.requestFocus();
                },
                wrap: true,
              ),
              if (history.isEmpty && !hidden)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    context.l10n.searchExamples,
                    style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                  ),
                ),
            ] else ...[
              if (direct != null)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 6),
                  leading: Icon(Icons.open_in_new_rounded, color: c.primary),
                  title: Text(
                    context.l10n.openLink(context.l10n.link(direct)),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: const Icon(Icons.arrow_forward_rounded, size: 19),
                  onTap: () {
                    _field.unfocus();
                    openContentLink(context, direct);
                  },
                ),
              Material(
                color: c.secondaryContainer,
                clipBehavior: Clip.antiAlias,
                borderRadius: BorderRadius.circular(18),
                child: ListTile(
                  leading: Icon(_categories[current], color: c.onSecondaryContainer),
                  title: Text(
                    context.l10n.searchFor(context.l10n.feed(current), input),
                    maxLines: roomy ? 1 : 2,
                    style: theme.textTheme.titleSmall?.copyWith(color: c.onSecondaryContainer),
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: roomy
                      ? Icon(Icons.arrow_forward_rounded, color: c.onSecondaryContainer)
                      : null,
                  onTap: () => _search(input, current),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final category in _categoriesShown.where((f) => f != current))
                    ActionChip(
                      avatar: Icon(_categories[category], size: 17),
                      label: Text(context.l10n.feed(category)),
                      shape: const StadiumBorder(),
                      onPressed: () => _search(input, category),
                    ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            if (hidden || !prefs.on(Option.recordSearch))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  children: [
                    Icon(Icons.visibility_off_outlined, color: c.onSurfaceVariant, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        hidden ? context.l10n.privateSearch : context.l10n.searchPaused,
                        style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            if (history.isNotEmpty) ...[
              heading(context.l10n.searchHistory, Icons.history_rounded, [
                IconButton(
                  tooltip: _editHistory ? context.l10n.doneEditing : context.l10n.editHistory,
                  icon: Icon(_editHistory ? Icons.done_rounded : Icons.edit_outlined, size: 20),
                  onPressed: () => setState(() => _editHistory = !_editHistory),
                ),
                if (input.isEmpty) const ClearSearchHistory(compact: true),
              ]),
              AnimatedSize(
                duration: prefs.timing(context, 200),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topLeft,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 2,
                  children: [
                    for (final word in history.take(all ? history.length : 8))
                      InputChip(
                        key: ValueKey(word),
                        shape: const StadiumBorder(),
                        side: BorderSide.none,
                        backgroundColor: c.surfaceContainerHigh,
                        label: Text(word, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onPressed: _editHistory ? null : () => _search(word, current),
                        deleteButtonTooltipMessage: context.l10n.deleteWord(word),
                        onDeleted: !_editHistory
                            ? null
                            : () {
                                shelf.removeQuery(word);
                                if (history.length == 1) setState(() => _editHistory = false);
                              },
                      ),
                    if (history.length > 8 && !_editHistory)
                      ExpandControl(
                        expanded: all,
                        onPressed: () => setState(() => _expanded = !all),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (input.isEmpty) ...[
              if (_categoriesShown.contains(Feed.imagesFound) &&
                  prefs.on(Option.artTags) &&
                  !hidden)
                FutureBuilder<List<String>>(
                  future: _tags,
                  builder: (context, snapshot) {
                    final tags = snapshot.data;
                    if (tags == null || tags.isEmpty) return const SizedBox.shrink();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        heading(context.l10n.popularArtTags, Icons.local_fire_department_outlined),
                        LayoutBuilder(
                          builder: (context, box) {
                            final count =
                                box.maxWidth >= MediaQuery.textScalerOf(context).scale(300) ? 2 : 1;
                            return Wrap(
                              children: [
                                for (final (i, tag) in tags.indexed)
                                  SizedBox(
                                    width: box.maxWidth / count,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: () => _search(tag, Feed.imagesFound),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 14,
                                          horizontal: 4,
                                        ),
                                        child: Row(
                                          children: [
                                            SizedBox(
                                              width: 30,
                                              child: Text(
                                                '${i + 1}',
                                                style: theme.textTheme.titleSmall?.copyWith(
                                                  color: i < 3 ? c.primary : c.onSurfaceVariant,
                                                  fontWeight: i < 3
                                                      ? FontWeight.bold
                                                      : FontWeight.normal,
                                                ),
                                              ),
                                            ),
                                            Expanded(
                                              child: Text(
                                                tag,
                                                overflow: TextOverflow.ellipsis,
                                                maxLines: 1,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    );
                  },
                ),
            ],
          ],
        ),
      ),
    );
  }
}
