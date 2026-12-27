part of 'preferences.dart';

/// Only these settings may be changed by a saved look. Do not persist account,
/// privacy, browsing or network settings in a look, even when loading old data.
enum LookGroup {
  appearance(
    [Option.dynamicColor, Option.expressiveColors, Option.black, Option.splitLine],
    [Choice.theme, Choice.seed, Choice.customSeed, Choice.font],
  ),
  navigation(
    [
      Option.hideSearchBar,
      Option.hideBottomBar,
      Option.railLabels,
      Option.animateFocus,
      Option.tvRailLabels,
      Option.tvHints,
      Option.tvHistory,
      Option.tvSaved,
      Option.tvFavorites,
      Option.tvDownloads,
      Option.showSearchAvatar,
      Option.showSearchMessages,
    ],
    [
      Choice.navigation,
      Choice.bottomLabels,
      Choice.startDestination,
      Choice.startTab,
      Choice.timelineTab,
      Choice.discoverTab,
      Choice.searchTab,
      Choice.favoriteTab,
      Choice.profileColumns,
      Choice.barThreshold,
      Choice.retapAction,
      Choice.memberSplit,
      Choice.messagesSplit,
      Choice.settingsSplit,
      Choice.watchSplit,
      Choice.liveSplit,
      Choice.imageSplit,
      Choice.postSplit,
      Choice.profileSplit,
      Choice.studioSplit,
      Choice.focusScale,
      Choice.density,
      Choice.tvColumns,
      Choice.tvInset,
    ],
    [
      'channels',
      'order',
      'profileShortcuts',
      'tabs.timeline',
      'tabs.explore',
      'tabs.search',
      'tabs.messages',
      'tabs.author',
      'tabs.studio',
      'tabs.collections',
    ],
  ),
  cards(
    [
      Option.showStats,
      Option.showViews,
      Option.showLikes,
      Option.showDate,
      Option.showDuration,
      Option.showQueueBadge,
      Option.homeList,
      Option.searchList,
      Option.oldestComments,
      Option.overlayStats,
      Option.showAuthor,
      Option.showProgress,
      Option.boldTitles,
    ],
    [
      Choice.cardRadius,
      Choice.cardRatio,
      Choice.titleLines,
      Choice.titleSize,
      Choice.postLines,
      Choice.postImages,
    ],
  ),
  messages([Option.chatTime, Option.chatCompact, Option.chatPinned], []),
  movement(
    [
      Option.heroVideo,
      Option.heroLive,
      Option.heroGallery,
      Option.heroMember,
      Option.heroSearch,
      Option.heroMini,
      Option.animateBars,
      Option.haptics,
      Option.predictiveBack,
    ],
    [Choice.motionStyle, Choice.motionSpeed, Choice.pageMotion, Choice.predictiveBackStyle],
  ),
  viewer([Option.galleryTools, Option.swipeClose], [Choice.zoomFactor]),
  player(
    [
      Option.playerHomeButton,
      Option.playerBulletSettings,
      Option.playerListenButton,
      Option.playerPipButton,
      Option.fullscreenClock,
      Option.fullscreenCapture,
      Option.fullscreenActions,
      Option.doubleTapSeek,
      Option.gestures,
      Option.doubleTap,
      Option.longPress,
      Option.foldPaused,
      Option.snapMini,
      Option.miniOnTap,
    ],
    [
      Choice.holdSpeed,
      Choice.hideDelay,
      Choice.fullscreenDirection,
      Choice.lockPosition,
      Choice.progressHint,
      Choice.miniWidth,
      Choice.miniCorner,
    ],
    ['fullscreenShortcuts'],
  ),
  bullets(
    [Option.merge, Option.colorBullets],
    [Choice.bulletArea, Choice.bulletSize, Choice.bulletOpacity, Choice.bulletFont],
  );

  const LookGroup(this.options, this.choices, [this.extra = const []]);
  final List<Option> options;
  final List<Choice> choices;
  final List<String> extra;
  Iterable<String> get keys => [
    ...options.map((o) => o.name),
    ...choices.map((c) => c.name),
    ...extra,
  ];
}

typedef Look = Map<String, Object?>;

extension Personalization on Preferences {
  static final _keys = LookGroup.values.expand((g) => g.keys).toSet();

  Map<String, Look> get savedLooks {
    final raw = _values['looks'];
    if (raw is! Map<String, Object?>) return {};
    return {
      for (final entry in raw.entries)
        if (entry.value case final Look look) entry.key: Map.unmodifiable(_legacy(look)),
    };
  }

  Look _legacy(Look look) {
    final data = Look.of(look);
    Preferences._migrateNavigation(data);
    return data;
  }

  Look snapshot() => {
    for (final key in _keys)
      if (_values.containsKey(key)) key: _values[key],
  };

  void applyLook(Look look, {LookGroup? group}) {
    final keys = group?.keys ?? _keys;
    for (final key in keys) {
      if (look.containsKey(key)) {
        _values[key] = look[key];
      } else {
        _values.remove(key);
      }
    }
    _persist();
  }
}
