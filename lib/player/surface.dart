import 'dart:async';
import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../data/accounts.dart' show ReportKind;
import '../domain/content.dart';
import '../ui/composer.dart';
import '../ui/motion.dart';
import '../ui/settings.dart';
import '../ui/community.dart';
import 'actions.dart';
import 'capture.dart';
import 'engine.dart';
import 'options.dart';
import 'picture.dart';
import 'controls.dart';
import 'playback.dart';
import 'pip_layer.dart';
import 'system_playback.dart';
import 'volume_slide.dart';

part 'bars.dart';
part 'gestures.dart';

class PlayerSurface extends StatefulWidget {
  const PlayerSurface({
    required this.full,
    required this.onFull,
    required this.onBack,
    this.onCollapse,
    super.key,
  });
  final bool full;
  final VoidCallback onFull, onBack;
  final VoidCallback? onCollapse;

  @override
  State<PlayerSurface> createState() => _PlayerSurfaceState();
}

class _PlayerSurfaceState extends State<PlayerSurface> {
  Timer? _timer;
  Timer? _hintTimer;
  late final Preferences _preferences;
  late final Playback _playback;
  bool _visible = true, _seeking = false, _menuOpen = false, _capturing = false;
  bool _pointerOnTimeline = false, _awaitTimelineReentry = false;
  bool _wasPlaying = false, _locked = false, _holding = false;
  PictureFit _fit = PictureFit.contain;
  late int _hideDelay;
  String? _itemKey;
  VolumeSlide? _volumeDrag;
  Duration? _seekPreview, _hoverPreview;
  Duration? _swipeStart;
  double _tapFraction = .5;
  bool _mouseDoubleTap = false, _revealedOnDown = false;
  (IconData, String)? _hint;
  final _focus = FocusNode(debugLabel: '播放器');
  final _playFocus = FocusNode(debugLabel: '播放 / 暂停');
  final _timelineFocus = FocusNode(debugLabel: '播放进度');

  @override
  void initState() {
    super.initState();
    _preferences = context.read<Preferences>();
    _playback = context.read<Playback>();
    _hideDelay = _preferences.value(Choice.hideDelay);
    _wasPlaying = _playback.playing;
    _itemKey = _playback.item?.key;
    _preferences.addListener(_onPreferencesChanged);
    _playback.addListener(_onPlaybackChanged);
    _focus.addListener(_hideLater);
    _timelineFocus.addListener(_onTimelineFocusChanged);
    _hideLater();
  }

