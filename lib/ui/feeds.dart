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
import '../data/unread.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'cards.dart';
import 'chat_room_page.dart';
import 'comments.dart';
import 'core.dart';
import 'creator_editor.dart';
import 'discovery.dart';
import 'feed_layout.dart';
import 'feed_model.dart';
import 'feed_prediction.dart';
import 'following.dart';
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
  const _FeedRetap(this.serial, {required super.child});
  final int serial;

  static _FeedRetap? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FeedRetap>();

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
    this.onTabChanged,
    super.key,
  });
  final List<Feed> feeds;
  final int initial;
  final int? retap;
  final TabController? controller;
  final bool tv;
  final ValueChanged<Feed>? onSearch;
  final ValueChanged<Feed>? onTabChanged;
  final String argument;
  @override
  Widget build(BuildContext context) {
    Widget page(int i) {
      final feed = feeds[i];
      return feed == Feed.popular && argument.isEmpty
          ? const _PopularPeriods(key: ValueKey(Feed.popular))
          : FeedView(feed, argument: argument, tab: i, key: ValueKey((feed, argument)));
    }

    final timeline = feeds.every(Feed.timeline.contains);
    final explore = feeds.every(Feed.explore.contains);
    final search = feeds.every(Feed.search.contains);
    Widget wrap(Widget child) => tv || retap == null ? child : _FeedRetap(retap!, child: child);
    if (feeds.length == 1 && !timeline && !explore) return wrap(page(0));
    final section = timeline || explore || search;
    final scale = MediaQuery.textScalerOf(context);
    final header = LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth;
        return Row(
          children: [
            Expanded(
              child: FeedTabBar(
                controller: controller,
                onTap: (i) => onTabChanged?.call(feeds[i]),
                tv: tv,
                section: section,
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
                onPressed: context.touchAction(() async {
                  if (!await signIn(context) || !context.mounted) return;
                  final owner = context.read<Accounts>().owner;
                  if (owner == 'guest') return;
                  await openPage<bool>(
                    context,
                    CreatorEditor(owner: owner, video: false, cloud: false),
                  );
                }),
              ),
            if (onSearch != null)
              IconButton(
                tooltip: context.l10n.search,
                icon: const Icon(Icons.search_rounded),
                onPressed: context.touchAction(() {
                  final index = (controller ?? DefaultTabController.maybeOf(context))?.index;
                  onSearch!(feeds[index ?? initial]);
                }),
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
            onChanged: onTabChanged == null ? null : (i) => onTabChanged!(feeds[i]),
          )
        : Column(
            children: [
              header,
              Expanded(
                child: NotificationListener<ScrollEndNotification>(
                  onNotification: (event) {
                    final metrics = event.metrics;
                    if (event.depth == 0 && metrics is PageMetrics) {
                      final index = metrics.page?.round();
                      if (index != null && index >= 0 && index < feeds.length) {
                        onTabChanged?.call(feeds[index]);
                      }
                    }
                    return false;
                  },
                  child: TouchTabPages(
                    controller: controller,
                    physics: (feeds.every(Feed.home.contains) || explore || timeline)
                        ? const ClampingScrollPhysics()
                        : null,
                    children: pages,
                  ),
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
    if (controller != null) return wrap(frame);
    return wrap(DefaultTabController(length: feeds.length, initialIndex: initial, child: frame));
  }
}

class _PopularPeriods extends StatelessWidget {
  const _PopularPeriods({super.key});

  @override
  Widget build(BuildContext context) {
    final tv = context.read<Preferences>().tv;
    final header = FeedTabBar(
      tv: tv,
      tabs: [
        Tab(text: context.l10n.popularWeek),
        Tab(text: context.l10n.popularMonth),
        Tab(text: context.l10n.popularQuarter),
      ],
    );
    final pages = [
      for (final days in ['7', '30', '90'])
        FeedView(Feed.popular, argument: days, key: ValueKey(days)),
    ];
    return DefaultTabController(
      length: pages.length,
      child: tv
          ? TvChannels(header: header, pages: pages, channelKeys: false)
          : Column(
              children: [
                header,
                Expanded(child: TouchTabPages(children: pages)),
              ],
            ),
    );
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
        onTap: (_) => context.touch(),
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
    final pages = tabs.map(panel).toList();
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
                Expanded(child: TouchTabPages(children: pages)),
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
    final session = feed == Feed.inbox ? context.select<Accounts, int>((a) => a.sessionVersion) : 0;
    return ChangeNotifierProvider(
      key: ValueKey((query, owner, session, revision)),
      create: (ctx) => FeedModel(
        ctx.read<Library>(),
        query,
        onPage: feed == Feed.inbox
            ? (rows) => ctx.read<Unread>().observeInbox(session, rows)
            : null,
      )..open(cache: !ctx.read<Preferences>().on(Option.privateMode)),
      child: FeedList(header: header, onOpen: onOpen, selectedId: selectedId),
    );
  }
}

class FeedList extends StatefulWidget {
  const FeedList({
    this.header,
    this.pinnedHeader,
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
  final Widget? pinnedHeader;
  final bool nested;
  final Future<void> Function()? onRefresh;
  @override
  State<FeedList> createState() => _FeedListState();
}

class _FeedListState extends State<FeedList>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  @override
  bool get wantKeepAlive => true;
  final scroll = ScrollController();
  final _prediction = FeedPrediction();
  final _clock = Stopwatch()..start();
  FeedModel? _model;
  int? _session;
  bool _foreground = true, _visible = true;
  final Map<int, FocusNode> _nodes = {};
  int _active = 0;
  int? _preferredColumn;
  int _skippedPages = 0;
  int? _inboxRevision;
  List<Entry>? _checked;
  FocusNode _node(int index) => _nodes.putIfAbsent(index, () => FocusNode(debugLabel: '视频 $index'));
  @override
  void initState() {
    super.initState();
    final binding = WidgetsBinding.instance;
    _foreground =
        binding.lifecycleState == null || binding.lifecycleState == AppLifecycleState.resumed;
    binding.addObserver(this);
  }

  void _cancelPrediction() {
    _prediction.reset();
    _model?.cancelPreload();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (!_foreground) _cancelPrediction();
  }

  int? _lastRetap;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final selected = TouchTabPages.activeOf(context);
    final current = ModalRoute.isCurrentOf(context) ?? true;
    _visible = TickerMode.valuesOf(context).enabled && current && selected;
    if (!_visible) _cancelPrediction();
    final event = _FeedRetap.of(context);
    final previous = _lastRetap;
    _lastRetap = event?.serial;
    if (event == null || !_visible || previous == null || previous == event.serial) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.nested || !_visible) return;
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

  bool _onScroll(ScrollNotification event) {
    final metrics = event.metrics;
    if (event.depth != 0 || metrics.axis != Axis.vertical || !_visible || !_foreground) {
      return false;
    }
    if (event is ScrollEndNotification) _prediction.reset();
    if (event is! ScrollUpdateNotification) return false;
    final model = _model!;
    if (model.error != null || !model.more || model.busy) return false;
    // Only count motion inside the list. Crossing the end in one frame
    // still requests a page; springing back from either edge does not.
    double bound(double p) => p.clamp(metrics.minScrollExtent, metrics.maxScrollExtent);
    final before = metrics.pixels - (event.scrollDelta ?? 0);
    final demand = _prediction.update(
      now: _clock.elapsed,
      delta: bound(metrics.pixels) - bound(before),
      viewport: metrics.viewportDimension,
      remaining: metrics.extentAfter,
      leadTime: model.preloadLeadTime,
    );
    switch (demand) {
      case PageDemand.none:
        break;
      case PageDemand.preload:
        final prefs = context.read<Preferences>();
        if (prefs.on(Option.preloadPage) && !prefs.on(Option.privateMode)) model.preload();
      case PageDemand.next:
        _prediction.reset();
        model.next();
    }
    return false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelPrediction();
    for (final node in _nodes.values) {
      node.dispose();
    }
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
    final session = context.select<Accounts, int>((a) => a.sessionVersion);
    if (model != _model ||
        session != _session ||
        !prefs.on(Option.preloadPage) ||
        prefs.on(Option.privateMode)) {
      _cancelPrediction();
    }
    _model = model;
    _session = session;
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
    Widget nestedHeader() =>
        SliverOverlapInjector(handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context));
    Widget status(Widget child, {bool refreshable = false}) {
      if (!widget.nested && !refreshable && widget.header == null) return child;
      final content = CustomScrollView(
        primary: widget.nested,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (widget.nested) nestedHeader(),
          if (widget.header != null) SliverToBoxAdapter(child: widget.header),
          SliverFillRemaining(child: child),
        ],
      );
      return widget.nested
          ? content
          : RefreshIndicator(onRefresh: widget.onRefresh ?? model.refresh, child: content);
    }

    final filtered = visible.length != model.items.length;
    final inbox = feed == Feed.inbox;
    final shelf = inbox ? context.read<Shelf>() : null;
    List<Entry> items = visible;
    if (shelf != null) {
      final (revision, _) = context.select<Shelf, (int, int)>(
        (s) => (s.inboxRevision, s.pinRevision),
      );
      if (_inboxRevision != null && _inboxRevision != revision) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && context.read<FeedModel>() == model) model.refresh();
        });
      }
      _inboxRevision = revision;
      // Reorder only these rows. The server's pagination offset is unchanged.
      items = [
        ...visible.where((e) => shelf.conversationPinned(e.id)),
        ...visible.where((e) => !shelf.conversationPinned(e.id)),
      ];
    }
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
        return status(const Center(child: CircularProgressIndicator()));
      }
      return status(
        StatusPanel(
          context.l10n.filteredOut,
          autofocus: prefs.tv,
          icon: Icons.visibility_off_outlined,
          action: model.more ? context.l10n.continueLoading : context.l10n.manageFilters,
          onTap: model.more ? model.next : () => openPage<void>(context, const VideoRulesPage()),
        ),
      );
    }
    final tv = prefs.tv;
    if (visible.isEmpty && (widget.header == null || inbox) && !model.busy) {
      final search = Feed.search.contains(feed);
      final timeline = feed == Feed.following ? DefaultTabController.maybeOf(context) : null;
      final tabs = prefs.tabs(TabArea.timeline);
      final canExplore =
          timeline != null &&
          model.query.argument.isEmpty &&
          timeline.length == tabs.length &&
          tabs.contains(Feed.posts) &&
          model.error == null;
      return status(
        StatusPanel(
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
                Feed.moderation => context.l10n.noModerationLogs,
                Feed.staffInvites => context.l10n.noStaffInvites,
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
                  Feed.following =>
                    model.query.argument.isEmpty ? context.l10n.followingHelp : null,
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
              : model.error != null || tv && !search
              ? widget.onRefresh ?? model.refresh
              : null,
        ),
        refreshable: !tv && !search,
      );
    }
    final discovery = feed.artGrid || feed.directoryGrid;
    final timeline = feed.timelineLayout;
    final grid =
        discovery || !timeline && (items.isEmpty ? feed.videoGrid : items.every((e) => e.playable));
    final ratio = prefs.cardRatio;
    final textScale = MediaQuery.textScalerOf(context);
    final layout = LayoutBuilder(
      builder: (context, box) {
        final geometry = feedGrid(
          prefs,
          textScale,
          box.maxWidth,
          preferRow: feed.preferVideoRow(prefs),
          directory: feed.directoryGrid,
          art: feed.artGrid,
        );
        final (:inset, :spacing, :horizontal, :columns, :width, :extent) = geometry;
        final loading = model.busy && visible.isEmpty;
        final showChannels = feed == Feed.channels && (items.isNotEmpty || loading);
        Widget skeleton() =>
            FeedSkeleton(feed, grid: grid ? geometry : null, thread: widget.thread);
        if (loading && !widget.nested && widget.header == null && !showChannels && !(inbox && tv)) {
          return skeleton();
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
            if (widget.nested) nestedHeader(),
            if (widget.header != null) SliverToBoxAdapter(child: widget.header),
            if (widget.pinnedHeader case final header?) PinnedHeaderSliver(child: header),
            if (showChannels)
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
            if (loading)
              SliverFillRemaining(child: skeleton())
            else if (grid)
              SliverPadding(
                padding: geometry.padding(tv),
                sliver: SliverGrid.builder(
                  gridDelegate: geometry.delegate,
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
                    constraints: BoxConstraints(maxWidth: feed.listWidth),
                    child: Divider(
                      height: timeline ? 8 : 1,
                      thickness: timeline ? 8 : 1,
                      color: timeline
                          ? Theme.of(context).colorScheme.surfaceContainerLow
                          : inbox
                          ? Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .25)
                          : Theme.of(context).colorScheme.outlineVariant,
                      indent: timeline
                          ? 0
                          : inbox
                          ? 72
                          : 16,
                      endIndent: timeline ? 0 : 16,
                    ),
                  ),
                ),
                itemBuilder: (context, i) => Center(
                  key: inbox ? ValueKey(items[i].key) : null,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: feed.listWidth),
                    child: Feed.messages.contains(feed)
                        ? MessageRow(
                            items[i],
                            feed,
                            open: feed == Feed.inbox ? () => open(i) : null,
                            selected: widget.selectedId == items[i].id,
                            autofocus: tv && i == 0,
                            pinned: shelf?.conversationPinned(items[i].id) ?? false,
                            onPinChanged: shelf == null
                                ? null
                                : (pinned) => shelf.setConversationPinned(items[i].id, pinned),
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
            if (!loading && (model.busy || model.error != null || model.more))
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
        final list = NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: content,
        );
        final refresh = RefreshIndicator(onRefresh: widget.onRefresh ?? model.refresh, child: list);
        if (inbox && tv) {
          return Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: IconButton(
                  tooltip: context.l10n.refreshInbox,
                  onPressed: context.touchAction(model.busy ? null : model.refresh),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ),
              Expanded(child: refresh),
            ],
          );
        }
        return Focus(
          canRequestFocus: false,
          skipTraversal: true,
          onKeyEvent: tv && grid
              ? (_, event) => _direction(event, columns, extent + spacing, items.length)
              : null,
          child: widget.nested ? list : refresh,
        );
      },
    );
    return layout;
  }
}
