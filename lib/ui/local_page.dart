import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/library.dart';
import '../data/offline.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'cards.dart';
import 'core.dart';
import 'downloads.dart';
import 'feed_model.dart';
import 'filters.dart';

enum LocalList {
  history(Icons.history_rounded),
  saved(Icons.watch_later_outlined),
  offline(Icons.download_outlined);

  const LocalList(this.icon);
  final IconData icon;

  String title(BuildContext context) => switch (this) {
    LocalList.history => context.l10n.history,
    LocalList.saved => context.l10n.watchLater,
    LocalList.offline => context.l10n.downloads,
  };

  String hint(BuildContext context) => switch (this) {
    LocalList.history => context.l10n.historyHelp,
    LocalList.saved => context.l10n.watchLaterHelp,
    LocalList.offline => context.l10n.downloadHelp,
  };
}

class HistorySource extends StatelessWidget {
  const HistorySource({required this.builder, this.revision = 0, super.key});
  final int revision;
  final Widget Function(List<Entry>, FeedModel?) builder;
  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<Shelf>();
    if (shelf.owner == 'guest') return builder(shelf.history, null);
    return ChangeNotifierProvider(
      key: ValueKey((shelf.owner, revision)),
      create: (ctx) =>
          FeedModel(ctx.read<Library>(), (feed: Feed.cloudHistory, argument: ''))..refresh(),
      builder: (ctx, _) {
        final model = ctx.watch<FeedModel>();
        return builder(shelf.mergedHistory(model.items), model);
      },
    );
  }
}

class LocalPage extends StatelessWidget {
  const LocalPage(this.type, {super.key});
  final LocalList type;
  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<Shelf>();
    final key = ValueKey((shelf.owner, type));
    return switch (type) {
      LocalList.history => HistorySource(
        builder: (items, model) => _Collection(type, items, cloud: model, key: key),
      ),
      LocalList.saved => _Collection(type, shelf.saved, key: key),
      LocalList.offline => _Collection(type, context.watch<Downloads>().items, key: key),
    };
  }
}

enum _Filter { all, unfinished, finished, tasks, downloaded }

enum _Order { recent, duration, size }

class _Collection extends StatefulWidget {
  const _Collection(this.type, this.items, {this.cloud, super.key});
  final LocalList type;
  final List<Entry> items;
  final FeedModel? cloud;
  @override
  State<_Collection> createState() => _CollectionState();
}

class _CollectionState extends State<_Collection> {
  final _text = TextEditingController();
  _Filter _filter = _Filter.all;
  _Order _order = _Order.recent;
  bool _searching = false;
  String? _exporting;
  Future<void> _export(Entry item) async {
    if (_exporting != null) return;
    final files = context.read<Downloads>();
    setState(() => _exporting = item.id);
    try {
      if (await files.exportVideo(item) && mounted && files == context.read<Downloads>()) {
        toast(context, context.l10n.exportComplete);
      }
    } catch (_) {
      if (mounted && files == context.read<Downloads>()) toast(context, context.l10n.exportFailed);
    } finally {
      if (mounted) setState(() => _exporting = null);
    }
  }

  bool get _offline => widget.type == LocalList.offline;
  bool get _history => widget.type == LocalList.history;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _closeSearch() => setState(() {
    _searching = false;
    _text.clear();
  });

  Future<void> _clear(Shelf shelf) async {
    if (await confirm(
          context,
          context.l10n.clearHistoryQuestion,
          context.l10n.clear,
          body: shelf.owner == 'guest' ? null : context.l10n.keepCloud,
        ) &&
        mounted &&
        context.read<Shelf>() == shelf) {
      shelf.clearHistory();
    }
  }

