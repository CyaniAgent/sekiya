import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../ui/composer.dart';
import '../data/offline.dart';
import '../data/preferences.dart';
import '../data/accounts.dart';
import '../domain/content.dart';
import '../domain/content_link.dart';
import '../ui/browse.dart';
import '../ui/core.dart';
import '../ui/community.dart';
import '../ui/split.dart';
import '../ui/comments.dart';
import '../ui/downloads.dart';
import '../ui/member.dart';
import '../ui/member_actions.dart';
import '../ui/motion.dart';
import '../ui/feeds.dart';
import '../ui/search.dart';
import '../ui/share.dart';
import '../ui/reading_selection.dart';
import '../ui/level_badge.dart';
import 'actions.dart';
import 'fullscreen.dart';
import 'playback.dart';
import 'live_panel.dart';
import 'surface.dart';
import 'watch_column.dart';

Future<void> watch(
  BuildContext context,
  Entry item, {
  Object? tag,
  bool showComments = false,
}) async {
  final stack = context.read<WatchStack>();
  final player = stack.enter(context.read<Playback>());
  final routeId = identityHashCode(ModalRoute.of(context));
  final restoring = player.mini && player.item?.key == item.key && player.ready;
  final page = WatchPage(
    source: item,
    tag: tag,
    routeId: routeId,
    restoring: restoring,
    showComments: showComments,
  );
  final route = ContentRoute<void>(
    context,
    media: true,
    settings: const RouteSettings(name: 'watch'),
    builder: (_) => !player.nested
        ? page
        : ChangeNotifierProxyProvider2<Shelf, Downloads, Playback>(
            create: (_) => player,
            update: (_, shelf, files, current) => current!..bindAccount(shelf, files),
            child: page,
          ),
  );
  unawaited(player.start(item));
  try {
    await Navigator.of(context).push<void>(route);
  } finally {
    stack.exit(player);
  }
}

class WatchPage extends StatefulWidget {
  const WatchPage({
    this.source,
    this.routeId,
    this.tag,
    this.restoring = false,
    this.showComments = false,
    super.key,
  });
  final Object? tag;
  final Entry? source;
  final bool restoring, showComments;
  final int? routeId;
  @override
  State<WatchPage> createState() => _WatchPageState();
}