  @override
  void didUpdateWidget(PlayerSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.full == widget.full) return;
    _locked = false;
    _visible = true;
    _resetGestures();
    _hideLater();
    // The old parent detaches its focus subtree during a fullscreen move.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_menuOpen && ModalRoute.isCurrentOf(context) == true) {
        _focus.requestFocus();
      }
    });
  }

  void _resetGestures() {
    _hintTimer?.cancel();
    if (_holding) {
      // Fullscreen moves can detach the recognizer before its release event.
      // Wait until the subtree is attached before publishing a speed change.
      final engine = _playback.controller;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_playback.controller == engine && !_holding) unawaited(_playback.holdSpeed(false));
      });
    }
    _seeking = _holding = false;
    _pointerOnTimeline = _awaitTimelineReentry = false;
    _volumeDrag = null;
    _seekPreview = _hoverPreview = _swipeStart = null;
    _hint = null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _hintTimer?.cancel();
    _preferences.removeListener(_onPreferencesChanged);
    _playback.removeListener(_onPlaybackChanged);
    _focus.dispose();
    _playFocus.dispose();
    _timelineFocus.dispose();
    super.dispose();
  }

  bool get _controlFocused => _focus.hasFocus && !_focus.hasPrimaryFocus;
  bool get _interacting =>
      _seeking ||
      _hoverPreview != null ||
      _holding ||
      _capturing ||
      _menuOpen ||
      (_preferences.tv && _controlFocused);

  void _onPreferencesChanged() {
    if (_holding && !_preferences.on(Option.longPress)) _hold(false);
    if (_seeking && _swipeStart != null && !_preferences.on(Option.gestures)) _endSeek(null);
    final nextDelay = _preferences.value(Choice.hideDelay);
    if (_hideDelay == nextDelay) return;
    _hideDelay = nextDelay;
    if (nextDelay == 0) _show();
    _hideLater();
  }

  void _onPlaybackChanged() {
    if (!mounted) return;
    final playing = _playback.playing;
    final itemKey = _playback.item?.key;
    if (_itemKey != itemKey || !_playback.ready && (_holding || _seeking || _locked)) {
      if (_itemKey != itemKey) _fit = PictureFit.contain;
      _itemKey = itemKey;
      _wasPlaying = playing;
      setState(() {
        _visible = true;
        _locked = false;
        _resetGestures();
      });
      _hideLater();
      return;
    }
    if (_wasPlaying == playing) return;
    _wasPlaying = playing;
    if (playing) {
      _hideLater();
    } else {
      _show();
    }
  }

  void _onTimelineFocusChanged() {
    if (mounted) setState(() {});
  }

  void _leaveControls() {
    _focus.requestFocus();
    _show();
  }

  bool get _canHide =>
      _visible && _hideDelay != 0 && _playback.playing && !_playback.audioOnly && !_interacting;

  void _hideLater() {
    _timer?.cancel();
    if (!_canHide) return;
    _timer = Timer(Duration(seconds: _hideDelay), _hideNow);
  }

  void _show([(IconData, String)? text]) {
    if (!_visible || _hint != text) {
      setState(() {
        _visible = true;
        _hint = text;
      });
    }
    _hintTimer?.cancel();
    if (text != null) {
      _hintTimer = Timer(const Duration(milliseconds: 1100), () {
        if (mounted && _hint == text) setState(() => _hint = null);
      });
    }
    _hideLater();
  }

  void _pointerHover(PointerDeviceKind kind) {
    if (!isPlayerHoverPointer(kind)) return;
    if (_visible) {
      _hideLater();
    } else {
      _show();
    }
  }

  void _pointerEnter(PointerDeviceKind kind) {
    if (isPlayerHoverPointer(kind)) _show();
  }

  void _pointerExit(PointerDeviceKind kind) {
    if (!isPlayerHoverPointer(kind)) return;
    _timelineExit();
    _hideNow();
  }

  void _hideNow() {
    _hideLater();
    if (!mounted || !_canHide) return;
    _timer?.cancel();
    setState(() {
      _visible = false;
      // Hidden controls no longer receive MouseRegion exits. Drop the stale
      // timeline hover gate so a later reveal can start a fresh preview.
      _pointerOnTimeline = _awaitTimelineReentry = false;
    });
  }

  void _timelineHover(Duration next) {
    if (!_visible) return;
    _pointerOnTimeline = true;
    if (_seeking || _menuOpen || _awaitTimelineReentry) return;
    if (_hoverPreview == next) return;
    _timer?.cancel();
    setState(() => _hoverPreview = next);
  }

  void _timelineExit() {
    _pointerOnTimeline = _awaitTimelineReentry = false;
    if (_hoverPreview != null) setState(() => _hoverPreview = null);
    _hideLater();
  }

  void _startSeek(Duration position) {
    _timer?.cancel();
    setState(() {
      _visible = true;
      _hint = null;
      _seeking = true;
      _hoverPreview = null;
      _seekPreview = position;
    });
  }

  void _updateSeek(Duration position) {
    if (_seeking && _seekPreview != position) setState(() => _seekPreview = position);
  }

  void _endSeek(Duration? position) {
    if (!_seeking) return;
    if (position != null) unawaited(_playback.seek(position));
    // The next hover preview must come from a fresh entry, not the just-used drag target.
    _awaitTimelineReentry = _pointerOnTimeline;
    setState(() {
      _seeking = false;
      _seekPreview = _hoverPreview = _swipeStart = null;
    });
    _show();
  }

  void _toggleLock() {
    _focus.requestFocus();
    setState(() {
      _locked = !_locked;
      _visible = true;
      _resetGestures();
    });
    _hideLater();
  }

  Future<void> _capture() async {
    final engine = _playback.controller;
    if (_capturing || engine is! MpvEngine || _locked) return;
    _capturing = true;
    _hideLater();
    try {
      final frame = await engine.captureFrame();
      if (!mounted || engine != _playback.controller || !widget.full) return;
      if (frame == null || frame.isEmpty) {
        _show((Icons.broken_image_outlined, context.l10n.captureUnavailable));
      } else if (await saveVideoFrame(frame) && mounted) {
        _show((Icons.check_rounded, context.l10n.captureSaved));
      }
    } catch (_) {
      if (mounted) _show((Icons.error_outline_rounded, context.l10n.captureFailed));
    } finally {
      _capturing = false;
      if (mounted) _hideLater();
    }
  }

  Future<void> _options([PlayerMenu menu = PlayerMenu.options]) async {
    if (_menuOpen || _locked) return;
    if (_holding) _hold(false);
    _menuOpen = true;
    _show();
    final item = _itemKey;
    try {
      final action = await showPlayerMenu(
        context,
        menu,
        fit: _fit,
        onFit: (fit) {
          if (mounted && item == _itemKey) setState(() => _fit = fit);
        },
      );
      if (!mounted || item != _itemKey) return;
      if (action == PlayerMenuAction.settings) {
        await openPlaybackSettings(context);
        return;
      }
      final entry = _playback.item;
      if (action == PlayerMenuAction.report && entry != null) {
        await reportContent(context, ReportKind.video, entry.id);
      }
    } finally {
      _menuOpen = false;
      if (mounted) {
        _focus.requestFocus();
        _show();
      }
    }
  }

  void _toggle() {
    unawaited(_playback.toggle());
    _show();
  }

  void _skip(int direction) {
    final forward = direction > 0;
    unawaited(_playback.skip(direction));
    _show((
      forward ? Icons.fast_forward_rounded : Icons.fast_rewind_rounded,
      forward
          ? context.l10n.skipAhead(_preferences.value(Choice.seek))
          : context.l10n.skipBack(_preferences.value(Choice.seek)),
    ));
  }

  void _hold(bool active) {
    if (_holding == active) return;
    if (active) _preferences.feedback();
    setState(() => _holding = active);
    unawaited(_playback.holdSpeed(active));
    _show();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent || _menuOpen) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final primary = _focus.hasPrimaryFocus;
    final tv = _preferences.tv;
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) {
      if (event is KeyDownEvent) {
        if (_locked) {
          _toggleLock();
        } else if (tv && _controlFocused) {
          _leaveControls();
        } else {
          widget.onBack();
        }
      }
    } else if (_locked) {
      _show();
      if (primary &&
          event is KeyDownEvent &&
          (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.select)) {
        _toggleLock();
      } else {
        return primary ? KeyEventResult.handled : KeyEventResult.ignored;
      }
    } else if (tv &&
        (key == LogicalKeyboardKey.mediaPlay || key == LogicalKeyboardKey.mediaPause)) {
      if (event is KeyDownEvent &&
          _playback.ready &&
          _playback.playing != (key == LogicalKeyboardKey.mediaPlay)) {
        _toggle();
      }
    } else if (tv &&
        (key == LogicalKeyboardKey.mediaFastForward ||
            key == LogicalKeyboardKey.mediaRewind ||
            key == LogicalKeyboardKey.mediaSkipForward ||
            key == LogicalKeyboardKey.mediaSkipBackward)) {
      if (!_playback.live && _playback.ready) {
        _skip(
          key == LogicalKeyboardKey.mediaFastForward || key == LogicalKeyboardKey.mediaSkipForward
              ? 1
              : -1,
        );
      }
    } else if (key == LogicalKeyboardKey.arrowLeft || key == LogicalKeyboardKey.arrowRight) {
      if (_playback.live || !primary || !_playback.ready) return KeyEventResult.ignored;
      _skip(key == LogicalKeyboardKey.arrowRight ? 1 : -1);
    } else if (key == LogicalKeyboardKey.keyF || key == LogicalKeyboardKey.f11) {
      if (event is KeyDownEvent) widget.onFull();
    } else if (key == LogicalKeyboardKey.keyM && !_preferences.tv && _playback.ready) {
      if (event is KeyDownEvent) unawaited(_playback.toggleMute());
      _show();
    } else if ((key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.keyM) && primary ||
        key == LogicalKeyboardKey.contextMenu) {
      if (event is KeyDownEvent) unawaited(_options());
    } else if (key == LogicalKeyboardKey.arrowDown && primary) {
      _show();
      if (_preferences.tv && _playback.ready) {
        if (_playFocus.canRequestFocus && _playFocus.context != null) {
          _playFocus.requestFocus();
        } else {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _visible && _focus.hasPrimaryFocus) _playFocus.requestFocus();
          });
        }
      } else {
        return KeyEventResult.ignored;
      }
    } else if (key == LogicalKeyboardKey.mediaPlayPause ||
        primary &&
            (key == LogicalKeyboardKey.space ||
                key == LogicalKeyboardKey.enter ||
                key == LogicalKeyboardKey.select)) {
      if (event is KeyDownEvent) {
        if (_playback.error != null && _playback.item != null) {
          unawaited(_playback.start(_playback.item!, refresh: true));
        } else {
          _toggle();
        }
      }
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final p = _playback;
    final prefs = context.watch<Preferences>();
    context.select<SystemPlayback?, bool>((s) => s?.supportsPip ?? false);
    // Progress ticks only invalidate the timeline, timecode and active danmaku.
    context.select<Playback, Record>(
      (p) => (
        p.item,
        p.details,
        p.line,
        p.audioOnly,
        p.ready,
        p.loading,
        p.waitingForMedia,
        p.firstFrameReady,
        p.playing,
        p.rate,
        p.error,
        p.duration,
        p.controller?.value.isCompleted,
        p.controller?.value.volume,
        p.controller?.value.size,
      ),
    );
    final colors = Theme.of(context).colorScheme;
    final accent = colors.brightness == Brightness.dark ? colors.primary : colors.inversePrimary;
    final show = _visible || !p.playing || p.audioOnly;
    final hidden = !show || _locked;
    final surface = Focus(
      focusNode: _focus,
      // Enter the video explicitly. Its full-screen rect would otherwise win
      // directional traversal between buttons in the overlay.
      skipTraversal: prefs.tv,
      autofocus: true,
      onKeyEvent: _key,
      child: Material(
        color: Colors.black,
        clipBehavior: Clip.hardEdge,
        child: IconTheme(
          data: const IconThemeData(
            color: Colors.white,
            shadows: [Shadow(color: Colors.black45, blurRadius: 5)],
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final safe = MediaQuery.paddingOf(context);
              final width = box.maxWidth - safe.horizontal;
              final height = box.maxHeight - safe.vertical;
              final wide = width >= 600;
              final large = wide && widget.full && height >= 285;
              final short = height < (widget.full ? 260 : 200);
              final timeline = !p.live && p.duration > Duration.zero && height >= 125;
              final progress = switch (prefs.value(Choice.progressHint)) {
                1 => !widget.full,
                2 => widget.full,
                3 => false,
                _ => true,
              };
              final lock = prefs.value(Choice.lockPosition);
              final sides = widget.full && !prefs.tv && p.ready && show;
              return FocusTraversalGroup(
                child: MouseRegion(
                  cursor: widget.full && !show ? SystemMouseCursors.none : MouseCursor.defer,
                  onEnter: (event) => _pointerEnter(event.kind),
                  onHover: (event) => _pointerHover(event.kind),
                  onExit: (event) => _pointerExit(event.kind),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _gestures(box.biggest),
                      if (p.error != null || p.loading || p.waitingForMedia)
                        const PlayerStatus()
                      else if (p.ready &&
                          !hidden &&
                          !p.playing &&
                          !p.live &&
                          height >= 200 &&
                          !_seeking &&
                          _hint == null)
                        _resume(large),
                      _panel(top: true, hidden: hidden, child: _header(width, large, short)),
                      if (p.ready)
                        _panel(
                          top: false,
                          hidden: hidden,
                          child: _footer(width, large, short, timeline, accent),
                        ),
                      if (progress && p.ready && timeline && !show && !_locked)
                        _progressHint(accent),
                      if (sides && (_locked || lock != 2 && height >= 175))
                        _sideButton(
                          large: large,
                          right: lock == 1,
                          label: _locked ? context.l10n.unlock : context.l10n.lock,
                          icon: _locked ? Icons.lock_rounded : Icons.lock_open_rounded,
                          onPressed: _toggleLock,
                        ),
                      if (sides &&
                          !_locked &&
                          height >= 210 &&
                          prefs.on(Option.fullscreenCapture) &&
                          !p.audioOnly &&
                          p.firstFrameReady &&
                          p.controller is MpvEngine)
                        _sideButton(
                          large: large,
                          right: lock != 1,
                          label: context.l10n.screenshot,
                          icon: Icons.screenshot_monitor_outlined,
                          onPressed: _capture,
                        ),
                      if (_holding || _hint != null || _swipeStart != null) _feedback(accent),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    if (!prefs.tv) return surface;
    return ListenableBuilder(
      listenable: _focus,
      child: surface,
      builder: (context, child) => PopScope(
        canPop: !_controlFocused,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && _controlFocused) _leaveControls();
        },
        child: child!,
      ),
    );
  }
}
