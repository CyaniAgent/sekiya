part of 'surface.dart';

extension _PlayerBars on _PlayerSurfaceState {
  Widget _panel({required bool top, required bool hidden, required Widget child}) {
    final duration = _preferences.timing(context, 180);
    return Align(
      alignment: top ? Alignment.topCenter : Alignment.bottomCenter,
      child: IgnorePointer(
        key: ValueKey('player-control-panel-${top ? 'top' : 'bottom'}'),
        ignoring: hidden,
        child: ExcludeFocus(
          excluding: hidden,
          child: ExcludeSemantics(
            excluding: hidden,
            child: AnimatedSlide(
              offset: hidden ? Offset(0, top ? -1.1 : 1.2) : Offset.zero,
              duration: duration,
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: hidden ? 0 : 1,
                duration: duration,
                curve: Curves.easeOut,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: top ? Alignment.topCenter : Alignment.bottomCenter,
                              end: top ? Alignment.bottomCenter : Alignment.topCenter,
                              colors: const [
                                Color(0xc9000000),
                                Color(0x73000000),
                                Colors.transparent,
                              ],
                              stops: const [0, .54, 1],
                            ),
                          ),
                        ),
                      ),
                    ),
                    SafeArea(top: top, bottom: !top, child: child),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(double width, bool large, bool short) {
    final p = _playback;
    final tv = _preferences.tv && large;
    final full = widget.full;
    final title = full || width >= 550;
    final video = p.ready && !p.live && !p.local && !p.audioOnly;
    final pip = context.read<SystemPlayback?>()?.supportsPip ?? false;
    final danmaku = _preferences.on(Option.danmaku);
    final item = p.item;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        large ? 15 : 6,
        large ? 8 : 3,
        large ? 15 : 6,
        short
            ? 5
            : large
            ? 28
            : 18,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              PlayerControlButton(
                label: context.l10n.back,
                onPressed: widget.onBack,
                iconSize: 21,
                child: const Icon(Icons.arrow_back_rounded),
              ),
              if (_preferences.on(Option.playerHomeButton) && (!full || large) && width >= 310)
                PlayerControlButton(
                  label: context.l10n.backHome,
                  onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                  iconSize: 21,
                  child: const Icon(Icons.home_outlined),
                ),
              Expanded(
                child: title
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          item?.title ?? '',
                          style: playerTimeStyle.copyWith(
                            fontSize: tv ? 22 : 16,
                            fontWeight: tv ? FontWeight.w600 : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              if (large && _visible && _preferences.on(Option.fullscreenClock))
                _Clock(battery: !_preferences.tv && width >= 680, tv: tv),
              if (video && item != null && full && width >= 280) ...[
                PlayerControlButton(
                  label: context.l10n.sendBullet,
                  onPressed: () => writeBullet(context, item),
                  iconSize: 20,
                  child: const Icon(Icons.chat_bubble_outline_rounded),
                ),
                PlayerControlButton(
                  label: danmaku ? context.l10n.hideBullets : context.l10n.enableBullets,
                  onPressed: () => _preferences.toggle(Option.danmaku, !danmaku),
                  iconSize: 21,
                  child: Icon(danmaku ? Icons.subtitles_rounded : Icons.subtitles_off_outlined),
                ),
              ],
              if (widget.onCollapse case final collapse?)
                PlayerControlButton(
                  label: context.l10n.collapseVideo,
                  iconSize: 23,
                  onPressed: collapse,
                  child: const Icon(Icons.keyboard_arrow_up_rounded),
                ),
              if (pip &&
                  p.ready &&
                  !p.audioOnly &&
                  width >= (full ? 520 : 300) &&
                  !p.controller!.value.size.isEmpty)
                PlayerControlButton(
                  key: const ValueKey('enter-pip'),
                  label: context.l10n.systemPip,
                  onPressed: () => enterSystemPip(context),
                  iconSize: 21,
                  child: const Icon(Icons.picture_in_picture_alt_rounded),
                ),
              if (_preferences.on(Option.playerBulletSettings) && video && width >= 325)
                PlayerControlButton(
                  label: context.l10n.bulletSettings,
                  onPressed: () => _options(PlayerMenu.danmaku),
                  iconSize: 20,
                  child: const Icon(Icons.tune_rounded),
                ),
              PlayerControlButton(
                key: const ValueKey('player-options'),
                label: context.l10n.playbackOptions,
                onPressed: _options,
                iconSize: 21,
                child: const Icon(Icons.more_vert_rounded),
              ),
            ],
          ),
          if (full &&
              video &&
              item != null &&
              !short &&
              width >= 290 &&
              _preferences.on(Option.fullscreenActions))
            FullscreenActions(item),
        ],
      ),
    );
  }

  Widget _sideButton({
    required bool large,
    required bool right,
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) => SafeArea(
    child: Align(
      alignment: right ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: large ? 22 : 12),
        child: Material(
          borderRadius: BorderRadius.circular(9),
          color: _locked ? const Color(0xe5313238) : Colors.black38,
          child: PlayerControlButton(
            label: label,
            onPressed: onPressed,
            iconSize: 20,
            child: Icon(icon),
          ),
        ),
      ),
    ),
  );

  Widget _resume(bool large) {
    final ended = _playback.controller?.value.isCompleted == true;
    return Center(
      child: IconButton.filled(
        tooltip: ended ? context.l10n.playAgain : context.l10n.resume,
        icon: Icon(ended ? Icons.replay_rounded : Icons.play_arrow_rounded),
        style: IconButton.styleFrom(
          shape: const CircleBorder(),
          backgroundColor: Colors.black54,
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white24),
        ),
        iconSize: large ? 48 : 38,
        onPressed: _toggle,
      ),
    );
  }

  Widget _progressHint(Color accent) => Positioned(
    left: 0,
    right: 0,
    bottom: 0,
    child: Listener(
      onPointerDown: (_) => _show(),
      child: SizedBox(
        height: 10,
        child: Align(
          alignment: Alignment.bottomCenter,
          child: Builder(
            builder: (context) {
              final (position, buffer) = _progress(context);
              final total = _playback.duration.inMilliseconds.clamp(1, 1 << 53);
              final played = (position.inMilliseconds / total).clamp(0.0, 1.0);
              return PlayerProgressHint(
                played: played,
                buffered: (buffer.inMilliseconds / total).clamp(played, 1.0),
                accent: accent,
              );
            },
          ),
        ),
      ),
    ),
  );

  (Duration, Duration) _progress(BuildContext context) =>
      context.select<Playback, (Duration, Duration)>(
        (p) => (p.position, p.controller?.value.buffered.lastOrNull?.end ?? Duration.zero),
      );

  Widget _footer(double width, bool large, bool short, bool timeline, Color accent) {
    final tv = _preferences.tv && large;
    final inset = tv
        ? 26.0
        : large
        ? 19.0
        : 6.0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        inset,
        short
            ? 2
            : large
            ? 36
            : 12,
        inset,
        tv
            ? 16
            : large
            ? 10
            : 2,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (tv && _preferences.on(Option.tvHints) && !short && width >= 680)
            _TvHints(
              focus: _focus,
              playing: _playback.playing,
              live: _playback.live,
              step: _preferences.value(Choice.seek),
            ),
          if (timeline)
            Builder(
              builder: (context) {
                final (position, buffer) = _progress(context);
                return PlayerTimeline(
                  key: const ValueKey('player-timeline-shell'),
                  duration: _playback.duration,
                  position: _seekPreview ?? position,
                  buffered: buffer,
                  accent: accent,
                  height: short
                      ? 24
                      : large
                      ? 32
                      : 34,
                  preview: _swipeStart == null ? _hoverPreview ?? _seekPreview : null,
                  engaged: _seeking || _hoverPreview != null || _timelineFocus.hasFocus,
                  hovering: _hoverPreview != null,
                  focusNode: _timelineFocus,
                  onHover: _timelineHover,
                  onExit: _timelineExit,
                  onSeekStart: _startSeek,
                  onSeekUpdate: _updateSeek,
                  onSeekEnd: _endSeek,
                  onSeekCancel: () => _endSeek(null),
                );
              },
            ),
          if (_preferences.tv)
            Focus(
              canRequestFocus: false,
              onKeyEvent: _moveAlongActions,
              child: _actions(width - inset * 2, large),
            )
          else
            _actions(width - inset * 2, large),
        ],
      ),
    );
  }

  KeyEventResult _moveAlongActions(FocusNode row, KeyEvent event) {
    final delta = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.arrowRight => 1,
      _ => 0,
    };
    if (delta == 0 || event is KeyUpEvent) return KeyEventResult.ignored;
    final buttons = row.traversalDescendants.toList()
      ..sort((a, b) => a.rect.center.dx.compareTo(b.rect.center.dx));
    final index = buttons.indexWhere((button) => button.hasPrimaryFocus);
    if (index < 0) return KeyEventResult.ignored;
    final next = index + delta;
    if (next >= 0 && next < buttons.length) buttons[next].requestFocus();
    return KeyEventResult.handled;
  }

  Widget _actions(double width, bool large) {
    final p = _playback;
    final tv = _preferences.tv && large;
    final ended = p.controller?.value.isCompleted == true && !p.live;
    final full = widget.full;
    final sources = p.details?.sources;
    final extensive = full || width >= 480;
    // Reserve both end buttons and a legible timecode before adding shortcuts.
    final timeWidth = p.live
        ? 70.0
        : p.duration.inHours > 0
        ? 128.0
        : 90.0;
    final button = tv ? 56.0 : 44.0;
    var space = width - 2 * button - timeWidth - (tv ? 56 : 0);
    bool reserve(double size) {
      if (space < size) return false;
      space -= size;
      return true;
    }

    final fitWidth = tv
        ? (_fit == PictureFit.cover ? 96.0 : 76.0)
        : _fit == PictureFit.cover
        ? 68.0
        : 50.0;
    final speedWidth = tv ? 76.0 : 56.0;
    final sourceWidth = tv ? 110.0 : 70.0;
    final switchAudio = p.canToggleListening && reserve(button);
    final speed = !p.live && reserve(speedWidth);
    final line = extensive && (sources?.length ?? 0) > 1 && reserve(sourceWidth);
    final fit = extensive && !p.audioOnly && reserve(fitWidth);
    Widget label(String title, String value, PlayerMenu menu, double max) => SizedBox(
      width: max,
      child: PlayerControlButton(
        label: title,
        onPressed: () => _options(menu),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: playerTimeStyle.copyWith(fontSize: tv ? 18 : 13),
              maxLines: 1,
            ),
          ),
        ),
      ),
    );
    return SizedBox(
      height: button,
      child: Row(
        children: [
          PlayerControlButton(
            label: p.playing
                ? context.l10n.pause
                : ended
                ? context.l10n.replay
                : context.l10n.play,
            focusNode: _playFocus,
            onPressed: _toggle,
            iconSize: 23,
            child: ended
                ? const Icon(Icons.replay_rounded)
                : TweenAnimationBuilder<double>(
                    tween: Tween(end: p.playing ? 1.0 : 0.0),
                    duration: _preferences.timing(context, 200),
                    builder: (_, t, _) => AnimatedIcon(
                      icon: AnimatedIcons.play_pause,
                      size: tv ? 32 : 22,
                      progress: AlwaysStoppedAnimation(t),
                    ),
                  ),
          ),
          SizedBox(width: tv ? 10 : 5),
          Expanded(
            child: p.live
                ? Row(
                    children: [
                      Icon(Icons.circle, size: 8, color: Color(0xffff6a84)),
                      SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          context.l10n.liveNow,
                          style: playerTimeStyle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  )
                : Builder(
                    builder: (context) {
                      final seconds = context.select<Playback, int>((p) => p.position.inSeconds);
                      return PlayerTimecode(
                        position: _seekPreview ?? Duration(seconds: seconds),
                        duration: p.duration,
                        large: large,
                        tv: tv,
                      );
                    },
                  ),
          ),
          if (switchAudio)
            PlayerControlButton(
              key: const ValueKey('player-toggle-audio'),
              label: p.audioOnly
                  ? context.l10n.backToVideo
                  : p.listenTarget != null
                  ? context.l10n.audioOnly
                  : context.l10n.listenToVideo,
              onPressed: p.loading
                  ? null
                  : () {
                      final hint = !p.audioOnly && p.listenTarget == null && !p.local;
                      unawaited(p.toggleListening());
                      _show(
                        hint ? (Icons.headphones_rounded, context.l10n.listenUsingVideo) : null,
                      );
                    },
              child: Icon(p.audioOnly ? Icons.ondemand_video_rounded : Icons.headphones_rounded),
            ),
          if (fit)
            label(context.l10n.aspectRatio, _fit.label(context), PlayerMenu.picture, fitWidth),
          if (speed)
            label(context.l10n.playbackSpeed, rateLabel(p.rate), PlayerMenu.speed, speedWidth),
          if (line)
            label(
              context.l10n.playbackSource,
              context.l10n.source(p.line),
              PlayerMenu.source,
              sourceWidth,
            ),
          PlayerControlButton(
            label: full ? context.l10n.exitFullscreen : context.l10n.fullscreen,
            onPressed: widget.onFull,
            iconSize: 25,
            child: Icon(full ? Icons.fullscreen_exit : Icons.fullscreen),
          ),
        ],
      ),
    );
  }
}

