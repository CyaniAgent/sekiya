import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart' show OttohubCancellationToken;
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'feed_model.dart';
import 'feeds.dart';

part 'creator_picker.dart';

class FollowingPage extends StatefulWidget {
  const FollowingPage(this.owner, this.revision, {super.key});
  final String owner;
  final int revision;

  @override
  State<FollowingPage> createState() => _FollowingPageState();
}

class _FollowingPageState extends State<FollowingPage> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final _authors = <String, Entry>{};
  String _selected = '';
  int _offset = 0;
  bool _more = true, _failed = false;
  OttohubCancellationToken? _request;
  final _scroll = ScrollController();
  double _itemWidth = 76;

  @override
  void initState() {
    super.initState();
    _fetch(reset: true);
  }

  @override
  void didUpdateWidget(FollowingPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.revision != oldWidget.revision) _fetch(reset: true);
  }

  Future<void> _fetch({bool reset = false}) async {
    if (!reset && (_request != null || !_more)) return;
    _request?.cancel();
    final token = _request = OttohubCancellationToken();
    final offset = reset ? 0 : _offset;
    setState(() => _failed = false);
    try {
      final page = await context.read<Library>().creators(widget.owner, offset, token);
      if (!mounted || _request != token) return;
      final previous = _authors[_selected];
      if (reset) _authors.clear();
      final oldCount = _authors.length;
      for (final e in page.entries) {
        _authors[e.id] = e;
      }
      _more = page.more && _authors.length > oldCount && page.next > offset;
      _offset = page.next;
      if (previous != null && !_authors.containsKey(_selected)) {
        if (_more) {
          _authors[_selected] = previous;
        } else {
          _selected = '';
        }
      }
    } on Exception {
      if (mounted && _request == token) _failed = true;
    } finally {
      if (mounted && _request == token) setState(() => _request = null);
    }
  }

  @override
  void dispose() {
    _request?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _chooseCreator() async {
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (_) => _CreatorPicker(
        owner: widget.owner,
        selected: _selected,
        authors: _authors.values.toList(),
        offset: _offset,
        more: _more,
        onPage: (entries, next, more) {
          if (!mounted || _request != null || next < _offset) return;
          setState(() {
            _authors.addEntries(entries.map((e) => MapEntry(e.id, e)));
            _offset = next;
            _more = more;
          });
        },
      ),
    );
    if (!mounted || id == null || (id.isNotEmpty && !_authors.containsKey(id))) return;
    setState(() => _selected = id);
    if (_scroll.hasClients) {
      final index = _authors.keys.toList().indexOf(id);
      final width = _itemWidth;
      _scroll.jumpTo((index * width).toDouble().clamp(0.0, _scroll.position.maxScrollExtent));
    }
  }

  Widget _choice(Entry? author, bool tv) {
    final id = author?.id ?? '';
    final selected = id == _selected;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final name = author == null
        ? context.l10n.all
        : author.title.isEmpty
        ? context.l10n.accountNumber(id)
        : author.title;
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: ValueKey('creator-$id'),
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _selected = selected ? '' : id),
        child: SizedBox(
          width: author == null ? (tv ? 96 : 68) : _itemWidth,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: selected ? c.primary : Colors.transparent, width: 2),
                ),
                child: author == null
                    ? CircleAvatar(
                        radius: tv ? 23 : 19,
                        backgroundColor: c.secondaryContainer,
                        child: const Icon(Icons.dynamic_feed_rounded, size: 21),
                      )
                    : Avatar(author.avatar, size: tv ? 46 : 38),
              ),
              const SizedBox(height: 3),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: selected ? c.primary : c.onSurfaceVariant,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tv = context.watch<Preferences>().tv;
    final query = (feed: Feed.following, argument: _selected);
    final entries = _authors.values.toList(growable: false);
    return Column(
      children: [
        if (entries.isNotEmpty || _failed || _request != null)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SizedBox(
              height: (tv ? 75 : 61) + MediaQuery.textScalerOf(context).scale(18),
              child: Row(
                children: [
                  _choice(null, tv),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, bounds) {
                        final ideal = tv ? 100.0 : 76.0;
                        final count = (bounds.maxWidth / ideal).round().clamp(1, 16);
                        _itemWidth = (bounds.maxWidth / count).clamp(58.0, ideal * 1.2);
                        return ListView.builder(
                          controller: _scroll,
                          scrollDirection: Axis.horizontal,
                          itemCount:
                              entries.length + (_more || _failed || _request != null ? 1 : 0),
                          itemBuilder: (_, index) {
                            if (index < entries.length) return _choice(entries[index], tv);
                            if (_request != null) {
                              return const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox.square(
                                    dimension: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                ),
                              );
                            }
                            return Center(
                              child: TextButton.icon(
                                icon: Icon(_failed ? Icons.refresh_rounded : Icons.add_rounded),
                                label: Text(
                                  _failed ? context.l10n.creatorRetry : context.l10n.moreCreators,
                                ),
                                onPressed: () => _fetch(reset: entries.isEmpty),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                  if (entries.length > 2 || _more && entries.isNotEmpty)
                    IconButton(
                      tooltip: context.l10n.creatorFilter,
                      onPressed: _request == null ? _chooseCreator : null,
                      icon: const Icon(Icons.expand_more_rounded),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: ChangeNotifierProvider(
            key: ValueKey((query, widget.revision)),
            create: (context) => FeedModel(context.read<Library>(), query)..refresh(),
            builder: (context, _) => FeedList(
              onRefresh: () async {
                await Future.wait([_fetch(reset: true), context.read<FeedModel>().refresh()]);
              },
            ),
          ),
        ),
      ],
    );
  }
}
