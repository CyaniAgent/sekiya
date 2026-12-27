part of 'settings.dart';

List<Widget> _controls(BuildContext context, _Section section, {String query = ''}) {
  final prefs = context.watch<Preferences>();
  final system = context.watch<SystemPlayback?>();
  final c = Theme.of(context).colorScheme;
  final mpv =
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android => prefs.on(Option.useMpv),
        TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.macOS => true,
        _ => false,
      };
  Widget toggle(Option key, String name, [String? description]) => SwitchListTile(
    title: Text(name),
    secondary: key == Option.privateMode
        ? Icon(prefs.on(key) ? Icons.shield_rounded : Icons.shield_outlined)
        : null,
    subtitle: description == null ? null : Text(description),
    value: prefs.on(key),
    onChanged: (v) {
      prefs.toggle(key, v);
      prefs.feedback(TouchStrength.light);
    },
  );
  Widget choice(Choice key, String name, List<String> labels, {List<int>? keys}) {
    final values = keys ?? List.generate(labels.length, (i) => i);
    final current = switch (key) {
      Choice.titleLines => prefs.titleLines,
      Choice.startTab => Feed.home.indexOf(prefs.firstChannel),
      Choice.startDestination => prefs.startDestination,
      Choice.timelineTab => prefs.tabChoice(TabArea.timeline),
      Choice.discoverTab => prefs.tabChoice(TabArea.explore),
      Choice.favoriteTab => prefs.tabChoice(TabArea.collections),
      Choice.searchTab => prefs.tabChoice(TabArea.search),
      _ => prefs.value(key),
    };
    final active = values.indexOf(current);
    return ListTile(
      key: ValueKey(key),
      title: Text(name),
      subtitle: Text(active < 0 ? '${prefs.value(key)}' : labels[active]),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        context.touch(TouchStrength.light);
        final selected = await showDialog<int>(
          context: context,
          builder: (ctx) => SimpleDialog(
            title: Text(name),
            children: [
              for (final (i, label) in labels.indexed)
                ListTile(
                  title: Text(label),
                  autofocus: prefs.tv && i == active,
                  selected: i == active,
                  trailing: i == active ? const Icon(Icons.check) : null,
                  onTap: () => Navigator.pop(ctx, values[i]),
                ),
            ],
          ),
        );
        if (selected != null && context.mounted) {
          prefs.select(key, selected);
          prefs.feedback();
        }
      },
    );
  }

  Widget wordingTile() {
    final disabled = prefs.standardWords;
    return ListTile(
      key: const ValueKey('wording'),
      title: Text(context.l10n.memeGlossary),
      subtitle: Text(
        context.l10n.memeCount(glossary.where((w) => !disabled.contains(w.key)).length),
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: context.touchAction(
        () => openPage<void>(
          context,
          WordingPage(
            query:
                glossary.any(
                  (w) =>
                      w.meme.toLowerCase().contains(query) ||
                      w.standard.toLowerCase().contains(query),
                )
                ? query
                : '',
          ),
        ),
      ),
    );
  }

  Widget? group(String title, List<Widget> children) {
    if (children.isEmpty) return null;
    final label = query.isEmpty || title == section.title(context)
        ? title
        : '${section.title(context)} · $title';
    String canonical(String source) => source
        .toLowerCase()
        .replaceAll('冷藏', '收藏')
        .replaceAll('滚幕', '弹幕')
        .replaceAll('阴间', '深色')
        .replaceAll('阳间', '浅色')
        .replaceAll('oid', 'uid')
        .replaceAll('快捷键', '快捷入口');
    bool matches(String text) => canonical(text).contains(canonical(query));
    if (query.isNotEmpty && !matches(label)) {
      children = children.where((child) {
        final keywords = switch (child) {
          SwitchListTile(:final title, :final subtitle) => [
            title,
            subtitle,
          ].whereType<Text>().map((t) => t.data).join(' '),
          ListTile(key: const ValueKey(Choice.language)) => [
            context.l10n.language,
            '语言',
            'Language',
            for (final lang in AppLanguage.values) ?lang.nativeName,
          ].join(' '),
          ListTile(key: const ValueKey('first-setup')) =>
            '${context.l10n.firstSetup} OOBE 首次设置 欢迎 引导',
          ListTile(key: const ValueKey(Choice.messageBadge)) => [
            context.l10n.messageBadge,
            context.l10n.badgeDot,
            context.l10n.badgeNumber,
            context.l10n.notificationsUnread,
          ].join(' '),
          ListTile(key: const ValueKey('wording')) => [
            context.l10n.memeGlossary,
            '梗体中文对照表',
            for (final item in glossary) ...[item.standard, item.meme],
          ].join(' '),
          ListTile(key: const ValueKey(ShortcutArea.navigation)) => [
            context.l10n.navigationOrder,
            context.l10n.navigationHint,
            for (final id in prefs.defaultOrder) destinationTitle(context, id),
          ].join(' '),
          ListTile(key: const ValueKey(ShortcutArea.player)) => [
            context.l10n.fullscreenShortcuts,
            for (final action in FullscreenShortcut.values)
              if (action.available) action.label(context).title,
          ].join(' '),
          ListTile(key: const ValueKey(ShortcutArea.profile)) => [
            context.l10n.profileShortcuts,
            for (final item in ProfileShortcut.values)
              if (item.available) item.label(context).title,
          ].join(' '),
          ListTile(key: const ValueKey(Choice.theme)) => [
            context.l10n.themeMode,
            context.l10n.lightMode,
            context.l10n.darkMode,
          ].join(' '),
          ListTile(title: Text(:final data), :final subtitle) => [
            data,
            if (subtitle is Text) subtitle.data,
          ].join(' '),
          CustomColorTile() => context.l10n.colorKeywords,
          ClearSearchHistory() => context.l10n.clearSearchHistory,
          LiveAccountTile() => context.l10n.liveKeywords,
          SavedAccountSettings() => [
            context.l10n.switchAccount,
            context.l10n.addAccount,
            context.l10n.removeAccount,
            context.l10n.accountSwitchHelp,
          ].join(' '),
          _MainAccount() => [context.l10n.accountKeywords, context.l10n.editProfile].join(' '),
          _ => '',
        };
        return matches(keywords);
      }).toList();
      if (children.isEmpty) return null;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
            child: Text(
              label,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(color: c.primary),
            ),
          ),
          Material(
            color: c.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, child) in children.indexed) ...[
                  if (i > 0) Divider(height: 2, thickness: 2, color: c.surface),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  final fonts = [context.l10n.defaultFont, context.l10n.serif, context.l10n.monospace];
  final resetGroup = switch (section) {
    _Section.movement => LookGroup.movement,
    _Section.appearance => LookGroup.appearance,
    _Section.cards => LookGroup.cards,
    _Section.navigation => LookGroup.navigation,
    _Section.viewer => LookGroup.viewer,
    _ => null,
  };
  return <Widget?>[
    if (section == _Section.movement) ...[
      if (query.isEmpty) const MotionPreview(),
      group(context.l10n.motionPreferences, [
        choice(Choice.motionStyle, context.l10n.motionStyle, [
          context.l10n.heroTransitions,
          context.l10n.pageTransitions,
          context.l10n.reduceMotion,
        ]),
        if (prefs.value(Choice.motionStyle) != 2)
          choice(
            Choice.motionSpeed,
            context.l10n.motionSpeed,
            ['0.6×', '0.8×', '1×', '1.2×', '1.4×', '1.6×'],
            keys: [60, 80, 100, 120, 140, 160],
          ),
        if (prefs.value(Choice.motionStyle) != 2)
          choice(Choice.pageMotion, context.l10n.navigationMotion, [
            context.l10n.slide,
            context.l10n.fade,
            context.l10n.instant,
          ]),
        if (MediaQuery.disableAnimationsOf(context))
          ListTile(
            leading: Icon(Icons.motion_photos_off_outlined),
            title: Text(context.l10n.reducedMotion),
            subtitle: Text(context.l10n.motionDetails),
          ),
        if (!prefs.tv) ...[
          if (prefs.value(Choice.motionStyle) != 2)
            toggle(Option.animateBars, context.l10n.animateBars),
          toggle(Option.haptics, context.l10n.haptics, context.l10n.hapticsHelp),
          if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
            toggle(
              Option.predictiveBack,
              context.l10n.predictiveBack,
              context.l10n.predictiveBackHelp,
            ),
            if (prefs.on(Option.predictiveBack))
              choice(Choice.predictiveBackStyle, context.l10n.predictiveBackStyle, [
                context.l10n.predictiveBackShared,
                context.l10n.predictiveBackFullscreen,
              ]),
          ],
        ],
      ]),
      if (prefs.value(Choice.motionStyle) == 0)
        group(context.l10n.heroTransitions, [
          toggle(Option.heroVideo, context.l10n.videoCovers, context.l10n.heroVideoHelp),
          toggle(Option.heroLive, context.l10n.liveCovers),
          toggle(Option.heroGallery, context.l10n.imagesAndArt, context.l10n.galleryHelp),
          toggle(Option.heroMember, context.l10n.profilePhotos),
          if (!prefs.tv) ...[
            toggle(Option.heroSearch, context.l10n.homeSearch),
            if (prefs.back != ReturnMode.close)
              toggle(Option.heroMini, context.l10n.miniTransitions, context.l10n.miniBackHelp),
          ],
        ]),
    ],
    if (section == _Section.viewer) ...[
      group(context.l10n.imageCache, [
        if (!kIsWeb)
          toggle(
            Option.diskImageCache,
            context.l10n.diskImageCache,
            context.l10n.diskImageCacheHelp,
          ),
        choice(
          Choice.imageMemoryMb,
          context.l10n.imageMemoryLimit,
          ['50 MB', '100 MB', '200 MB', '400 MB'],
          keys: [50, 100, 200, 400],
        ),
      ]),
      group(context.l10n.fullscreenGallery, [
        toggle(Option.galleryTools, context.l10n.showToolbar, context.l10n.toolbarHelp),
        if (!prefs.tv) ...[
          toggle(Option.swipeClose, context.l10n.swipeClose, context.l10n.swipeCloseHelp),
          choice(
            Choice.zoomFactor,
            context.l10n.zoomFactor,
            ['1.5×', '2×', '2.5×', '3×', '4×', '5×'],
            keys: [150, 200, 250, 300, 400, 500],
          ),
        ],
      ]),
    ],
    if (section == _Section.appearance) ...[
      group(context.l10n.languageGroup, [
        choice(Choice.language, context.l10n.language, [
          for (final language in AppLanguage.values)
            language.nativeName ?? context.l10n.systemDefault,
        ]),
        wordingTile(),
        ListTile(
          key: const ValueKey('first-setup'),
          leading: const Icon(Icons.waving_hand_outlined),
          title: Text(context.l10n.firstSetup),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(() => openPage<void>(context, const WelcomePage())),
        ),
      ]),
      group(context.l10n.themeColors, [
        choice(Choice.theme, context.l10n.themeMode, [
          prefs.tv ? context.l10n.tvTheme : context.l10n.systemDefault,
          context.l10n.lightMode,
          context.l10n.darkMode,
        ]),
        toggle(Option.dynamicColor, context.l10n.dynamicColor, context.l10n.dynamicColorHelp),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final (i, color) in Preferences.colors.indexed)
                IconButton.filled(
                  tooltip: [
                    context.l10n.purple,
                    context.l10n.berry,
                    context.l10n.teal,
                    context.l10n.indigo,
                    context.l10n.amber,
                    context.l10n.moss,
                  ][i],
                  style: IconButton.styleFrom(
                    backgroundColor: color,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    context.touch();
                    prefs.setSeed(color, index: i);
                  },
                  icon: Icon(
                    prefs.value(Choice.customSeed) == -1 && prefs.value(Choice.seed) == i
                        ? Icons.check_rounded
                        : Icons.palette_outlined,
                  ),
                ),
            ],
          ),
        ),
        const CustomColorTile(),
        toggle(Option.expressiveColors, context.l10n.expressiveColors, context.l10n.expressiveHelp),
        toggle(Option.black, context.l10n.blackBackground),
        toggle(Option.splitLine, context.l10n.splitLine, context.l10n.splitLineHelp),
      ]),
      group(context.l10n.textOptions, [choice(Choice.font, context.l10n.interfaceFont, fonts)]),
      if (prefs.savedLooks.isNotEmpty)
        group(context.l10n.legacySettings, [
          ListTile(
            title: Text(context.l10n.restorePrevious),
            trailing: const Icon(Icons.restore_rounded),
            onTap: context.touchAction(() => restoreSavedPreferences(context)),
          ),
        ]),
    ],
    if (section == _Section.navigation) ...[
      if (!prefs.tv) ...[
        group(context.l10n.bars, [
          if (query.isEmpty) const BottomBarPreview(),
          choice(Choice.bottomLabels, context.l10n.bottomLabels, [
            context.l10n.alwaysShow,
            context.l10n.selectedOnly,
            context.l10n.alwaysHide,
          ]),
          choice(Choice.navigation, context.l10n.barStyle, [
            context.l10n.adaptive,
            context.l10n.bottom,
            context.l10n.floating,
            context.l10n.wideRail,
          ]),
          toggle(Option.railLabels, context.l10n.railLabels),
          toggle(Option.showSearchAvatar, context.l10n.showSearchAvatar),
          toggle(Option.showSearchMessages, context.l10n.showSearchMessages),
        ]),
        group(context.l10n.scrollGestures, [
          toggle(Option.hideBottomBar, context.l10n.hideBottomBar, context.l10n.hideBottomHelp),
          if (prefs.order.contains(0)) toggle(Option.hideSearchBar, context.l10n.hideSearch),
          choice(Choice.retapAction, context.l10n.retapAction, [
            context.l10n.retapOff,
            context.l10n.retapTop,
            context.l10n.retapRefresh,
          ]),
          if ((prefs.order.contains(0) && prefs.on(Option.hideSearchBar)) ||
              prefs.on(Option.hideBottomBar))
            choice(
              Choice.barThreshold,
              context.l10n.barDistance,
              [
                context.l10n.sensitiveScroll,
                context.l10n.normalScroll,
                context.l10n.slowScroll,
                context.l10n.longScroll,
              ],
              keys: [12, 28, 48, 80],
            ),
        ]),
      ],
      if (prefs.tv)
        group(context.l10n.tvNavigation, [
          choice(
            Choice.tvColumns,
            context.l10n.tvColumns,
            [for (int i = 2; i <= 8; i++) context.l10n.columns(i)],
            keys: [2, 3, 4, 5, 6, 7, 8],
          ),
          choice(
            Choice.tvInset,
            context.l10n.safeMargin,
            [
              context.l10n.none,
              context.l10n.smallMargin,
              context.l10n.mediumMargin,
              context.l10n.largeMargin,
            ],
            keys: [0, 2, 3, 5],
          ),
          toggle(Option.tvRailLabels, context.l10n.tvRailLabels, context.l10n.tvRailHelp),
          toggle(Option.tvHints, context.l10n.remoteTips, context.l10n.remoteTipsHelp),
          toggle(Option.tvHistory, context.l10n.tvHistory),
          toggle(Option.tvSaved, context.l10n.tvSaved),
          toggle(Option.tvFavorites, context.l10n.tvFavorites),
          if (!kIsWeb) toggle(Option.tvDownloads, context.l10n.tvDownloads),
          toggle(Option.animateFocus, context.l10n.animateFocus),
          if (prefs.on(Option.animateFocus))
            choice(
              Choice.focusScale,
              context.l10n.focusZoom,
              ['3%', '5%', '7%', '9%'],
              keys: [3, 5, 7, 9],
            ),
        ]),
      group(context.l10n.pageLayout, [
        ListTile(
          key: const ValueKey(ShortcutArea.navigation),
          title: Text(context.l10n.navigationOrder),
          trailing: const Icon(Icons.chevron_right),
          subtitle: Text(prefs.order.map((i) => destinationTitle(context, i)).join('  ·  ')),
          onTap: context.touchAction(
            () => openPage<void>(context, const ShortcutPage(ShortcutArea.navigation)),
          ),
        ),
        choice(
          Choice.startDestination,
          context.l10n.openDestination,
          [
            for (final id in prefs.order) destinationTitle(context, id),
            context.l10n.lastDestination,
          ],
          keys: [...prefs.order, Preferences.lastPage],
        ),
        if (prefs.order.contains(0))
          choice(
            Choice.startTab,
            context.l10n.homeStartTab,
            prefs.channels.map((f) => context.l10n.feed(f)).toList(),
            keys: prefs.channels.map(Feed.home.indexOf).toList(),
          ),
        if (prefs.order.contains(0))
          ListTile(
            title: Text(context.l10n.homeChannels),
            subtitle: Text(prefs.channels.map((f) => context.l10n.feed(f)).join(' · ')),
            trailing: const Icon(Icons.chevron_right),
            onTap: context.touchAction(() => openPage<void>(context, const ChannelEditor())),
          ),
        if (prefs.order.contains(1))
          choice(
            Choice.timelineTab,
            context.l10n.timelineStartTab,
            [context.l10n.smartTimeline, ...prefs.tabs(TabArea.timeline).map(context.l10n.feed)],
            keys: [-1, ...prefs.tabs(TabArea.timeline).map(Feed.timeline.indexOf)],
          ),
        if (prefs.order.contains(2))
          choice(
            Choice.discoverTab,
            context.l10n.discoverStartTab,
            prefs.tabs(TabArea.explore).map(context.l10n.feed).toList(),
            keys: prefs.tabs(TabArea.explore).map(Feed.explore.indexOf).toList(),
          ),
        if (!prefs.tv)
          choice(
            Choice.density,
            context.l10n.cardWidth,
            [
              context.l10n.denseWidth,
              context.l10n.narrowWidth,
              context.l10n.normalWidth,
              context.l10n.roomyWidth,
              context.l10n.largeWidth,
            ],
            keys: [160, 200, 240, 280, 360],
          ),
      ]),
      group(context.l10n.pageTabs, [
        for (final area in TabArea.values)
          ListTile(
            key: ValueKey(area),
            title: Text(area.title(context)),
            subtitle: Text(prefs.tabs(area).map(context.l10n.feed).join(' · ')),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: context.touchAction(() => openPage<void>(context, TabEditor(area))),
          ),
      ]),
    ],
    if (section == _Section.messages) ...[
      group(context.l10n.inbox, [
        choice(Choice.messageBadge, context.l10n.messageBadge, [
          context.l10n.alwaysHide,
          context.l10n.badgeDot,
          context.l10n.badgeNumber,
        ]),
        toggle(
          Option.messagePreview,
          context.l10n.showMessagePreview,
          context.l10n.messagePreviewHelp,
        ),
      ]),
      group(context.l10n.chatOptions, [
        toggle(Option.chatTime, context.l10n.chatTime),
        toggle(Option.chatPinned, context.l10n.chatPinned),
        toggle(Option.chatCompact, context.l10n.chatCompact),
        toggle(Option.chatEnter, context.l10n.chatEnter),
      ]),
    ],
    if (section == _Section.cards) ...[
      if (query.isEmpty) const CardPreview(),
      group(context.l10n.videoCards, [
        if (!prefs.tv) ...[
          toggle(Option.homeList, context.l10n.homeList, context.l10n.homeListHelp),
          toggle(Option.searchList, context.l10n.searchList, context.l10n.searchListHelp),
        ],
        choice(Choice.cardRatio, context.l10n.coverRatio, ['16:10', '16:9', '4:3']),
        choice(
          Choice.cardRadius,
          context.l10n.cornerRadius,
          [
            context.l10n.squareCorners,
            context.l10n.smallRadius,
            context.l10n.normalRadius,
            context.l10n.largeRadius,
            context.l10n.hugeRadius,
          ],
          keys: [0, 6, 14, 20, 28],
        ),
        choice(
          Choice.titleLines,
          context.l10n.titleLines,
          [context.l10n.oneLine, context.l10n.twoLines, context.l10n.threeLines],
          keys: [1, 2, 3],
        ),
        choice(
          Choice.titleSize,
          context.l10n.titleSize,
          [
            for (final size in [12, 14, 16, 18]) '${size + (prefs.tv ? 2 : 0)}',
          ],
          keys: [12, 14, 16, 18],
        ),
        if (!prefs.tv) toggle(Option.boldTitles, context.l10n.boldTitles),
        toggle(Option.showAuthor, context.l10n.showAuthor),
        toggle(Option.showProgress, context.l10n.showProgress),
        toggle(Option.preloadPage, context.l10n.preloadPage, context.l10n.preloadPageHelp),
        toggle(Option.showStats, context.l10n.showStats),
        toggle(Option.showQueueBadge, context.l10n.queueBadge),
        if (prefs.on(Option.showStats)) ...[
          toggle(Option.showViews, context.l10n.showViews),
          toggle(Option.showLikes, context.l10n.showLikes),
          toggle(Option.showDuration, context.l10n.showDuration),
          if (!prefs.tv && !prefs.on(Option.overlayStats))
            toggle(Option.showDate, context.l10n.showDate, context.l10n.showDateHelp),
        ],
        if (!prefs.tv && prefs.on(Option.showStats))
          toggle(Option.overlayStats, context.l10n.overlayStats, context.l10n.overlayHelp),
      ]),
      group(context.l10n.comments, [
        toggle(Option.oldestComments, context.l10n.oldestComments, context.l10n.commentOrderHelp),
      ]),
      group(context.l10n.postPreview, [
        choice(
          Choice.postLines,
          context.l10n.postLines,
          [
            for (final v in [2, 3, 5, 8, 12]) context.l10n.rows(v),
          ],
          keys: [2, 3, 5, 8, 12],
        ),
        choice(
          Choice.postImages,
          context.l10n.postImages,
          [
            for (final v in [1, 3, 4, 6, 9]) context.l10n.imageCount(v),
          ],
          keys: [1, 3, 4, 6, 9],
        ),
      ]),
    ],
    if (section == _Section.player) ...[
      group(context.l10n.playback, [
        toggle(Option.autoplay, context.l10n.autoplay, context.l10n.videoAutoplayHelp),
        toggle(Option.autoplayLive, context.l10n.liveAutoplay),
        if (SystemPlayback.android && system?.supportsPip == true)
          toggle(Option.autoPip, context.l10n.autoPip, context.l10n.autoPipHelp),
        if (SystemPlayback.supported)
          toggle(
            Option.backgroundAudio,
            context.l10n.backgroundAudio,
            system?.audioFailed == true
                ? context.l10n.backgroundAudioFailed
                : SystemPlayback.desktop
                ? context.l10n.desktopAudioHelp
                : context.l10n.backgroundAudioHelp,
          ),
        toggle(Option.resume, context.l10n.resumePlayback),
        if (!prefs.tv)
          toggle(Option.relatedTab, context.l10n.relatedTab, context.l10n.relatedTabHelp),
        if (prefs.tv)
          toggle(Option.tvFullscreen, context.l10n.tvFullscreen)
        else
          toggle(Option.foldPaused, context.l10n.collapsePaused, context.l10n.collapsePausedHelp),
      ]),
      if (!prefs.tv)
        group(context.l10n.miniPlayer, [
          choice(Choice.back, context.l10n.backFromVideo, [
            context.l10n.miniWhenPlaying,
            context.l10n.alwaysStop,
            context.l10n.alwaysMini,
          ]),
          if (prefs.back != ReturnMode.close) ...[
            choice(
              Choice.miniWidth,
              context.l10n.miniWidth,
              [
                context.l10n.widthSmall,
                context.l10n.widthNormal,
                context.l10n.widthLarge,
                context.l10n.widthHuge,
              ],
              keys: [40, 54, 65, 80],
            ),
            choice(Choice.miniCorner, context.l10n.miniCorner, [
              context.l10n.bottomRight,
              context.l10n.bottomLeft,
              context.l10n.topRight,
              context.l10n.topLeft,
            ]),
            toggle(Option.snapMini, context.l10n.snapMini),
            toggle(Option.miniOnTap, context.l10n.miniOnTap, context.l10n.miniTapHelp),
          ],
        ]),
      group(context.l10n.fullscreenControls, [
        if (query.isEmpty)
          PlayerControlsPreview(
            shortcuts: [
              if (prefs.on(Option.fullscreenActions))
                for (final item in prefs.fullscreenShortcuts)
                  if (item.available) item.label(context),
            ],
          ),
        toggle(Option.playerListenButton, context.l10n.listenToVideo),
        if (system?.supportsPip == true) toggle(Option.playerPipButton, context.l10n.systemPip),
        toggle(Option.playerHomeButton, context.l10n.backHome),
        toggle(Option.playerBulletSettings, context.l10n.bulletSettings),
        if (!prefs.tv &&
            !kIsWeb &&
            (defaultTargetPlatform == TargetPlatform.android ||
                defaultTargetPlatform == TargetPlatform.iOS))
          choice(Choice.fullscreenDirection, context.l10n.fullscreenDirection, [
            context.l10n.followVideo,
            context.l10n.systemDefault,
            context.l10n.landscape,
            context.l10n.portrait,
          ]),
        choice(
          Choice.hideDelay,
          context.l10n.autoHideControls,
          [
            context.l10n.stayVisible,
            context.l10n.twoSeconds,
            context.l10n.threeSeconds,
            context.l10n.fourSeconds,
            context.l10n.sixSeconds,
            context.l10n.tenSeconds,
            context.l10n.thirtySeconds,
          ],
          keys: [0, 2, 3, 4, 6, 10, 30],
        ),
        if (!prefs.tv) ...[
          choice(Choice.lockPosition, context.l10n.lockPosition, [
            context.l10n.left,
            context.l10n.right,
            context.l10n.hidden,
          ]),
          if (mpv)
            toggle(Option.fullscreenCapture, context.l10n.captureButton, context.l10n.captureHelp),
        ],
        toggle(
          Option.fullscreenActions,
          context.l10n.fullscreenActions,
          prefs.fullscreenShortcuts
              .where((e) => e.available)
              .map((e) => e.label(context).title)
              .join(' · '),
        ),
        if (prefs.on(Option.fullscreenActions))
          ListTile(
            key: const ValueKey(ShortcutArea.player),
            title: Text(context.l10n.fullscreenShortcuts),
            subtitle: Text(context.l10n.fullscreenShortcutHint),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: context.touchAction(
              () => openPage<void>(context, const ShortcutPage(ShortcutArea.player)),
            ),
          ),
        toggle(
          Option.fullscreenClock,
          context.l10n.fullscreenClock,
          !prefs.tv && defaultTargetPlatform == TargetPlatform.android
              ? context.l10n.batteryHelp
              : context.l10n.clockHelp,
        ),
        choice(Choice.progressHint, context.l10n.progressHint, [
          context.l10n.alwaysShow,
          context.l10n.inlineOnly,
          context.l10n.fullscreenOnly,
          context.l10n.hidden,
        ]),
      ]),
      group(context.l10n.engineOptions, [
        toggle(Option.recoverVideo, context.l10n.autoResume, context.l10n.autoResumeHelp),
        toggle(Option.autoReconnect, context.l10n.reconnect),
        choice(
          Choice.speed,
          context.l10n.defaultSpeed,
          ['0.5×', '0.75×', '1×', '1.25×', '1.5×', '1.75×', '2×', '2.5×', '3×'],
          keys: [50, 75, 100, 125, 150, 175, 200, 250, 300],
        ),
        choice(
          Choice.seek,
          context.l10n.seekStep,
          [
            context.l10n.fiveSeconds,
            context.l10n.tenSeconds,
            context.l10n.fifteenSeconds,
            context.l10n.thirtySeconds,
            context.l10n.sixtySeconds,
          ],
          keys: [5, 10, 15, 30, 60],
        ),
      ]),
      if (!prefs.tv)
        group(context.l10n.gestures, [
          toggle(Option.gestures, context.l10n.gestureHelp),
          toggle(Option.doubleTap, context.l10n.doubleTap),
          if (prefs.on(Option.doubleTap))
            toggle(Option.doubleTapSeek, context.l10n.doubleTapSeek, context.l10n.centerTap),
          toggle(Option.longPress, context.l10n.holdSpeed),
          if (prefs.on(Option.longPress))
            choice(
              Choice.holdSpeed,
              context.l10n.holdRate,
              ['1.25×', '1.5×', '2×', '2.5×', '3×', '4×'],
              keys: [125, 150, 200, 250, 300, 400],
            ),
        ]),
    ],
    if (section == _Section.advanced) ...[
      group(context.l10n.engineOptions, [
        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          toggle(Option.useMpv, context.l10n.useMpv, context.l10n.mpvHelp),
        if (mpv) ...[
          toggle(Option.videoBuffer, context.l10n.preload, context.l10n.preloadHelp),
          if (query.isEmpty)
            ListTile(
              leading: const Icon(Icons.info_outline_rounded),
              title: Text(context.l10n.mpvParameters),
              subtitle: Text(context.l10n.mpvParametersHelp),
            ),
          choice(
            Choice.mpvVodBuffer,
            context.l10n.mpvVodBuffer,
            ['16 MiB', '32 MiB', '48 MiB', '64 MiB', '96 MiB'],
            keys: [16, 32, 48, 64, 96],
          ),
          choice(
            Choice.mpvLiveBuffer,
            context.l10n.mpvLiveBuffer,
            ['8 MiB', '16 MiB', '24 MiB', '32 MiB', '48 MiB'],
            keys: [8, 16, 24, 32, 48],
          ),
          choice(
            Choice.mpvNetworkTimeout,
            context.l10n.mpvNetworkTimeout,
            ['5 s', '8 s', '12 s', '20 s', '30 s'],
            keys: [5, 8, 12, 20, 30],
          ),
        ],
      ]),
      group(context.l10n.advancedSettings, [
        ListTile(
          leading: const Icon(Icons.bug_report_outlined),
          title: Text(context.l10n.errorLog),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(() => openPage<void>(context, const ErrorLogPage())),
        ),
        ListTile(
          leading: Icon(Icons.restart_alt_rounded, color: c.error),
          title: Text(context.l10n.resetSettings),
          subtitle: Text(context.l10n.resetNotice),
          onTap: () async {
            context.touch(TouchStrength.light);
            if (await confirm(
                  context,
                  context.l10n.resetQuestion,
                  context.l10n.restore,
                  body: context.l10n.resetNotice,
                ) &&
                context.mounted) {
              prefs.reset();
            }
          },
        ),
      ]),
    ],
    if (section == _Section.bullets) ...[
      group(context.l10n.bulletFilters, [
        toggle(Option.danmaku, context.l10n.showBullets),
        toggle(Option.merge, context.l10n.mergeBullets),
        toggle(Option.colorBullets, context.l10n.coloredBullets),
        choice(
          Choice.bulletArea,
          context.l10n.bulletArea,
          [
            context.l10n.quarter,
            context.l10n.half,
            context.l10n.threeQuarters,
            context.l10n.fullscreen,
          ],
          keys: [25, 50, 75, 100],
        ),
        choice(
          Choice.bulletOpacity,
          context.l10n.opacity,
          ['30%', '50%', '70%', '90%', '100%'],
          keys: [30, 50, 70, 90, 100],
        ),
        choice(
          Choice.bulletSize,
          context.l10n.bulletSize,
          [context.l10n.small, context.l10n.standard, context.l10n.large, context.l10n.extraLarge],
          keys: [14, 18, 24, 30],
        ),
        choice(Choice.bulletFont, context.l10n.bulletFont, fonts),
      ]),
      group(context.l10n.contentFilters, [
        ListTile(
          title: Text(context.l10n.blockedWords),
          subtitle: Text(
            prefs.filter.isEmpty ? context.l10n.wordsHelp : prefs.filter,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () async {
            context.touch(TouchStrength.light);
            final text = await inputText(context, context.l10n.wordsPrompt, initial: prefs.filter);
            if (text != null && context.mounted) prefs.setFilter(text);
          },
        ),
      ]),
    ],
    if (section == _Section.account) ...[
      group('OTTOhub', [const _MainAccount(), const SavedAccountSettings()]),
      group(context.l10n.liveAccount, [
        const LiveAccountTile(),
        if (context.watch<Accounts>().canSwitchLive)
          ListTile(
            leading: const Icon(Icons.switch_account_outlined),
            title: Text(context.l10n.switchAccount),
            subtitle: const Text('otoo.live'),
            onTap: context.touchAction(() => showAccountSwitcher(context, site: Site.live)),
          ),
        toggle(
          Option.signInLiveTogether,
          context.l10n.signInLiveTogether,
          context.l10n.signInLiveTogetherHelp,
        ),
        toggle(
          Option.followLiveAccount,
          context.l10n.followLiveAccount,
          context.l10n.followLiveAccountHelp,
        ),
        toggle(Option.autoLive, context.l10n.autoLive, context.l10n.autoLiveHelp),
      ]),
    ],
    if (section == _Section.privacy) ...[
      group(context.l10n.videoFilters, [
        ListTile(
          title: Text(context.l10n.siteBlocks),
          subtitle: Text(context.l10n.siteBlocksHelp),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () async {
            context.touch(TouchStrength.light);
            if (await signIn(context) && context.mounted) {
              await openPage<void>(context, const SiteBlocksPage());
            }
          },
        ),
        ListTile(
          title: Text(context.l10n.videoRules),
          subtitle: Text(context.l10n.localRules(context.watch<Shelf>().rules.count)),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(() => openPage<void>(context, const VideoRulesPage())),
        ),
      ]),
      group(context.l10n.privacyProtection, [
        ListTile(
          title: Text(context.l10n.privacyCenter),
          subtitle: Text(context.l10n.privacyEntryHint),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(() => openPage<void>(context, const PrivacyCenter())),
        ),
        toggle(Option.privateMode, context.l10n.privateMode, context.l10n.privateModeHelp),
        toggle(Option.blockSensitive, context.l10n.sensitiveFilter),
        toggle(Option.hideSensitivePosts, context.l10n.hideSensitivePosts),
      ]),
      group(context.l10n.profileTitle, [
        ListTile(
          key: const ValueKey(ShortcutArea.profile),
          title: Text(context.l10n.profileShortcuts),
          subtitle: Text(
            prefs.profileShortcuts.isEmpty
                ? context.l10n.hidden
                : prefs.profileShortcuts
                      .where((e) => e.available)
                      .map((e) => e.label(context).title)
                      .join(' · '),
          ),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(
            () => openPage<void>(context, const ShortcutPage(ShortcutArea.profile)),
          ),
        ),
        if (prefs.profileShortcuts.length > 2)
          choice(
            Choice.profileColumns,
            context.l10n.profileColumns,
            [for (int n = 2; n <= 5; n++) context.l10n.columns(n)],
            keys: [2, 3, 4, 5],
          ),
        choice(
          Choice.favoriteTab,
          context.l10n.favoriteStartTab,
          prefs.tabs(TabArea.collections).map(context.l10n.feed).toList(),
          keys: prefs.tabs(TabArea.collections).map(Feed.collections.indexOf).toList(),
        ),
        toggle(Option.showThemeShortcut, context.l10n.themeShortcut),
        choice(
          Choice.previewLimit,
          context.l10n.previewLimit,
          [
            for (final n in [1, 3, 5, 10, 15, 20]) context.l10n.previewAmount(n),
          ],
          keys: [1, 3, 5, 10, 15, 20],
        ),
        toggle(Option.showHistoryPreview, context.l10n.showRecent, context.l10n.recentHelp),
        toggle(Option.showSavedPreview, context.l10n.showQueue, context.l10n.queueHelp),
        toggle(
          Option.showFavorites,
          context.l10n.showFavoritesPreview,
          context.l10n.favoritesPreviewHelp,
        ),
        if (!prefs.profileShortcuts.contains(ProfileShortcut.studio))
          toggle(Option.showStudio, context.l10n.showStudio),
      ]),
    ],
    if (section == _Section.search) ...[
      group(context.l10n.searchScope, [
        choice(
          Choice.searchTab,
          context.l10n.defaultSearchTab,
          prefs.tabs(TabArea.search).map(context.l10n.feed).toList(),
          keys: prefs.tabs(TabArea.search).map(Feed.search.indexOf).toList(),
        ),
        if (!prefs.tv) toggle(Option.searchFocus, context.l10n.focusSearch),
      ]),
      group(context.l10n.searchRecords, [
        toggle(
          Option.showSearchHistory,
          context.l10n.displaySearchHistory,
          context.l10n.displaySearchHistoryHelp,
        ),
        toggle(Option.recordSearch, context.l10n.recordSearch, context.l10n.recordSearchHelp),
        const ClearSearchHistory(),
      ]),
      group(context.l10n.searchDiscovery, [
        toggle(Option.artTags, context.l10n.popularArtTags, context.l10n.artTagsHelp),
      ]),
    ],
    if (query.isEmpty && resetGroup != null)
      Center(
        child: TextButton.icon(
          onPressed: () => applyStyle(
            context,
            {},
            group: resetGroup,
            label: context.l10n.restored(section.title(context)),
          ),
          icon: const Icon(Icons.restore_rounded),
          label: Text(context.l10n.resetPage),
        ),
      ),
  ].whereType<Widget>().toList();
}
