import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'cards.dart';
import 'core.dart';
import 'creator_editor.dart';
import 'feed_model.dart';
import 'filters.dart';
import 'login.dart';
import 'skeleton.dart';
import 'split.dart';
import 'shortcut_editor.dart';

class StudioPage extends StatelessWidget {
  const StudioPage({super.key});

  @override
  Widget build(BuildContext context) {
    final account = context.watch<Accounts>().profile(Site.main);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.studio)),
      body: SafeArea(
        child: account == null
            ? StatusPanel(
                context.l10n.studioLogin,
                icon: Icons.draw_outlined,
                action: context.l10n.signIn,
                onTap: () => signIn(context),
              )
            : _Studio(account, key: ValueKey(account.uid)),
      ),
    );
  }
}

class _Studio extends StatefulWidget {
  const _Studio(this.account, {super.key});
  final Identity account;
  @override
  State<_Studio> createState() => _StudioState();
}

class _StudioState extends State<_Studio> {
  late final _feeds = context.read<Preferences>().tabs(TabArea.studio);
  late final sections = [for (final feed in _feeds) (feed, tabIcon(feed))];
  late Feed _feed = _feeds.first;
  int _revision = 0;
  Future<void> _edit({bool video = false, bool cloud = false}) async {
    final changed = await openPage<bool>(
      context,
      CreatorEditor(owner: widget.account.uid, video: video, cloud: cloud),
    );
    if (!mounted) return;
    setState(() {
      if (changed == true) {
        final target = video ? Feed.myVideos : Feed.myPosts;
        if (_feeds.contains(target)) _feed = target;
        _revision++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shelf = context.watch<Shelf>();
    final pending = shelf.creatorDrafts.containsKey('studio:post');
    final tv = context.read<Preferences>().tv;
    final actions = Material(
      color: scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: LayoutBuilder(
          builder: (context, box) {
            final compact = box.maxWidth < MediaQuery.textScalerOf(context).scale(255);
            final upload = Tooltip(
              message: context.l10n.submitVideoHint,
              child: FilledButton.icon(
                autofocus: tv,
                onPressed: () => _edit(video: true),
                icon: const Icon(Icons.video_call_outlined),
                label: Text(
                  shelf.creatorDrafts.containsKey('studio:video')
                      ? context.l10n.resumeUpload
                      : context.l10n.submitVideo,
                ),
              ),
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Avatar(widget.account.avatar, size: 40),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.account.name.isEmpty
                            ? context.l10n.accountNumber(widget.account.uid)
                            : widget.account.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    if (!compact) upload,
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.spaceEvenly,
                  spacing: 4,
                  runSpacing: 4,
                  children: [
                    if (compact) upload,
                    TextButton.icon(
                      onPressed: _edit,
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(pending ? context.l10n.resumeWriting : context.l10n.writePost),
                    ),
                    TextButton.icon(
                      onPressed: () => _edit(cloud: true),
                      icon: const Icon(Icons.cloud_outlined),
                      label: Text(context.l10n.postDraft),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    final controls = SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        spacing: 8,
        children: [
          for (final (feed, icon) in sections)
            ChoiceChip(
              label: Text(context.l10n.feed(feed)),
              avatar: Icon(icon, size: 18),
              showCheckmark: false,
              selected: _feed == feed,
              onSelected: (_) => setState(() => _feed = feed),
            ),
        ],
      ),
    );

    final works = ChangeNotifierProvider(
      key: ValueKey((_feed, _revision)),
      create: (ctx) => FeedModel(ctx.read<Library>(), (feed: _feed, argument: ''))..refresh(),
      child: const _Works(),
    );
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1140),
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth >= 840;
            final compact =
                box.maxHeight <= 420 ||
                MediaQuery.textScalerOf(context).scale(240) >= box.maxHeight - 120;
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: tv ? 24 : 14),
              child: wide
                  ? SplitView(
                      ratio: Choice.studioSplit,
                      minLeft: 288,
                      minRight: 390,
                      left: ListView(
                        children: [
                          actions,
                          const SizedBox(height: 16),
                          for (final (feed, icon) in sections)
                            ListTile(
                              selected: _feed == feed,
                              selectedTileColor: scheme.secondaryContainer,
                              shape: const StadiumBorder(),
                              leading: Icon(icon),
                              title: Text(context.l10n.feed(feed)),
                              onTap: () => setState(() => _feed = feed),
                            ),
                        ],
                      ),
                      right: works,
                    )
                  : Column(
                      children: [
                        if (!compact) actions,
                        Row(
                          children: [
                            Expanded(child: controls),
                            if (compact)
                              IconButton.filledTonal(
                                tooltip: context.l10n.workAndDrafts,
                                icon: const Icon(Icons.edit_rounded),
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  showDragHandle: true,
                                  builder: (_) => SafeArea(
                                    child: SingleChildScrollView(
                                      padding: const EdgeInsets.all(12),
                                      child: actions,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Expanded(child: works),
                      ],
                    ),
            );
          },
        ),
      ),
    );
  }
}

class _Works extends StatefulWidget {
  const _Works();
  @override
  State<_Works> createState() => _WorksState();
}

class _WorksState extends State<_Works> {
  Map<int, String> get _states => {
    0: context.l10n.pending,
    1: context.l10n.approved,
    2: context.l10n.rejected,
  };
  int _filter = -1;
  @override
  Widget build(BuildContext context) {
    final model = context.watch<FeedModel>();
    if (model.items.isEmpty) {
      if (model.busy) return FeedSkeleton.works(model.query.feed);
      return StatusPanel(
        context.l10n.optionalIssue(model.error) ?? context.l10n.noWorks,
        icon: Icons.inventory_2_outlined,
        onTap: model.error == null ? null : model.refresh,
      );
    }
    final theme = Theme.of(context);
    final statuses = model.items.map((item) => item.audit).where(_states.containsKey).toSet();
    final works = _filter < 0 ? model.items : model.items.where((e) => e.audit == _filter).toList();
    final summary = [
      if (_filter >= 0)
        context.l10n.matchingItems(works.length)
      else
        context.l10n.itemsLoaded(works.length),
      if (works.any((item) => item.views > 0))
        '${context.l10n.countText(works.fold<int>(0, (n, item) => n + item.views))} ${model.query.feed == Feed.myChannels ? context.l10n.members : context.l10n.views}',
      if (works.any((item) => item.likes > 0))
        context.l10n.totalLikes(
          context.l10n.countText(works.fold<int>(0, (n, item) => n + item.likes)),
        ),
    ];
    return RefreshIndicator(
      onRefresh: model.refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        key: PageStorageKey((model.query.feed, _filter)),
        itemCount: works.length + 2,
        itemBuilder: (context, i) {
          if (i == 0) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (statuses.length > 1 || _filter >= 0)
                  FilterBar<int>(
                    inset: 4,
                    options: {-1: context.l10n.all, ..._states},
                    value: _filter,
                    onChanged: (value) => setState(() => _filter = value),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 8, 8),
                  child: SelectionArea(
                    child: Text(
                      summary.join('   ·   '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
                if (works.isEmpty)
                  StatusPanel(
                    context.l10n.noMatchingWorks,
                    detail: model.more ? context.l10n.moreWorks : null,
                    icon: Icons.filter_alt_off_outlined,
                    action: context.l10n.showAll,
                    onTap: () => setState(() => _filter = -1),
                  ),
              ],
            );
          }
          if (i > works.length) {
            if (model.busy) return const LinearProgressIndicator();
            if (!model.more && model.error == null) return const SizedBox(height: 16);
            return Center(
              child: TextButton(
                onPressed: model.error == null ? model.next : model.retry,
                child: Text(model.error == null ? context.l10n.loadMore : context.l10n.loadRetry),
              ),
            );
          }
          final item = works[i - 1];
          final state = _states[item.audit];
          final c = theme.colorScheme;
          final (background, foreground) = switch (item.audit) {
            0 => (c.tertiaryContainer, c.onTertiaryContainer),
            2 => (c.errorContainer, c.onErrorContainer),
            _ => (c.surfaceContainerHigh, c.onSurfaceVariant),
          };
          final info = [
            if (item.views > 0)
              '${context.l10n.countText(item.views)} ${item.kind == Kind.channel ? context.l10n.members : context.l10n.views}',
            if (item.likes > 0) context.l10n.likesCount(context.l10n.countText(item.likes)),
            if (item.comments > 0)
              context.l10n.commentsCount(context.l10n.countText(item.comments)),
          ];
          return EntryRow(
            item,
            caption: item.when.isEmpty ? '' : context.l10n.dateText(item.when),
            detail: info.join(' · '),
            badge: state == null
                ? null
                : DecoratedBox(
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      child: Text(
                        state,
                        style: theme.textTheme.labelSmall?.copyWith(color: foreground),
                      ),
                    ),
                  ),
            open: (tag) => openEntry(context, item, tag: tag),
            trailing: PopupMenuButton<String>(
              tooltip: context.l10n.workActions,
              icon: const Icon(Icons.more_vert_rounded, size: 20),
              onSelected: (action) async {
                final text = switch (action) {
                  'title' => item.title,
                  'body' => item.description,
                  _ => item.id,
                };
                await Clipboard.setData(ClipboardData(text: text));
                if (context.mounted) toast(context, context.l10n.copied);
              },
              itemBuilder: (_) => [
                if (item.title.isNotEmpty)
                  PopupMenuItem(value: 'title', child: Text(context.l10n.copyWorkTitle)),
                if (item.description.isNotEmpty)
                  PopupMenuItem(value: 'body', child: Text(context.l10n.copyDescription)),
                PopupMenuItem(value: 'id', child: Text(context.l10n.copyId(item.id))),
              ],
            ),
          );
        },
      ),
    );
  }
}
