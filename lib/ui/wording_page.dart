import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../l10n/app_language.dart';
import '../l10n/meme_chinese.dart';
import '../l10n/strings.dart';

enum _Filter { all, official, local, disabled }

class WordingPage extends StatefulWidget {
  const WordingPage({this.query = '', super.key});
  final String query;

  @override
  State<WordingPage> createState() => _WordingPageState();
}

class _WordingPageState extends State<WordingPage> {
  late final _search = TextEditingController(text: widget.query);
  _Filter _filter = _Filter.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String _category(WordingGroup group) {
    final l = context.l10n;
    return switch (group) {
      WordingGroup.account => l.memeSectionAccount,
      WordingGroup.favorites => l.memeSectionFavorites,
      WordingGroup.discovery => l.memeSectionDiscovery,
      WordingGroup.player => l.memeSectionPlayer,
      WordingGroup.bullets => l.memeSectionBullets,
      WordingGroup.conversation => l.memeSectionConversation,
      WordingGroup.creator => l.memeSectionCreator,
      WordingGroup.appearance => l.memeSectionAppearance,
    };
  }

  String _source(WordingSource source) => switch (source) {
    WordingSource.android => context.l10n.memeAndroid,
    WordingSource.web => context.l10n.memeWeb,
    WordingSource.sekiya => context.l10n.memeSekiya,
  };

  void _bulk(bool onlyOfficial) {
    final prefs = context.read<Preferences>();
    final previous = prefs.standardWords;
    prefs.setStandardWords({
      if (onlyOfficial)
        for (final entry in glossary)
          if (entry.source == WordingSource.sekiya) entry.key,
    });
    final l = context.l10n;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: false,
          content: Text(onlyOfficial ? l.memeFiltered : l.memeRestore),
          action: SnackBarAction(label: l.undo, onPressed: () => prefs.setStandardWords(previous)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final disabled = prefs.standardWords;
    final active = prefs.value(Choice.language) == AppLanguage.meme.index;
    final l = context.l10n;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final query = _search.text.trim().toLowerCase();
    final exact = <Wording>[], prefixes = <Wording>[], matches = <Wording>[];
    for (final item in glossary) {
      final include = switch (_filter) {
        _Filter.all => true,
        _Filter.official => item.source != WordingSource.sekiya,
        _Filter.local => item.source == WordingSource.sekiya,
        _Filter.disabled => disabled.contains(item.key),
      };
      if (!include) continue;
      if (query.isEmpty) {
        matches.add(item);
        continue;
      }
      final labels = [item.standard.toLowerCase(), item.meme.toLowerCase()];
      if (labels.contains(query)) {
        exact.add(item);
      } else if (labels.any((label) => label.startsWith(query))) {
        prefixes.add(item);
      } else if (labels.any((label) => label.contains(query)) ||
          _category(item.group).toLowerCase().contains(query) ||
          _source(item.source).toLowerCase().contains(query)) {
        matches.add(item);
      }
    }
    final visible = [...exact, ...prefixes, ...matches];
    return Scaffold(
      appBar: AppBar(
        title: Text(l.memeGlossary),
        actions: [
          PopupMenuButton<bool>(
            tooltip: l.moreActions,
            onSelected: _bulk,
            itemBuilder: (_) => [
              PopupMenuItem(value: true, child: Text(l.memeOnlyOfficial)),
              PopupMenuItem(value: false, child: Text(l.memeEnableAll)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: TextField(
                    key: const ValueKey('wording-search'),
                    controller: _search,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _search.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: l.clearSearch,
                              onPressed: () => setState(_search.clear),
                              icon: const Icon(Icons.close_rounded),
                            ),
                      filled: true,
                      fillColor: colors.surfaceContainerHigh,
                      hintText: l.memeGlossaryHint,
                      border: const OutlineInputBorder(
                        borderSide: BorderSide.none,
                        borderRadius: BorderRadius.all(Radius.circular(26)),
                      ),
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      for (final (id, title) in [
                        (_Filter.all, l.all),
                        (_Filter.official, l.memeOriginal),
                        (_Filter.local, l.memeSekiya),
                        (_Filter.disabled, l.memeDisabled),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            autofocus: prefs.tv && id == _Filter.all,
                            label: Text(title),
                            selected: _filter == id,
                            onSelected: (_) => setState(() => _filter = id),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    key: ValueKey((query, _filter)),
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 36),
                    itemCount: visible.length + 1,
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(8, 6, 8, 14),
                          child: Text(
                            visible.isEmpty
                                ? l.memeEmpty
                                : active
                                ? l.memeGuide
                                : l.memeInactive,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        );
                      }
                      final item = visible[index - 1];
                      final enabled = !disabled.contains(item.key);
                      return Padding(
                        key: ValueKey(item.key),
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: colors.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(18),
                          clipBehavior: Clip.antiAlias,
                          child: SwitchListTile(
                            value: enabled,
                            onChanged: (value) {
                              final next = prefs.standardWords.toSet();
                              if (value) {
                                next.remove(item.key);
                              } else {
                                next.add(item.key);
                              }
                              prefs.setStandardWords(next);
                            },
                            title: Text(
                              item.meme,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: enabled ? colors.primary : colors.onSurfaceVariant,
                                fontWeight: enabled ? FontWeight.w600 : FontWeight.normal,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.standard, style: theme.textTheme.bodyMedium),
                                const SizedBox(height: 5),
                                Text(
                                  [_category(item.group), _source(item.source)].join(' · '),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
