part of 'surface.dart';

extension _SurfaceGestures on _PlayerSurfaceState {
  Widget _gestures(Size size) {
    final p = _playback;
    final prefs = _preferences;
    final allow = p.ready && !prefs.tv && !_locked;
    final gestures = allow && prefs.on(Option.gestures);
    final seek = gestures && !p.live && p.duration > Duration.zero;
    final speed = allow && !p.live && prefs.on(Option.longPress);
    final doubleTap = allow && prefs.on(Option.doubleTap);
    return Listener(
      onPointerDown: (event) {
        _revealedOnDown = !_visible && !isPlayerHoverPointer(event.kind);
        if (_revealedOnDown) _show();
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (details) {
          _focus.requestFocus();
          if (isPlayerHoverPointer(details.kind)) {
            if (allow) {
              _toggle();
            } else {
              _show();
            }
          } else if (_revealedOnDown) {
            return;
          } else if (_visible) {
            _hideNow();
          } else {
            _show();
          }
        },
        onDoubleTapDown: doubleTap
            ? (details) {
                _mouseDoubleTap = isPlayerHoverPointer(details.kind);
                _tapFraction = details.localPosition.dx / size.width;
              }
            : null,
        onDoubleTap: doubleTap
            ? () {
                _focus.requestFocus();
                if (_mouseDoubleTap) {
                  widget.onFull();
                  return;
                }
                if (prefs.on(Option.doubleTapSeek) &&
                    !p.live &&
                    (_tapFraction < .35 || _tapFraction > .65)) {
                  prefs.feedback(TouchStrength.light);
                  _skip(_tapFraction < .35 ? -1 : 1);
                } else {
                  prefs.feedback(TouchStrength.medium);
                  _toggle();
                }
              }
            : null,
        onLongPressStart: speed ? (_) => _hold(true) : null,
        onLongPressEnd: speed ? (_) => _hold(false) : null,
        onLongPressCancel: speed ? () => _hold(false) : null,
        onHorizontalDragStart: seek
            ? (event) {
                final x = event.localPosition.dx;
                if (x <= 24 || x >= size.width - 24) return;
                _swipeStart = p.position;
                _startSeek(p.position);
              }
            : null,
        onHorizontalDragUpdate: seek
            ? (event) {
                final preview = _seekPreview;
                if (_swipeStart == null || preview == null) return;
                final duration = p.duration.inMilliseconds;
                final span = duration.clamp(0, 120000);
                final ms = preview.inMilliseconds + (event.delta.dx / size.width * span).round();
                _updateSeek(Duration(milliseconds: ms.clamp(0, duration)));
              }
            : null,
        onHorizontalDragEnd: seek ? (_) => _endSeek(_seekPreview) : null,
        onHorizontalDragCancel: seek ? () => _endSeek(null) : null,
        onVerticalDragDown: gestures
            ? (event) {
                _volumeDrag = event.localPosition.dx > size.width / 2
                    ? VolumeSlide(
                        event.localPosition.dy,
                        size.height,
                        p.controller?.value.volume ?? 1,
                      )
                    : null;
              }
            : null,
        onVerticalDragUpdate: gestures
            ? (event) {
                final slider = _volumeDrag;
                final engine = p.controller;
                if (slider == null) return;
                unawaited(
                  slider.update(
                    event.localPosition.dy,
                    local: p.volume,
                    mediaVolume: context.l10n.mediaVolume,
                    volume: context.l10n.volume,
                    useKeys: context.l10n.useVolumeKeys,
                    show: (text) {
                      if (mounted && slider == _volumeDrag && engine == p.controller) {
                        _show((Icons.volume_up_rounded, text));
                      }
                    },
                  ),
                );
              }
            : null,
        onVerticalDragCancel: gestures ? () => _volumeDrag = null : null,
        child: PlayerPicture(_fit),
      ),
    );
  }

  Widget _feedback(Color accent) {
    final preview = _seekPreview;
    final start = _swipeStart;
    final seeking = start != null && preview != null;
    final delta = seeking ? (preview - start).inSeconds : 0;
    final speed = rateLabel(_preferences.value(Choice.holdSpeed) / 100);
    final (icon, text) = seeking
        ? (
            delta < 0 ? Icons.fast_rewind_rounded : Icons.fast_forward_rounded,
            '${durationLabel(preview.inSeconds)} / ${durationLabel(_playback.duration.inSeconds)}',
          )
        : _holding
        ? (Icons.double_arrow_rounded, context.l10n.playingAt(speed))
        : _hint!;
    return IgnorePointer(
      child: SafeArea(
        child: Align(
          alignment: _holding && widget.full ? const Alignment(0, -.56) : Alignment.center,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xd916171c),
                  borderRadius: BorderRadius.circular(seeking ? 16 : 28),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, size: 22, color: accent),
                          const SizedBox(width: 8),
                          Text(text, style: playerTimeStyle.copyWith(fontSize: 15)),
                        ],
                      ),
                      if (seeking) ...[
                        const SizedBox(height: 5),
                        Text(
                          context.l10n.secondsDelta('${delta > 0 ? '+' : ''}$delta'),
                          style: playerTimeStyle.copyWith(color: accent),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