class _TvHints extends StatelessWidget {
  const _TvHints({
    required this.focus,
    required this.playing,
    required this.live,
    required this.step,
  });
  final FocusNode focus;
  final bool playing, live;
  final int step;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: focus,
    builder: (context, _) {
      final controls = focus.hasFocus && !focus.hasPrimaryFocus;
      final hints = controls
          ? [
              (context.l10n.directionPad, context.l10n.select),
              (context.l10n.ok, context.l10n.activate),
              (context.l10n.back, context.l10n.backToVideo),
            ]
          : [
              (context.l10n.ok, playing ? context.l10n.pause : context.l10n.play),
              if (!live) ('← →', context.l10n.skipSeconds(step)),
              ('↑', context.l10n.playbackOptions),
              ('↓', context.l10n.selectControls),
            ];
      return Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            children: [
              for (final (key, label) in hints) ...[
                const SizedBox(width: 14),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.black45,
                    border: Border.all(color: Colors.white60),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                    child: Text(key, style: playerTimeStyle.copyWith(fontSize: 15)),
                  ),
                ),
                const SizedBox(width: 8),
                Text(label, style: playerTimeStyle.copyWith(fontSize: 16)),
                const SizedBox(width: 14),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _Clock extends StatefulWidget {
  const _Clock({required this.battery, required this.tv});
  final bool battery, tv;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  late final Timer _clock;
  TimeOfDay _now = TimeOfDay.now();
  int? _level;

  Future<void> _readBattery() async {
    if (!widget.battery || kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final level = await const MethodChannel('dev.skono.sekiya/player')
          .invokeMethod<int>('battery');
      if (mounted && level != _level) setState(() => _level = level);
    } on Exception {
      // Screen-only devices may not expose a battery level.
    }
  }

  @override
  void didUpdateWidget(_Clock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.battery != oldWidget.battery) unawaited(_readBattery());
  }

  @override
  void initState() {
    super.initState();
    unawaited(_readBattery());
    _clock = Timer.periodic(const Duration(seconds: 10), (_) {
      final next = TimeOfDay.now();
      if (next != _now) {
        setState(() => _now = next);
        unawaited(_readBattery());
      }
    });
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          MaterialLocalizations.of(context).formatTimeOfDay(_now, alwaysUse24HourFormat: true),
          style: playerTimeStyle.copyWith(fontSize: widget.tv ? 18 : 13),
        ),
        if (widget.battery && _level != null) ...[
          const SizedBox(width: 8),
          Icon(
            _level! <= 15 ? Icons.battery_alert_rounded : Icons.battery_std_rounded,
            size: 16,
            color: _level! <= 15 ? const Color(0xffff9696) : Colors.white,
          ),
          Text('$_level%', style: playerTimeStyle),
        ],
      ],
    ),
  );
}
