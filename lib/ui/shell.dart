import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'unread_badge.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../player/mini.dart';
import 'browse.dart';
import 'core.dart';
import 'main_navigation.dart';
import 'motion.dart';
import 'feeds.dart';
import 'profile.dart';
import 'page_deck.dart';
import 'search.dart';
import 'settings.dart';
import 'app_update_dialog.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  late int selected;
  final _seen = <int>{};
  final _retaps = List<int>.filled(3, 0);
  final _hidden = ValueNotifier(false);
  final _searchTag = Object();
  double _distance = 0;
  Feed? _exploreFeed;

  final _sections = [for (final e in mainDestinations) FocusScopeNode(debugLabel: '内容 · ${e.$1}')];
  final _panel = FocusScopeNode(debugLabel: '侧栏');
  final _tvSearch = FocusNode(debugLabel: '侧栏 · 搜索');
  final _tvSettings = FocusNode(debugLabel: '侧栏 · 设置');
  final _destinations = [for (final e in mainDestinations) FocusNode(debugLabel: '侧栏 · ${e.$1}')];

  @override
  void initState() {
    super.initState();
    selected = context.read<Preferences>().initialDestination;
    _seen.add(selected);
    _panel.addListener(_focusChanged);
    if (kReleaseMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(checkForUpdates(context, automatic: true));
      });
    }
    final accounts = context.read<Accounts>();
    if (accounts.profile(Site.main)?.avatar.isEmpty == true) {
      unawaited(accounts.completeProfile());
    }
  }

  @override
  void dispose() {
    _hidden.dispose();
    _panel.removeListener(_focusChanged);
    for (final node in [..._destinations, ..._sections, _panel, _tvSearch, _tvSettings]) {
      node.dispose();
    }
    super.dispose();
  }

  void _focusChanged() {
    if (mounted) setState(() {});
  }

  void _select(int i) {
    final prefs = context.read<Preferences>();
    if (!prefs.order.contains(i)) return;
    prefs.feedback(selected == i ? TouchStrength.selection : TouchStrength.light);
    if (selected != i) {
      prefs.rememberDestination(i);
    } else if (!prefs.tv && i < _retaps.length && prefs.value(Choice.retapAction) != 0) {
      _retaps[i]++;
    }
    setState(() {
      selected = i;
      _seen.add(i);
      _hidden.value = false;
      _distance = 0;
    });
    if (context.read<Preferences>().tv) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && selected == i) _sections[i].requestFocus();
      });
    }
  }

  bool _scroll(ScrollNotification n) {
    if (selected == 3 || n.metrics.axis != Axis.vertical || n.depth > 1) return false;
    if (n is ScrollStartNotification) _distance = 0;
    if (n is! ScrollUpdateNotification) return false;
    final delta = n.scrollDelta ?? 0;
    final m = n.metrics;
    // Ignore bounce and tiny reversals; don't toggle chrome on page layout.
    if (m.outOfRange || delta == 0) return false;
    if (_distance.sign != delta.sign) _distance = 0;
    _distance += delta;
    final threshold = context.read<Preferences>().value(Choice.barThreshold);
    if (m.extentBefore <= 2 || _distance < -threshold * .43) {
      _hidden.value = false;
    } else if (m.extentBefore >= threshold && _distance >= threshold && m.extentAfter > 0) {
      _hidden.value = true;
    }
    return false;
  }

  Widget _page(int i, Preferences prefs, {required bool rail}) {
    final page = switch (i) {
      0 => FeedTabs(
        prefs.channels,
        retap: _retaps[i],
        key: ValueKey(Object.hashAll(prefs.channels)),
        initial: prefs.channels.indexOf(prefs.firstChannel),
        tv: prefs.tv,
      ),
      1 || 2 => Builder(
        builder: (context) {
          final area = i == 1 ? TabArea.timeline : TabArea.explore;
          final tabs = prefs.tabs(area);
          return FeedTabs(
            tabs,
            retap: _retaps[i],
            key: ValueKey((Object.hashAll(tabs), prefs.tabChoice(area))),
            initial: prefs.firstTab(area, signedIn: context.read<Accounts>().signedIn),
            tv: prefs.tv,
            onSearch: rail ? null : (feed) => _openSearch(feed),
            onTabChanged: i == 2 ? (feed) => _exploreFeed = feed : null,
          );
        },
      ),
      _ => const ProfilePage(),
    };
    if (!prefs.tv) return page;
    return FocusScope(
      node: _sections[i],
      onKeyEvent: (scope, event) {
        if (event is KeyUpEvent ||
            event.logicalKey != LogicalKeyboardKey.arrowLeft ||
            selected != i) {
          return KeyEventResult.ignored;
        }
        // A grid handles its own inner moves. For channels and profile shortcuts,
        // let Flutter traverse the row until the first focusable control.
        final focus = FocusManager.instance.primaryFocus;
        if (focus?.context?.findAncestorWidgetOfExactType<EditableText>() != null) {
          return KeyEventResult.ignored;
        }
        if (focus != null &&
            (i == 3 || focus.context?.findAncestorWidgetOfExactType<TabBar>() != null)) {
          final center = focus.rect.center;
          final hasLeft = scope.traversalDescendants.any((candidate) {
            if (candidate == focus || candidate.context == null) return false;
            final rect = candidate.rect;
            return rect.center.dx < center.dx && center.dy >= rect.top && center.dy <= rect.bottom;
          });
          if (hasLeft) return KeyEventResult.ignored;
        }
        if (event is KeyDownEvent) _destinations[i].requestFocus();
        return KeyEventResult.handled;
      },
      child: page,
    );
  }

  void _search() => _openSearch();

  void _openSearch([Feed? source]) {
    final prefs = context.read<Preferences>();
    if (source == null && selected == 2) {
      final tabs = prefs.tabs(TabArea.explore);
      source = tabs.contains(_exploreFeed) ? _exploreFeed : tabs[prefs.firstTab(TabArea.explore)];
    }
    final category = selected == 1
        ? Feed.postsFound
        : switch (source) {
            Feed.images => Feed.imagesFound,
            Feed.channels => Feed.channelsFound,
            Feed.media => Feed.mediaFound,
            _ => null,
          };
    openPage<void>(context, SearchPage(tag: _searchTag, preferredCategory: category));
  }

  Widget _tools({required bool vertical}) {
    final user = context.watch<Accounts>().profile(Site.main);
    final colors = Theme.of(context).colorScheme;
    final prefs = context.watch<Preferences>();
    final showAvatar = prefs.on(Option.showSearchAvatar);
    final showMessages = user != null && prefs.on(Option.showSearchMessages);
    final profile = IconButton(
      tooltip: context.l10n.profileTitle,
      style: IconButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => _select(3),
      icon: user == null
          ? CircleAvatar(
              radius: 19,
              backgroundColor: colors.surfaceContainerHigh,
              foregroundColor: colors.primary,
              child: const Icon(Icons.person_rounded, size: 22),
            )
          : Avatar(user.avatar, size: 34),
    );
    final messages = IconButton(
      tooltip: context.l10n.messages,
      icon: const UnreadBadge(child: Icon(Icons.notifications_none_rounded)),
      onPressed: context.touchAction(() => openPage<void>(context, const BrowsePage.messages())),
    );
    if (vertical) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showAvatar) profile,
          if (showMessages) messages,
          SearchOrigin(
            tag: _searchTag,
            child: IconButton(
              tooltip: context.l10n.search,
              onPressed: context.touchAction(_search),
              icon: const Icon(Icons.search_rounded),
            ),
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 9, 0),
      child: Row(
        children: [
          Expanded(
            child: SearchOrigin(
              tag: _searchTag,
              child: SearchBar(
                hintText:
                    MediaQuery.sizeOf(context).width >=
                        MediaQuery.textScalerOf(context).scale(238) +
                            (showMessages ? 48 : 0) +
                            (showAvatar ? 48 : 0)
                    ? context.l10n.searchHome
                    : context.l10n.search,
                readOnly: true,
                constraints: const BoxConstraints(minHeight: 44, maxHeight: 44),
                elevation: const WidgetStatePropertyAll(0),
                padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
                backgroundColor: WidgetStatePropertyAll(
                  colors.onSecondaryContainer.withValues(alpha: 0.055),
                ),
                hintStyle: WidgetStatePropertyAll(TextStyle(fontSize: 14, color: colors.outline)),
                leading: Icon(Icons.search_outlined, color: colors.onSecondaryContainer),
                onTap: context.touchAction(_search),
              ),
            ),
          ),
          if (showMessages || showAvatar) const SizedBox(width: 7),
          if (showMessages) messages,
          if (showAvatar) profile,
        ],
      ),
    );
  }

  Widget _wideRail(Preferences prefs, List<int> order) {
    final size = MediaQuery.sizeOf(context);
    final labels = prefs.on(Option.railLabels);
    final extended =
        labels && size.width >= 960 && MediaQuery.textScalerOf(context).scale(14) <= 18;
    return NavigationRail(
      extended: extended,
      minExtendedWidth: 136,
      groupAlignment: 0.15,
      leading: Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 8),
        child: _tools(vertical: true),
      ),
      backgroundColor: Colors.transparent,
      selectedIndex: order.indexOf(selected),
      labelType: !extended && labels && size.height >= 460
          ? NavigationRailLabelType.selected
          : NavigationRailLabelType.none,
      onDestinationSelected: (n) => _select(order[n]),
      scrollable: true,
      destinations: [
        for (final i in order)
          NavigationRailDestination(
            icon: Icon(mainDestinations[i].$2),
            selectedIcon: Icon(mainDestinations[i].$3),
            label: Text(destinationTitle(context, i)),
          ),
      ],
    );
  }

  // Keep the gutter and the actual rail in sync when TV accessibility text grows.
  double _expandedRailWidth(BuildContext context) =>
      (90 + MediaQuery.textScalerOf(context).scale(18) * 7).clamp(216.0, 320.0);

  Widget _tvRail(Preferences prefs, List<int> order, {required bool pinned}) {
    final expanded = pinned || _panel.hasFocus && MediaQuery.sizeOf(context).width > 480;
    final colors = Theme.of(context).colorScheme;
    final width = expanded ? _expandedRailWidth(context) : 80.0;
    final user = context.watch<Accounts>().profile(Site.main);
    final accountFirst = order.first == 3;

    Widget button(String name, IconData icon, VoidCallback action, {int? index, FocusNode? node}) {
      final active = index == selected;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Tooltip(
          message: name,
          child: TextButton(
            focusNode: index == null ? node : _destinations[index],
            style:
                TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
                ).copyWith(
                  backgroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.focused)
                        ? colors.onSurface
                        : active
                        ? colors.secondaryContainer
                        : Colors.transparent,
                  ),
                  foregroundColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.focused)
                        ? colors.surface
                        : active
                        ? colors.onSecondaryContainer
                        : colors.onSurfaceVariant,
                  ),
                ),
            onPressed: action,
            child: Row(
              mainAxisAlignment: expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                if (index == 3 && user != null)
                  Avatar(user.avatar, size: 38)
                else
                  Icon(icon, size: 26),
                if (expanded) ...[
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      index == 3 && user != null
                          ? (user.name.isEmpty ? context.l10n.accountNumber(user.uid) : user.name)
                          : name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return FocusScope(
      node: _panel,
      onKeyEvent: (_, event) {
        if (event is KeyRepeatEvent && event.logicalKey == LogicalKeyboardKey.arrowRight) {
          return KeyEventResult.handled;
        }
        if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.arrowRight) {
          final focused = _destinations.indexWhere((n) => n.hasPrimaryFocus);
          if (focused >= 0 && focused != selected) {
            _select(focused);
          } else {
            _sections[selected].requestFocus();
          }
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: AnimatedContainer(
        width: width,
        duration: prefs.on(Option.animateFocus) ? prefs.timing(context, 180) : Duration.zero,
        curve: Curves.easeOutCubic,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          color: expanded ? colors.surfaceContainer : colors.surface,
          borderRadius: const BorderRadius.horizontal(right: Radius.circular(24)),
        ),
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          minWidth: width,
          maxWidth: width,
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (box.maxHeight - 16).clamp(0.0, double.infinity),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (accountFirst)
                      button(
                        destinationTitle(context, 3),
                        mainDestinations[3].$2,
                        () => _select(3),
                        index: 3,
                      )
                    else
                      const SizedBox(height: 56),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        button(context.l10n.search, Icons.search_rounded, _search, node: _tvSearch),
                        for (final i in order)
                          if (!accountFirst || i != 3)
                            button(
                              destinationTitle(context, i),
                              selected == i ? mainDestinations[i].$3 : mainDestinations[i].$2,
                              () => _select(i),
                              index: i,
                            ),
                        if (prefs.on(Option.tvHistory))
                          button(
                            context.l10n.history,
                            Icons.history_rounded,
                            () => openPage<void>(context, const LocalPage(LocalList.history)),
                          ),
                        if (prefs.on(Option.tvSaved))
                          button(
                            context.l10n.watchLater,
                            Icons.watch_later_outlined,
                            () => openPage<void>(context, const LocalPage(LocalList.saved)),
                          ),
                        if (prefs.on(Option.tvFavorites))
                          button(
                            context.l10n.favorites,
                            Icons.bookmark_border_rounded,
                            () => openPage<void>(context, const BrowsePage.favorites()),
                          ),
                        if (!kIsWeb && prefs.on(Option.tvDownloads))
                          button(
                            context.l10n.downloads,
                            Icons.download_outlined,
                            () => openPage<void>(context, const LocalPage(LocalList.offline)),
                          ),
                      ],
                    ),
                    button(
                      context.l10n.settings,
                      Icons.settings_outlined,
                      () => openPage<void>(context, const SettingsPage()),
                      node: _tvSettings,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final tv = prefs.tv;
    final width = MediaQuery.sizeOf(context).width;
    final pinned = tv && prefs.on(Option.tvRailLabels) && width >= 860;
    final rail =
        tv ||
        (width >= 680 && prefs.navigation == BarStyle.adaptive) ||
        (width >= 440 && prefs.navigation == BarStyle.rail);
    final order = prefs.order;
    if (!order.contains(selected)) {
      selected = prefs.initialDestination;
      _seen.add(selected);
      _distance = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _hidden.value = false;
        if (tv && ModalRoute.of(context)?.isCurrent == true) _sections[selected].requestFocus();
      });
    }
    _seen.retainAll(order);
    final hideSearch = !rail && selected == 0 && prefs.on(Option.hideSearchBar);
    final hideBottom = !rail && selected != 3 && prefs.on(Option.hideBottomBar);
    // The search toolbar belongs to Home, so it moves with the page.
    final showTools = !rail;
    final duration = prefs.on(Option.animateBars) ? prefs.timing(context, 210) : Duration.zero;
    Widget home(Widget page) => ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: _hidden,
            child: Builder(
              builder: (context) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(
                    padding: media.padding.copyWith(
                      bottom: media.padding.bottom + (showTools ? 52 : 0),
                    ),
                  ),
                  child: RepaintBoundary(child: page),
                );
              },
            ),
            builder: (context, hidden, child) => TweenAnimationBuilder<double>(
              duration: duration,
              tween: Tween(end: showTools && !(hideSearch && hidden) ? 52.0 : 0.0),
              curve: Curves.easeOutCubic,
              builder: (context, y, child) =>
                  Transform.translate(offset: Offset(0, y), child: child),
              child: child,
            ),
          ),
          if (showTools)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: _SlidingChrome(
                hidden: _hidden,
                enabled: hideSearch,
                top: true,
                duration: duration,
                child: _tools(vertical: false),
              ),
            ),
        ],
      ),
    );
    final content = NotificationListener<ScrollNotification>(
      onNotification: hideSearch || hideBottom ? _scroll : null,
      child: PageDeck(
        axis: rail ? Axis.vertical : Axis.horizontal,
        index: selected,
        order: order,
        children: [
          for (int i = 0; i < mainDestinations.length; i++)
            if (i == 0 && _seen.contains(i))
              home(_page(0, prefs, rail: rail))
            else if (_seen.contains(i))
              _page(i, prefs, rail: rail)
            else
              const SizedBox.shrink(),
        ],
      ),
    );
    final shell = Scaffold(
      extendBody: true,
      bottomNavigationBar: rail
          ? null
          : _SlidingChrome(
              hidden: _hidden,
              enabled: hideBottom,
              duration: duration,
              child: MainBottomBar(
                selected: selected,
                order: order,
                labels: prefs.bottomLabels,
                floating: prefs.navigation == BarStyle.floating,
                onSelect: _select,
              ),
            ),
      body: SafeArea(
        bottom: rail,
        child: tv
            ? Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: EdgeInsets.only(left: pinned ? _expandedRailWidth(context) : 80),
                    child: content,
                  ),
                  if (!pinned && _panel.hasFocus)
                    const IgnorePointer(child: ColoredBox(color: Colors.black26)),
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: _tvRail(prefs, order, pinned: pinned),
                  ),
                ],
              )
            : Row(
                children: [
                  if (rail) _wideRail(prefs, order) else const SizedBox.shrink(),
                  Expanded(child: content),
                ],
              ),
      ),
    );
    final backToHome = selected != 0 && order.contains(0);
    final hasLocalBack = ModalRoute.canPopOf(context) == true;
    return PopScope(
      canPop: hasLocalBack || !backToHome && (!tv || _panel.hasFocus),
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || hasLocalBack) return;
        if (backToHome) {
          _select(0);
        } else if (tv && !_panel.hasFocus) {
          _destinations[selected].requestFocus();
        }
      },
      child: tv
          ? Focus(
              canRequestFocus: false,
              onKeyEvent: (_, event) {
                if (event is KeyUpEvent) return KeyEventResult.ignored;
                if (event.logicalKey == LogicalKeyboardKey.browserSearch ||
                    event.logicalKey == LogicalKeyboardKey.keyS &&
                        FocusManager.instance.primaryFocus?.context
                                ?.findAncestorWidgetOfExactType<EditableText>() ==
                            null) {
                  if (event is KeyDownEvent) _search();
                  return KeyEventResult.handled;
                }
                if (event.logicalKey == LogicalKeyboardKey.escape ||
                    event.logicalKey == LogicalKeyboardKey.goBack) {
                  if (hasLocalBack) {
                    if (event is KeyDownEvent) Navigator.of(context).maybePop();
                    return KeyEventResult.handled;
                  }
                  if (backToHome) {
                    if (event is KeyDownEvent) _select(0);
                    return KeyEventResult.handled;
                  }
                  if (_panel.hasFocus) return KeyEventResult.ignored;
                  if (event is KeyDownEvent) _destinations[selected].requestFocus();
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: shell,
            )
          : MiniPlayerLayer(bottom: rail ? 16 : 88, child: shell),
    );
  }
}

class _SlidingChrome extends StatelessWidget {
  const _SlidingChrome({
    required this.hidden,
    required this.enabled,
    this.top = false,
    required this.duration,
    required this.child,
  });
  final ValueNotifier<bool> hidden;
  final bool enabled, top;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: hidden,
    child: RepaintBoundary(child: child),
    builder: (_, value, child) {
      final off = enabled && value;
      return ExcludeFocus(
        excluding: off,
        child: ExcludeSemantics(
          excluding: off,
          child: IgnorePointer(
            ignoring: off,
            child: AnimatedSlide(
              duration: duration,
              curve: Curves.easeOutCubic,
              offset: off ? Offset(0, top ? -1 : 1.08) : Offset.zero,
              child: child,
            ),
          ),
        ),
      );
    },
  );
}