class _WatchPageState extends State<WatchPage> {
  late final _player = context.read<Playback>();
  late final _tv = context.read<Preferences>().tv;
  late bool _full =
      !widget.showComments && _tv && context.read<Preferences>().on(Option.tvFullscreen);
  late final _fullscreen = PlayerFullscreen(_player);
  final _surfaceKey = GlobalKey();
  final _detailsKey = GlobalKey();
  late bool _detailsBuilt = !_full;
  bool _leaving = false;
  Entry? _outgoing;
  bool _arrived = false;
  Animation<double>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (_route == animation) return;
    _route?.removeStatusListener(_status);
    _route = animation;
    _arrived = animation == null || animation.isCompleted;
    _route?.addStatusListener(_status);
  }

  void _status(AnimationStatus status) {
    if (!_arrived && status == AnimationStatus.completed && mounted) {
      setState(() => _arrived = true);
    }
  }

  @override
  void initState() {
    super.initState();
    _player.addListener(_syncFullscreen);
    _syncFullscreen();
  }

  void _syncFullscreen() => _fullscreen.setActive(_full && !_player.suspended && !_leaving);

  void _toggleFull() {
    setState(() {
      _full = !_full;
      if (!_full) _detailsBuilt = true;
    });
    _syncFullscreen();
  }

  void _back() {
    if (_full && !_tv) {
      _toggleFull();
    } else {
      Navigator.of(context).maybePop();
    }
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_status);
    _player.removeListener(_syncFullscreen);
    _fullscreen.setActive(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final item = _outgoing ?? context.select<Playback, Entry?>((p) => p.item);
    final prefs = context.watch<Preferences>();
    final miniTarget = context.select<Playback, Object?>(
      (p) => (_arrived ? p.willMinimize : widget.restoring) ? p.controller : null,
    );
    final intoMini = miniTarget != null && prefs.flies(context, Option.heroMini);
    final separate = _tv || context.select<Preferences, bool>((s) => s.on(Option.relatedTab));
    final local = context.select<Playback, bool>((p) => p.local);
    Widget player([VoidCallback? collapse]) => SharedVisual(
      key: _surfaceKey,
      tag: intoMini
          ? (widget.routeId, miniTarget)
          : (item?.key == widget.source?.key ? widget.tag : null),
      option: intoMini
          ? Option.heroMini
          : item?.kind == Kind.live
          ? Option.heroLive
          : Option.heroVideo,
      keep: !intoMini,
      shuttle: _player.nested
          ? ColoredBox(
              color: Colors.black,
              child: Photo(item?.cover ?? '', fit: BoxFit.contain),
            )
          : null,
      child: _leaving && !_player.mini
          ? ColoredBox(
              color: Colors.black,
              child: Photo(item?.cover ?? '', fit: BoxFit.contain),
            )
          : PlayerSurface(full: _full, onFull: _toggleFull, onBack: _back, onCollapse: collapse),
    );
    return PopScope(
      canPop: !_full || _tv,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _full && !_tv) {
          _toggleFull();
          return;
        }
        if (!didPop || _leaving) return;
        _outgoing = item;
        _leaving = true;
        _syncFullscreen();
        _player.leave();
      },
      child: Scaffold(
        backgroundColor: _full ? Colors.black : null,
        body: item == null
            ? SafeArea(
                child: Align(
                  alignment: AlignmentDirectional.topStart,
                  child: BackButton(color: _full ? Colors.white : null, onPressed: _back),
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  // Preserve the current tab, comments and scroll position without
                  // starting a hidden details request when TV opens in fullscreen.
                  if (_detailsBuilt)
                    Visibility(
                      visible: !_full,
                      maintainState: true,
                      child: SafeArea(
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final short = box.maxHeight < 430;
                            final wide = box.maxWidth >= 880 || short && box.maxWidth >= 590;
                            final details = KeyedSubtree(
                              key: _detailsKey,
                              child: _player.live
                                  ? LivePanel(item, key: ValueKey(item.key))
                                  : DefaultTabController(
                                      key: ValueKey(item.key),
                                      length: separate ? 3 : 2,
                                      initialIndex:
                                          widget.showComments && item.key == widget.source?.key
                                          ? 1
                                          : 0,
                                      child: Column(
                                        children: [
                                          _WatchTabs(item, separate: separate),
                                          Expanded(
                                            child: TabBarView(
                                              children: [
                                                if (local || separate)
                                                  SingleChildScrollView(child: _Info(item))
                                                else
                                                  FeedView(
                                                    Feed.related,
                                                    argument: item.id,
                                                    header: _Info(item),
                                                  ),
                                                CommentPanel(item),
                                                if (separate)
                                                  FeedView(Feed.related, argument: item.id),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                            );
                            if (wide) {
                              return SplitView(
                                ratio: _player.live ? Choice.liveSplit : Choice.watchSplit,
                                minLeft: short ? 280 : 390,
                                minRight: short ? 275 : 350,
                                left: _full ? const SizedBox.shrink() : player(),
                                right: details,
                              );
                            }
                            return WatchColumn(
                              key: ValueKey(item.key),
                              height: (box.maxWidth * 9 / 16).clamp(
                                0,
                                (box.maxHeight - 210).clamp(
                                  box.maxHeight * .32,
                                  box.maxHeight * .60,
                                ),
                              ),
                              player: (collapse) =>
                                  _full ? const SizedBox.shrink() : player(collapse),
                              details: details,
                              onBack: _back,
                            );
                          },
                        ),
                      ),
                    ),
                  if (_full) player(),
                ],
              ),
      ),
    );
  }
}

class _WatchTabs extends StatelessWidget {
  const _WatchTabs(this.item, {required this.separate});
  final bool separate;
  final Entry item;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final enabled = prefs.on(Option.danmaku);
    final online = context.select<Playback, bool>((p) => !p.live && !p.local && p.ready);
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.outlineVariant.withValues(alpha: .4))),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          // Keep the first two tabs readable when longer labels compete with
          // the send action. The third tab remains horizontally scrollable.
          final labels = context.l10n;
          final commentLabel = item.comments > 0
              ? labels.commentCount(labels.countText(item.comments))
              : labels.comments;
          final scale = MediaQuery.textScalerOf(context);
          final requiredWidth = TextPainter(
            text: TextSpan(
              children: [
                TextSpan(
                  text: labels.description + commentLabel,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontSize: 13),
                ),
                TextSpan(text: labels.bulletHint, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
            textDirection: Directionality.of(context),
            textScaler: scale,
            maxLines: 1,
          )..layout();
          final compact =
              box.maxWidth < scale.scale(345) ||
              box.maxWidth < requiredWidth.width + 64 + 28 + 48 + 12;
          requiredWidth.dispose();
          return Row(
            children: [
              Expanded(
                child: TabBar(
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  labelStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  labelPadding: EdgeInsets.symmetric(horizontal: compact ? 10 : 16),
                  tabs: [
                    Tab(text: context.l10n.description),
                    Tab(text: commentLabel),
                    if (separate) Tab(text: context.l10n.related),
                  ],
                ),
              ),
              if (online) ...[
                if (compact)
                  IconButton(
                    tooltip: context.l10n.sendBullet,
                    onPressed: () => writeBullet(context, item),
                    icon: const Icon(Icons.edit_note_rounded),
                  )
                else
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      backgroundColor: colors.surfaceContainerHigh,
                      foregroundColor: colors.onSurfaceVariant,
                      textStyle: Theme.of(context).textTheme.bodySmall,
                    ),
                    onPressed: () => writeBullet(context, item),
                    child: Text(context.l10n.bulletHint),
                  ),
                IconButton(
                  tooltip: enabled ? context.l10n.hideBullets : context.l10n.enableBullets,
                  isSelected: enabled,
                  onPressed: () => prefs.toggle(Option.danmaku, !enabled),
                  selectedIcon: Icon(Icons.subtitles_rounded, color: colors.primary),
                  icon: const Icon(Icons.subtitles_off_outlined),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info(this.item);
  final Entry item;
  @override
  Widget build(BuildContext context) {
    final p = context.read<Playback>();
    context.select<Playback, Record>(
      (p) => (p.liked, p.favorited, p.engaging, p.line, p.notice, p.details),
    );
    final shelf = context.watch<Shelf>();
    final saved = shelf.contains(item);
    final theme = Theme.of(context);

    final files = context.watch<Downloads>();
    final link = p.details?.downloadSource(p.line);
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.author.isNotEmpty || item.uid.isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              minVerticalPadding: 4,
              minTileHeight: 58,
              horizontalTitleGap: 10,
              leading: Avatar(item.avatar, size: 38, tag: origin(context, item.uid)),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      item.author.isEmpty ? context.l10n.accountNumber(item.uid) : item.author,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (item.experience case final points?)
                    Padding(padding: const EdgeInsets.only(left: 6), child: LevelBadge(points)),
                ],
              ),
              subtitle: item.when.isNotEmpty
                  ? Text(
                      context.l10n.dateText(item.when),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    )
                  : null,
              trailing: FollowButton(item.uid, item.author),
              onTap: item.uid.isEmpty
                  ? null
                  : () => openMember(
                      context,
                      item.uid,
                      item.author,
                      item.avatar,
                      tag: origin(context, item.uid),
                    ),
            ),

          const SizedBox(height: 4),
          ReadingSelection(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: theme.textTheme.titleMedium?.copyWith(height: 1.35),
                      ),
                    ),
                    if (!p.local && !p.live)
                      SelectionContainer.disabled(child: ReportButton(ReportKind.video, item.id)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${context.l10n.videoViews(context.l10n.countText(item.views))}  ·  OV${item.id}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                SelectionContainer.disabled(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: IconAction(
                              p.liked ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                              p.likeCount == 0
                                  ? (p.liked ? context.l10n.liked : context.l10n.like)
                                  : context.l10n.countText(p.likeCount),
                              p.engaging ? null : () => engageVideo(context, favorite: false),
                              hint: p.liked ? context.l10n.unlike : context.l10n.like,
                              active: p.liked,
                            ),
                          ),
                          Expanded(
                            child: IconAction(
                              p.favorited ? Icons.bookmark : Icons.bookmark_border,
                              p.favorited ? context.l10n.favorited : context.l10n.favorite,
                              p.engaging ? null : () => engageVideo(context, favorite: true),
                              active: p.favorited,
                            ),
                          ),
                          Expanded(
                            child: IconAction(
                              saved ? Icons.watch_later : Icons.watch_later_outlined,
                              saved ? context.l10n.added : context.l10n.watchLater,
                              () => shelf.toggle(item),
                              hint: saved ? context.l10n.removeSaved : context.l10n.saveForLater,
                              active: saved,
                            ),
                          ),
                          if (!kIsWeb) Expanded(child: DownloadButton(item, link)),
                          if (ContentLink.of(item.kind, item.id) case final page?)
                            Expanded(
                              child: IconAction(
                                Icons.share_outlined,
                                context.l10n.share,
                                () => shareContent(context, page, item.title),
                              ),
                            ),
                        ],
                      ),
                      if (files.progress(item) case final double progress)
                        LinearProgressIndicator(value: progress > 0 ? progress : null),
                      const Divider(height: 20),
                      if (p.notice != null) Text(context.l10n.issue(p.notice!)),
                      if (files.issue(item) != null)
                        Text(
                          context.l10n.issue(files.issue(item)!),
                          style: TextStyle(color: theme.colorScheme.error),
                        ),
                    ],
                  ),
                ),
                if (item.description.isNotEmpty) BodyText(item.description, selectable: false),
              ],
            ),
          ),
          if (p.details?.tags.isNotEmpty == true)
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final tag in p.details!.tags)
                    ActionChip(
                      visualDensity: VisualDensity.compact,
                      side: BorderSide.none,
                      backgroundColor: theme.colorScheme.surfaceContainer,
                      shape: const StadiumBorder(),
                      label: Text(tag, style: theme.textTheme.bodySmall),
                      onPressed: () => openPage<void>(context, SearchPage(initial: tag)),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
