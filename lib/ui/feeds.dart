import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'unread_badge.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'cards.dart';
import 'chat_room_page.dart';
import 'comments.dart';
import 'core.dart';
import 'creator_editor.dart';
import 'discovery.dart';
import 'feed_model.dart';
import 'following.dart';
import 'filters.dart';
import 'login.dart';
import 'message_row.dart';
import 'motion.dart';
import 'timeline.dart';
import 'video_rules.dart';
import 'skeleton.dart';
import 'tv_channels.dart';

// A repeated navigation tap applies only to the visible feed, including
// the selected subcategory inside Sections. Kept-alive siblings keep their offset.
class _FeedRetap extends InheritedWidget {
  const _FeedRetap(this.serial, this.active, {required super.child});
  final int serial;
  final bool active;

  static _FeedRetap? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FeedRetap>();

  static Widget tab(int index, Widget child, {int? serial, TabController? controller}) => Builder(
    key: child.key,
    builder: (context) {
      final parent = of(context);
      if (serial == null && parent == null) return child;
      final tabs = controller ?? DefaultTabController.maybeOf(context);
      return _FeedRetap(
        serial ?? parent!.serial,
        (parent?.active ?? true) && (index < 0 || tabs?.index == index),
        child: child,
      );
    },
  );

  @override
  bool updateShouldNotify(_FeedRetap oldWidget) => serial != oldWidget.serial;
}