  Future<void> _remove(Entry item) async {
    if (!_offline) {
      final shelf = context.read<Shelf>();
      final index = shelf.saved.indexWhere((entry) => entry.key == item.key);
      if (index < 0) return;
      shelf.toggle(item);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            persist: false,
            content: Text(context.l10n.removedFromSaved),
            action: SnackBarAction(
              label: context.l10n.undo,
              onPressed: () => shelf.restoreSaved(item, index),
            ),
          ),
        );
      return;
    }
    final files = context.read<Downloads>();
    if (!await confirm(
          context,
          context.l10n.deleteDownloadQuestion,
          context.l10n.delete,
          body: '${item.title}\n${fileSize(files.transferred(item))}',
        ) ||
        !mounted ||
        files != context.read<Downloads>()) {
      return;
    }
    try {
      await files.remove(item);
    } catch (_) {
      if (mounted) toast(context, context.l10n.deleteDownloadFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.cloud;
    final shelf = context.watch<Shelf>();
    final files = context.read<Downloads>();
    final items = widget.items;
    final type = widget.type;
    final failed = model?.error != null;
    final query = _text.text.trim();
    final filtering = query.isNotEmpty || _filter != _Filter.all;
    bool finished(Entry entry) => entry.duration > 0 && shelf.position(entry) >= entry.duration;
    final rows = items.where((item) {
      if (!matchesEntry(
        query,
        title: item.title,
        author: item.author,
        id: item.id,
        uid: item.uid,
      )) {
        return false;
      }
      return switch (_filter) {
        _Filter.all => true,
        _Filter.finished => finished(item),
        _Filter.unfinished => !finished(item),
        _Filter.tasks => !files.has(item),
        _Filter.downloaded => files.has(item),
      };
    }).toList();
    if (_order != _Order.recent) {
      int rank(Entry e) => _order == _Order.duration ? e.duration : files.transferred(e);
      rows.sort((a, b) {
        final result = rank(b).compareTo(rank(a));
        return result == 0 ? a.key.compareTo(b.key) : result;
      });
    }
    final theme = Theme.of(context);
    final options = {
      _Order.recent: _offline
          ? context.l10n.tasksFirst
          : _history
          ? context.l10n.recentlyWatched
          : context.l10n.recentlyAdded,
      _Order.duration: context.l10n.longestFirst,
      if (_offline) _Order.size: context.l10n.largestFirst,
    };
    Widget row(Entry item, int i) {
      if (_offline && !files.has(item)) return DownloadTaskRow(item, key: ValueKey(item.key));
      final seconds = shelf.position(item);
      final stamp = shelf.watchedAt(item);
      final metadata = [
        if (_offline) fileSize(files.transferred(item)),
        if (seconds > 0)
          finished(item) ? context.l10n.finished : context.l10n.viewedAt(durationLabel(seconds)),
        if (_history && stamp > 0)
          context.l10n.dateText(DateTime.fromMillisecondsSinceEpoch(stamp).toIso8601String()),
      ];
      return EntryRow(
        item,
        key: ValueKey(item.key),
        autofocus: i == 0 && !_searching && context.read<Preferences>().tv,
        caption: item.author,
        detail: metadata.join(' · '),
        progress: item.duration > 0 && seconds > 0 ? (seconds / item.duration).clamp(0, 1) : null,
        showDuration: true,
        open: (tag) => openEntry(context, item, tag: tag),
        trailing: _history
            ? null
            : !_offline
            ? IconButton(
                tooltip: context.l10n.remove,
                icon: const Icon(Icons.remove_circle_outline_rounded),
                onPressed: () => _remove(item),
              )
            : _exporting == item.id
            ? Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 3,
                    semanticsLabel: context.l10n.exportBusy,
                  ),
                ),
              )
            : PopupMenuButton<bool>(
                onSelected: (export) => export ? _export(item) : _remove(item),
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: true,
                    enabled: _exporting == null,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.ios_share_rounded),
                      title: Text(ctx.l10n.exportVideo),
                    ),
                  ),
                  PopupMenuItem(
                    value: false,
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.delete_outline_rounded),
                      title: Text(ctx.l10n.deleteDownload),
                    ),
                  ),
                ],
              ),
      );
    }

    Widget list() {
      if (items.isEmpty && model?.busy == true) {
        return const Center(child: CircularProgressIndicator());
      }
      if (items.isEmpty && failed) {
        return StatusPanel(
          context.l10n.cloudFailed,
          icon: Icons.cloud_off_outlined,
          onTap: model!.refresh,
        );
      }
      if (items.isEmpty && !filtering) {
        return StatusPanel(
          context.l10n.noLocal(type.title(context)),
          icon: type.icon,
          detail: _history && context.watch<Preferences>().on(Option.privateMode)
              ? context.l10n.privateHistory
              : type.hint(context),
        );
      }
      final scroll = CustomScrollView(
        key: ValueKey((query, _filter, _order)),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: FilterBar<_Filter>(
              options: {
                _Filter.all: context.l10n.all,
                if (_offline) ...{
                  _Filter.tasks: context.l10n.unfinished,
                  _Filter.downloaded: context.l10n.downloaded,
                } else ...{
                  _Filter.unfinished: context.l10n.inProgress,
                  _Filter.finished: context.l10n.finished,
                },
              },
              value: _filter,
              onChanged: (v) => setState(() => _filter = v),
              trailing: PopupMenuButton<_Order>(
                tooltip: context.l10n.sort,
                initialValue: _order,
                icon: Icon(
                  Icons.sort_rounded,
                  color: _order == _Order.recent ? null : theme.colorScheme.primary,
                ),
                itemBuilder: (_) => [
                  for (final option in options.entries)
                    CheckedPopupMenuItem(
                      value: option.key,
                      checked: _order == option.key,
                      child: Text(option.value),
                    ),
                ],
                onSelected: (v) => setState(() => _order = v),
              ),
            ),
          ),
          if (failed)
            SliverToBoxAdapter(
              child: Center(
                child: TextButton.icon(
                  onPressed: model!.retry,
                  icon: const Icon(Icons.cloud_off_outlined),
                  label: Text(context.l10n.cloudRetry),
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 4, 14, 6),
              child: Text(
                [
                  if (_history && model?.more == true) context.l10n.historyLoaded(items.length),
                  if (!_history || model?.more != true || filtering)
                    _history
                        ? (filtering
                              ? context.l10n.matchingRows(rows.length)
                              : context.l10n.historyRows(rows.length))
                        : (filtering
                              ? context.l10n.matchingItems(rows.length)
                              : context.l10n.itemsTotal(rows.length)),
                  if (_offline)
                    context.l10n.usedSpace(
                      fileSize(rows.fold<int>(0, (n, item) => n + files.transferred(item))),
                    ),
                  if (_order != _Order.recent) options[_order]!,
                ].join('  ·  '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          if (rows.isEmpty && model?.busy != true)
            SliverToBoxAdapter(
              child: StatusPanel(
                context.l10n.noMatches,
                icon: Icons.search_off_rounded,
                detail: model?.more == true ? context.l10n.olderHelp : null,
                action: context.l10n.clearFilters,
                onTap: () {
                  _filter = _Filter.all;
                  _closeSearch();
                },
              ),
            ),
          SliverList.builder(itemCount: rows.length, itemBuilder: (context, i) => row(rows[i], i)),
          if (model != null && !failed && (model.more || model.busy))
            SliverToBoxAdapter(
              child: Center(
                child: model.busy
                    ? const LinearProgressIndicator()
                    : TextButton(onPressed: model.next, child: Text(context.l10n.loadEarlier)),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      );
      if (model == null) return scroll;
      return RefreshIndicator(
        onRefresh: model.refresh,
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (event) {
            if (event.depth == 0 && event.metrics.extentAfter < 360 && !failed) model.next();
            return false;
          },
          child: scroll,
        ),
      );
    }

    return PopScope(
      canPop: !_searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _searching) _closeSearch();
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: _searching ? 0 : null,
          leading: _searching ? BackButton(onPressed: _closeSearch) : null,
          title: _searching
              ? TextField(
                  controller: _text,
                  autofocus: true,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: context.l10n.filterHint,
                  ),
                  onChanged: (_) => setState(() {}),
                )
              : Text(type.title(context), maxLines: 1, overflow: TextOverflow.ellipsis),
          actions: [
            if (_searching)
              IconButton(
                tooltip: context.l10n.clearInput,
                icon: const Icon(Icons.close_rounded),
                onPressed: () => setState(_text.clear),
              )
            else ...[
              if (items.isNotEmpty)
                IconButton(
                  tooltip: context.l10n.searchIn(type.title(context)),
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => setState(() => _searching = true),
                ),
              if (_history && shelf.history.isNotEmpty)
                IconButton(
                  tooltip: context.l10n.clearLocalHistory,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _clear(shelf),
                ),
            ],
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 840), child: list()),
          ),
        ),
      ),
    );
  }
}