class FeedTabs extends StatelessWidget {
  const FeedTabs(
    this.feeds, {
    this.argument = '',
    this.initial = 0,
    this.retap,
    this.controller,
    this.tv = false,
    this.onSearch,
    super.key,
  });
  final List<Feed> feeds;
  final int initial;
  final int? retap;
  final TabController? controller;
  final bool tv;
  final VoidCallback? onSearch;
  final String argument;
  @override
  Widget build(BuildContext context) {
    Widget page(int i) {
      final feed = feeds[i];
      final view = FeedView(feed, argument: argument, tab: i, key: ValueKey((feed, argument)));
      if (tv || retap == null) return view;
      return _FeedRetap.tab(
        feeds.length == 1 ? -1 : i,
        view,
        serial: retap,
        controller: controller,
      );
    }

    final timeline = feeds.every(Feed.timeline.contains);
    final explore = feeds.every(Feed.explore.contains);
    final search = feeds.every(Feed.search.contains);
    if (feeds.length == 1 && !timeline && !explore) return page(0);
    final width = MediaQuery.sizeOf(context).width;
    final section = timeline || explore || search;
    final scale = MediaQuery.textScalerOf(context);
    final header = LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        return SizedBox(
          height: tv ? 68 : (section ? 50 : 46) + (scale.scale(14) - 14).clamp(0, 26),
          child: Row(
            children: [
              Expanded(
                child: TabBar(
                  controller: controller,
                  isScrollable: true,
                  tabAlignment: tv || section ? TabAlignment.start : TabAlignment.center,
                  padding: EdgeInsets.symmetric(horizontal: tv ? 16 : 6),
                  labelPadding: EdgeInsets.symmetric(
                    horizontal: tv
                        ? 20
                        : section && width < 420
                        ? 12
                        : 16,
                  ),
                  splashBorderRadius: BorderRadius.circular(12),
                  overlayColor: tv
                      ? WidgetStateProperty.resolveWith(
                          (states) => states.contains(WidgetState.focused)
                              ? Theme.of(context).colorScheme.primary.withValues(alpha: .32)
                              : null,
                        )
                      : null,
                  labelStyle: tv
                      ? const TextStyle(fontSize: 21, fontWeight: FontWeight.w600)
                      : section
                      ? Theme.of(context).textTheme.titleSmall
                            ?.copyWith(fontSize: 15, fontWeight: FontWeight.w600)
                      : null,
                  unselectedLabelStyle: tv
                      ? const TextStyle(fontSize: 19)
                      : section
                      ? const TextStyle(fontSize: 14, fontWeight: FontWeight.w400)
                      : null,
                  tabs: [
                    for (final tab in feeds)
                      if (Feed.messages.contains(tab))
                        Tab(
                          child: UnreadBadge(
                            inline: true,
                            feed: tab,
                            child: Text(context.l10n.feed(tab)),
                          ),
                        )
                      else
                        Tab(text: context.l10n.feed(tab)),
                  ],
                ),
              ),
              if (timeline)
                IconButton.filledTonal(
                  tooltip: context.l10n.createPost,
                  icon: const Icon(Icons.edit_square, size: 20),
                  onPressed: () async {
                    if (!await signIn(context) || !context.mounted) return;
                    final owner = context.read<Accounts>().owner;
                    if (owner == 'guest') return;
                    await openPage<bool>(
                      context,
                      CreatorEditor(owner: owner, video: false, cloud: false),
                    );
                  },
                ),
              if (onSearch != null)
                IconButton(
                  tooltip: context.l10n.search,
                  icon: const Icon(Icons.search_rounded),
                  onPressed: onSearch,
                ),
              if (tv && room > scale.scale(660))
                Padding(
                  padding: const EdgeInsets.only(left: 12, right: 24),
                  child: Text(
                    'Sekiya',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
    final pages = [for (var i = 0; i < feeds.length; i++) page(i)];
    final content = tv
        ? TvChannels(
            key: ValueKey(Object.hashAll(feeds)),
            controller: controller,
            header: header,
            pages: pages,
          )
        : Column(
            children: [
              header,
              Expanded(
                child: TabBarView(
                  controller: controller,
                  physics: (feeds.every(Feed.home.contains) || explore || timeline)
                      ? const ClampingScrollPhysics()
                      : null,
                  children: pages,
                ),
              ),
            ],
          );
    final maxWidth = tv
        ? double.infinity
        : timeline
        ? 760.0
        : feeds.every(Feed.messages.contains)
        ? 840.0
        : search
        ? 1160.0
        : 1600.0;
    final frame = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: content,
      ),
    );
    if (controller != null) return frame;
    return DefaultTabController(length: feeds.length, initialIndex: initial, child: frame);
  }
}

class _Sections extends StatelessWidget {
  const _Sections();
  @override
  Widget build(BuildContext context) {
    final model = context.watch<FeedModel>();
    final tabs = model.items;
    if (tabs.isEmpty) {
      if (model.busy) return const FeedSkeleton(Feed.sections);
      return StatusPanel(
        context.l10n.optionalIssue(model.error) ?? context.l10n.noSections,
        autofocus: context.read<Preferences>().tv,
        onTap: model.error == null ? null : model.refresh,
      );
    }
    Widget panel(Entry tab) => FeedView(Feed.channelItems, argument: tab.id, key: ValueKey(tab.id));
    if (tabs.length == 1) return panel(tabs.first);
    final c = Theme.of(context).colorScheme;
    final header = Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: TabBar.secondary(
        isScrollable: true,
        tabAlignment: TabAlignment.start,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        labelColor: c.onSecondaryContainer,
        dividerHeight: 0,
        indicatorSize: TabBarIndicatorSize.tab,
        indicator: ShapeDecoration(color: c.secondaryContainer, shape: const StadiumBorder()),
        splashBorderRadius: BorderRadius.circular(32),
        tabs: [
          for (final tab in tabs)
            Tab(height: 42, text: tab.title.isEmpty ? context.l10n.categoryId(tab.id) : tab.title),
        ],
      ),
    );
    final pages = [for (final (i, tab) in tabs.indexed) _FeedRetap.tab(i, panel(tab))];
    return DefaultTabController(
      length: tabs.length,
      child: context.read<Preferences>().tv
          ? TvChannels(
              key: ValueKey(Object.hashAll(tabs.map((e) => e.id))),
              header: header,
              pages: pages,
            )
          : Column(
              children: [
                header,
                Expanded(child: TabBarView(children: pages)),
              ],
            ),
    );
  }
}

class FeedView extends StatelessWidget {
  const FeedView(
    this.feed, {
    this.argument = '',
    this.header,
    this.onOpen,
    this.selectedId,
    this.tab,
    super.key,
  });
  final int? tab;
  final ValueChanged<Entry>? onOpen;
  final String? selectedId;
  final Widget? header;
  final Feed feed;
  final String argument;
  @override
  Widget build(BuildContext context) {
    final owner = feed.private || feed == Feed.recommended || Feed.relations.contains(feed)
        ? context.select<Accounts, String>((accounts) => accounts.owner)
        : null;
    if (feed.private && owner == 'guest') {
      return StatusPanel(
        context.l10n.loginToView(context.l10n.feed(feed)),
        autofocus: context.read<Preferences>().tv,
        icon: Icons.lock_outline_rounded,
        action: context.l10n.signIn,
        onTap: () => signIn(context),
      );
    }
    if (feed == Feed.chat) {
      final version = context.select<Accounts, int>((a) => a.sessionVersion);
      return ChatRoomPage(key: ValueKey((owner, version)), owner: owner!, tab: tab);
    }
    final revision = feed == Feed.favorites
        ? context.select<Shelf, int>((s) => s.favoritesRevision)
        : feed == Feed.favoritePosts
        ? context.select<Shelf, int>((s) => s.favoritePostsRevision)
        : feed == Feed.inbox
        ? context.select<Shelf, int>((s) => s.inboxRevision)
        : feed == Feed.following
        ? context.select<Shelf, int>((s) => s.timelineRevision + s.followingRevision)
        : Feed.timeline.contains(feed)
        ? context.select<Shelf, int>((s) => s.timelineRevision)
        : 0;
    if (feed == Feed.following && argument.isEmpty) {
      final version = context.select<Accounts, int>((a) => a.sessionVersion);
      return FollowingPage(owner!, revision, key: ValueKey((owner, version)));
    }
    final query = (feed: feed, argument: argument);
    if (feed == Feed.sections) {
      return ChangeNotifierProvider(
        create: (ctx) =>
            FeedModel(ctx.read<Library>(), query)
              ..open(cache: !ctx.read<Preferences>().on(Option.privateMode)),
        child: const _Sections(),
      );
    }
    return ChangeNotifierProvider(
      key: ValueKey((query, owner, revision)),
      create: (ctx) =>
          FeedModel(ctx.read<Library>(), query)
            ..open(cache: !ctx.read<Preferences>().on(Option.privateMode)),
      child: FeedList(header: header, onOpen: onOpen, selectedId: selectedId),
    );
  }
}

class FeedList extends StatefulWidget {
  const FeedList({
    this.header,
    this.nested = false,
    this.onRefresh,
    this.subject,
    this.thread = false,
    this.onExpand,
    this.onOpen,
    this.selectedId,
    super.key,
  });
  final ValueChanged<Entry>? onOpen;
  final String? selectedId;
  final Entry? subject;
  final bool thread;
  final ValueChanged<Entry>? onExpand;
  final Widget? header;
  final bool nested;
  final Future<void> Function()? onRefresh;
  @override
  State<FeedList> createState() => _FeedListState();
}

class _FeedListState extends State<FeedList> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final scroll = ScrollController();
  final _backToTop = ValueNotifier(false);
  final Map<int, FocusNode> _nodes = {};
  int _active = 0;
  int? _preferredColumn;
  int _skippedPages = 0;
  bool _unread = false;
  List<Entry>? _checked;
  FocusNode _node(int index) => _nodes.putIfAbsent(index, () => FocusNode(debugLabel: '视频 $index'));
  @override
  void initState() {
    super.initState();
    scroll.addListener(_load);
  }

  int? _lastRetap;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final event = _FeedRetap.of(context);
    final previous = _lastRetap;
    _lastRetap = event?.serial;
    if (event == null || !event.active || previous == null || previous == event.serial) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.nested || ModalRoute.isCurrentOf(context) != true) return;
      final prefs = context.read<Preferences>();
      if (scroll.hasClients && scroll.offset > 1) {
        _toTop(prefs);
      } else if (prefs.value(Choice.retapAction) == 2 && !context.read<FeedModel>().busy) {
        (widget.onRefresh ?? context.read<FeedModel>().refresh)();
      }
    });
  }

  void _toTop(Preferences prefs) {
    if (!scroll.hasClients) return;
    final duration = prefs.timing(context, 300);
    if (duration == Duration.zero) {
      scroll.jumpTo(0);
    } else {
      scroll.animateTo(0, duration: duration, curve: Curves.easeOutCubic);
    }
  }

  void _load() {
    if (!scroll.hasClients || !mounted) return;
    final model = context.read<FeedModel>();
    _approachEnd(model, scroll.position);
  }

  void _approachEnd(FeedModel model, ScrollMetrics metrics) {
    if (model.error != null || !model.more || model.busy) return;
    final prefs = context.read<Preferences>();
    if (!prefs.on(Option.preloadPage) || prefs.on(Option.privateMode)) {
      model.cancelPreload();
    } else if (metrics.extentBefore > 0 && metrics.extentAfter < metrics.viewportDimension * 2.5) {
      model.preload();
    }
    if (metrics.extentAfter < 450) model.next();
  }

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    _backToTop.dispose();
    scroll.dispose();
    super.dispose();
  }

  void _focused(int index) {
    _active = index;
    if (!scroll.hasClients) return;
    final target = _nodes[index]?.context?.findRenderObject();
    if (target == null || !target.attached) return;
    final viewport = RenderAbstractViewport.of(target);
    final position = scroll.position;
    // Include the enlarged cover and its focus ring, in either direction.
    final start = viewport.getOffsetToReveal(target, 0).offset - 12;
    final end = viewport.getOffsetToReveal(target, 1).offset + 12;
    final offset = start < position.pixels || end > start ? start : math.max(end, position.pixels);
    final next = offset.clamp(position.minScrollExtent, position.maxScrollExtent);
    if ((next - position.pixels).abs() < .5) return;
    final prefs = context.read<Preferences>();
    final duration = prefs.on(Option.animateFocus) ? prefs.timing(context, 145) : Duration.zero;
    if (duration == Duration.zero) {
      position.jumpTo(next);
    } else {
      position.animateTo(next, duration: duration, curve: Curves.easeOutCubic);
    }
  }

  KeyEventResult _direction(KeyEvent event, int columns, double stride, int count) {
    if (event is KeyUpEvent || _nodes[_active]?.hasPrimaryFocus != true) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final row = _active ~/ columns;
    final column = _active % columns;
    final lastRow = (count - 1) ~/ columns;
    late final int next;
    switch (key) {
      case LogicalKeyboardKey.arrowLeft:
        if (column == 0) return KeyEventResult.ignored;
        _preferredColumn = null;
        next = _active - 1;
      case LogicalKeyboardKey.arrowRight:
        if (column == columns - 1 || _active == count - 1) return KeyEventResult.handled;
        _preferredColumn = null;
        next = _active + 1;
      case LogicalKeyboardKey.arrowDown ||
          LogicalKeyboardKey.arrowUp ||
          LogicalKeyboardKey.pageDown ||
          LogicalKeyboardKey.pageUp:
        final up = key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.pageUp;
        final page = key == LogicalKeyboardKey.pageUp || key == LogicalKeyboardKey.pageDown;
        if (up && row == 0) {
          return page || TvChannels.focusHeader(context)
              ? KeyEventResult.handled
              : KeyEventResult.ignored;
        }
        if (!up && row == lastRow) {
          final model = context.read<FeedModel>();
          if (model.error != null) return KeyEventResult.ignored;
          if (model.more) model.next();
          return KeyEventResult.handled;
        }
        final step = page && scroll.hasClients
            ? math.max(1, (scroll.position.viewportDimension / stride).floor())
            : 1;
        final toRow = (row + (up ? -step : step)).clamp(0, lastRow);
        // An incomplete final row shouldn't permanently change the desired column.
        final wanted = (_preferredColumn ?? column).clamp(0, columns - 1);
        next = math.min(count - 1, toRow * columns + wanted);
        _preferredColumn = next % columns == wanted ? null : wanted;
      default:
        return KeyEventResult.ignored;
    }
    final focus = _node(next);
    if (focus.context == null && scroll.hasClients) {
      final active = _nodes[_active]!.context!.findRenderObject()!;
      final start = RenderAbstractViewport.of(active).getOffsetToReveal(active, 0).offset;
      final offset = start + (next ~/ columns - row) * stride - 12;
      scroll.jumpTo(offset.clamp(0, scroll.position.maxScrollExtent));
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            focus.context != null &&
            focus.canRequestFocus &&
            ModalRoute.isCurrentOf(context) == true) {
          focus.requestFocus();
        }
      });
    } else {
      focus.requestFocus();
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final prefs = context.watch<Preferences>();
    final model = context.watch<FeedModel>();
    final feed = model.query.feed;
    final applyRules = switch (feed) {
      Feed.recommended ||
      Feed.popular ||
      Feed.latest ||
      Feed.channelItems ||
      Feed.videosFound ||
      Feed.uploads ||
      Feed.related ||
      Feed.following ||
      Feed.posts ||
      Feed.hotPosts ||
      Feed.postsFound => true,
      _ => false,
    };
    final rules = applyRules
        ? context.select<Shelf, (String, int)>((s) => (s.owner, s.ruleRevision))
        : null;
    final filter = rules == null ? null : context.read<Shelf>().rules;
    final visible = filter == null || filter.count == 0
        ? model.items
        : model.items.where((item) => !filter.blocks(item)).toList(growable: false);
    final filtered = visible.length != model.items.length;
    final inbox = feed == Feed.inbox;
    final items = inbox && _unread ? visible.where((e) => e.unread > 0).toList() : visible;
    if (items.isNotEmpty) {
      _skippedPages = 0;
      if (_active >= items.length) _active = items.length - 1;
    } else if (filtered && !model.busy && model.error == null) {
      // Retain raw pages for undo. Each next() uses the server offset.
      if (model.more && _skippedPages < 3 && _checked != model.items) {
        _checked = model.items;
        _skippedPages++;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && model == context.read<FeedModel>() && model.items == _checked) {
            model.next();
          }
        });
        return const Center(child: CircularProgressIndicator());
      }
      return StatusPanel(
        context.l10n.filteredOut,
        autofocus: prefs.tv,
        icon: Icons.visibility_off_outlined,
        action: model.more ? context.l10n.continueLoading : context.l10n.manageFilters,
        onTap: model.more ? model.next : () => openPage<void>(context, const VideoRulesPage()),
      );
    }
    final tv = prefs.tv;
    if (visible.isEmpty && widget.header == null && !model.busy && !(inbox && _unread)) {
      final search = Feed.search.contains(feed);
      final timeline = feed == Feed.following ? DefaultTabController.maybeOf(context) : null;
      final tabs = prefs.tabs(TabArea.timeline);
      final canExplore =
          timeline != null &&
          model.query.argument.isEmpty &&
          timeline.length == tabs.length &&
          tabs.contains(Feed.posts) &&
          model.error == null;
      return StatusPanel(
        context.l10n.feedIssue(feed, model.error) ??
            switch (feed) {
              Feed.favorites => context.l10n.noFavorites,
              Feed.favoritePosts => context.l10n.noFavoritePosts,
              Feed.live => context.l10n.noLiveRooms,
              Feed.channelItems => context.l10n.noChannelItems,
              Feed.images => context.l10n.noArt,
              Feed.channels => context.l10n.noChannels,
              Feed.chat => context.l10n.noChatMessages,
              Feed.media => context.l10n.noMedia,
              Feed.following =>
                model.query.argument.isEmpty
                    ? context.l10n.noFollowingUpdates
                    : context.l10n.creatorEmpty,
              Feed.comments || Feed.postComments => context.l10n.noComments,
              Feed.followingUsers => context.l10n.noFollowingUsers,
              Feed.fans => context.l10n.noFans,
              Feed.inbox => context.l10n.noMessages,
              Feed.notices => context.l10n.noNotices,
              Feed.replies => context.l10n.noReplies,
              Feed.mentions => context.l10n.noMentions,
              _ =>
                Feed.search.contains(feed)
                    ? context.l10n.noResults(context.l10n.feed(feed))
                    : context.l10n.noContent,
            },
        autofocus: tv && !widget.nested,
        detail: model.error == null
            ? switch (feed) {
                Feed.favorites => context.l10n.favoritesHelp,
                Feed.favoritePosts => context.l10n.favoritePostsHelp,
                Feed.following => model.query.argument.isEmpty ? context.l10n.followingHelp : null,
                Feed.inbox => context.l10n.messagesHelp,
                _ => null,
              }
            : null,
        icon: model.error != null
            ? Icons.cloud_off_outlined
            : switch (feed) {
                Feed.favorites || Feed.favoritePosts => Icons.bookmark_border_rounded,
                Feed.following => Icons.people_outline_rounded,
                Feed.live => Icons.live_tv_rounded,
                Feed.comments || Feed.postComments || Feed.replies => Icons.mode_comment_outlined,
                Feed.inbox => Icons.forum_outlined,
                Feed.mentions => Icons.alternate_email_rounded,
                Feed.notices => Icons.notifications_none_rounded,
                Feed.images => Icons.photo_library_outlined,
                Feed.channels => Icons.tag_rounded,
                Feed.media => Icons.folder_open_outlined,
                _ => search ? Icons.search_off_rounded : Icons.inbox_outlined,
              },
        action: canExplore
            ? context.l10n.browseAll
            : model.error != null
            ? context.l10n.retry
            : context.l10n.refresh,
        onTap: canExplore
            ? () => timeline.animateTo(tabs.indexOf(Feed.posts))
            : search && model.error == null
            ? null
            : model.refresh,
      );
    }
    final art = feed == Feed.images || feed == Feed.imagesFound || feed == Feed.authorArt;
    final directory = [
      Feed.media,
      Feed.mediaFound,
      Feed.authorMedia,
      Feed.channels,
      Feed.channelsFound,
    ].contains(feed);
    final discovery = art || directory;
    final timeline =
        Feed.timeline.contains(feed) ||
        feed == Feed.authorPosts ||
        feed == Feed.favoritePosts ||
        feed == Feed.postsFound ||
        feed == Feed.myPosts;
    final grid =
        discovery ||
        !timeline &&
            (items.isNotEmpty
                ? items.every((e) => e.playable)
                : !Feed.messages.contains(feed) &&
                      !const {
                        Feed.comments,
                        Feed.postComments,
                        Feed.usersFound,
                        Feed.followingUsers,
                        Feed.fans,
                        Feed.chat,
                        Feed.channelItems,
                      }.contains(feed));
    final preferRow =
        !tv &&
        (feed == Feed.videosFound
            ? prefs.on(Option.searchList)
            : feed == Feed.related ||
                  prefs.on(Option.homeList) &&
                      (Feed.home.contains(feed) ||
                          feed == Feed.channelItems ||
                          feed == Feed.favorites));
    final quickTop =
        !tv &&
        prefs.on(Option.quickTop) &&
        !widget.nested &&
        (Feed.home.contains(feed) ||
            Feed.timeline.contains(feed) ||
            Feed.explore.contains(feed) ||
            Feed.search.contains(feed) ||
            feed == Feed.channelItems ||
            feed == Feed.favorites);

    final ratio = prefs.cardRatio;
    final inset = tv ? 22.0 : 12.0;
    final spacing = tv ? 22.0 : 8.0;
    final textScale = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final available = math.max(1.0, box.maxWidth - 2 * inset);
        final horizontal = preferRow && supportsVideoRow(prefs, textScale, available);
        final preferredColumns = directory
            ? math.max(1, ((available + spacing) / (tv ? 400 : 326)).floor())
            : art && !tv
            ? math.max(
                1,
                (available / (prefs.value(Choice.density).clamp(180, 300) + spacing)).ceil(),
              )
            : horizontal
            ? math.max(
                1,
                ((available + spacing) /
                        math.max(
                          math.max(300, prefs.value(Choice.density) * 1.5),
                          200 + spacing + textScale.scale(prefs.titleSize) * 5,
                        ))
                    .floor(),
              )
            : tv
            ? math.min(
                prefs.value(Choice.tvColumns),
                math.max(
                  1,
                  ((available + spacing) /
                          (math.max(150, textScale.scale(prefs.titleSize) * 7.5) + spacing))
                      .floor(),
                ),
              )
            : math.max(1, (available / (prefs.value(Choice.density) + spacing)).ceil());
        final columns = preferRow && !horizontal
            ? 1
            : tv || horizontal || directory
            ? preferredColumns
            : math.min(
                preferredColumns,
                math.max(
                  1,
                  ((available + spacing) / (math.max(134, textScale.scale(110)) + spacing)).floor(),
                ),
              );
        final width = (available - (columns - 1) * spacing) / columns;
        final extent = art
            ? width * (tv ? .70 : .94) +
                  textScale.scale(tv ? 17 : 14) * 1.5 +
                  textScale.scale(tv ? 14 : 12) * 1.5 +
                  21
            : directory
            ? math.max(
                tv ? 112.0 : 96.0,
                textScale.scale(tv ? 17 : 15) * 1.5 + textScale.scale(tv ? 14 : 12) * 3 + 30,
              )
            : videoTileHeight(prefs, textScale, width, horizontal: horizontal);
        if (model.busy && visible.isEmpty && widget.header == null && !(inbox && _unread)) {
          return FeedSkeleton(
            feed,
            columns: columns,
            extent: grid ? extent : null,
            horizontal: horizontal || directory,
            gap: spacing,
            inset: inset,
          );
        }
        void open(int i, [Object? tag]) {
          final handler = widget.onOpen;
          if (handler != null) {
            handler(items[i]);
          } else {
            openEntry(context, items[i], feed: feed, tag: tag);
          }
        }

        final content = CustomScrollView(
          controller: widget.nested ? null : scroll,
          primary: widget.nested,
          physics: const AlwaysScrollableScrollPhysics(),
          key: PageStorageKey((model.query, model.parent, model.ascending)),
          slivers: [
            if (widget.header != null) SliverToBoxAdapter(child: widget.header),
            if (feed == Feed.channels && items.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(inset + 4, 10, inset + 4, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.channelHeading,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(context.l10n.channelIntro, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
            if (inbox) ...[
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 840),
                    child: FilterBar<bool>(
                      options: {false: context.l10n.all, true: context.l10n.unread},
                      value: _unread,
                      onChanged: (value) => setState(() => _unread = value),
                      trailing: IconButton(
                        tooltip: context.l10n.refreshInbox,
                        onPressed: model.busy ? null : model.refresh,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ),
                  ),
                ),
              ),
              if (items.isEmpty && !model.busy && model.error == null)
                SliverToBoxAdapter(
                  child: StatusPanel(
                    model.more ? context.l10n.noUnreadHere : context.l10n.noUnread,
                    icon: Icons.mark_chat_read_outlined,
                    action: context.l10n.showAll,
                    onTap: () => setState(() => _unread = false),
                  ),
                ),
            ],
            if (grid)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(inset, tv ? 14 : 8, inset, tv ? 14 : 6),
                sliver: SliverGrid.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    crossAxisSpacing: spacing,
                    mainAxisSpacing: spacing,
                    mainAxisExtent: extent,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) => discovery
                      ? DiscoveryTile(
                          items[i],
                          key: ValueKey(items[i].key),
                          node: tv ? _node(i) : null,
                          onFocused: () => _focused(i),
                          autofocus: tv && i == _active,
                          open: (tag) => open(i, tag),
                        )
                      : VideoTile(
                          items[i],
                          key: ValueKey(items[i].key),
                          node: tv ? _node(i) : null,
                          onFocused: () => _focused(i),
                          autofocus: tv && i == _active,
                          horizontal: horizontal,
                          showOverlay: !tv || width > 160 && width >= textScale.scale(150),
                          ratio: ratio,
                          open: (tag) => open(i, tag),
                        ),
                ),
              )
            else
              SliverList.separated(
                itemCount: items.length,
                separatorBuilder: (_, _) => Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: timeline ? 760 : 840),
                    child: Divider(
                      height: timeline ? 8 : 1,
                      thickness: timeline ? 8 : 1,
                      color: timeline
                          ? Theme.of(context).colorScheme.surfaceContainerLow
                          : Theme.of(context).colorScheme.outlineVariant,
                      indent: timeline ? 0 : 16,
                      endIndent: timeline ? 0 : 16,
                    ),
                  ),
                ),
                itemBuilder: (context, i) => Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: timeline ? 760 : 840),
                    child: Feed.messages.contains(feed)
                        ? MessageRow(
                            items[i],
                            feed,
                            open: feed == Feed.inbox ? () => open(i) : null,
                            selected: widget.selectedId == items[i].id,
                            autofocus: tv && i == 0,
                          )
                        : widget.subject != null && items[i].kind == Kind.comment
                        ? CommentTile(
                            items[i],
                            subject: widget.subject!,
                            thread: widget.thread,
                            onExpand: widget.onExpand,
                            key: ValueKey(items[i].key),
                          )
                        : timeline || items[i].kind == Kind.post
                        ? TimelineTile(
                            items[i],
                            key: ValueKey(items[i].key),
                            open: (tag) => open(i, tag),
                            autofocus: tv && i == 0,
                          )
                        : EntryRow(
                            items[i],
                            autofocus: tv && i == 0,
                            open: [Kind.comment, Kind.message].contains(items[i].kind)
                                ? null
                                : (tag) => open(i, tag),
                          ),
                  ),
                ),
              ),
            if (model.busy || model.error != null || model.more)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: model.busy
                        ? const CircularProgressIndicator()
                        : model.error != null
                        ? TextButton(
                            onPressed: model.retry,
                            child: Text(
                              context.l10n.retryIssue(context.l10n.feedIssue(feed, model.error)!),
                            ),
                          )
                        : TextButton(onPressed: model.next, child: Text(context.l10n.loadMore)),
                  ),
                ),
              ),
            if (!widget.nested && MediaQuery.paddingOf(context).bottom > 0)
              SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 8)),
          ],
        );
        final refresh = RefreshIndicator(
          onRefresh: widget.onRefresh ?? model.refresh,
          child: content,
        );
        return Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: tv && grid
              ? (_, event) => _direction(event, columns, extent + spacing, items.length)
              : null,
          child: widget.nested
              ? NotificationListener<ScrollUpdateNotification>(
                  onNotification: (event) {
                    if (event.depth == 0 && event.metrics.axis == Axis.vertical) {
                      _approachEnd(model, event.metrics);
                    }
                    return false;
                  },
                  child: content,
                )
              : quickTop
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    NotificationListener<ScrollUpdateNotification>(
                      onNotification: (event) {
                        if (event.depth != 0 || event.metrics.axis != Axis.vertical) return false;
                        final metrics = event.metrics;
                        if (metrics.extentBefore < metrics.viewportDimension ||
                            (event.scrollDelta ?? 0) > 0) {
                          _backToTop.value = false;
                        } else if ((event.scrollDelta ?? 0) < 0 && !metrics.outOfRange) {
                          _backToTop.value = true;
                        }
                        return false;
                      },
                      child: refresh,
                    ),
                    Positioned(
                      right: 14,
                      bottom: MediaQuery.paddingOf(context).bottom + 12,
                      child: ValueListenableBuilder(
                        valueListenable: _backToTop,
                        builder: (context, visible, _) => visible
                            ? FloatingActionButton.small(
                                heroTag: null,
                                tooltip: context.l10n.backToTop,
                                onPressed: () => _toTop(prefs),
                                child: const Icon(Icons.vertical_align_top_rounded),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ],
                )
              : refresh,
        );
      },
    );
  }
}
