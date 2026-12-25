import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../domain/content.dart';
import '../ui/motion.dart';

const playerTimeStyle = TextStyle(
  color: Colors.white,
  fontSize: 13,
  fontWeight: FontWeight.w500,
  shadows: [Shadow(blurRadius: 4, color: Colors.black54)],
  fontFeatures: [FontFeature.tabularFigures()],
);

bool isPlayerHoverPointer(PointerDeviceKind? kind) =>
    kind == PointerDeviceKind.mouse || kind == PointerDeviceKind.trackpad;

// Both surface themes draw the transport controls over a dark video scrim.
Color playerAccent(ColorScheme colors) =>
    colors.brightness == Brightness.dark ? colors.primary : colors.inversePrimary;

class PlayerControlButton extends StatelessWidget {
  const PlayerControlButton({
    required this.label,
    required this.child,
    required this.onPressed,
    this.iconSize = 23,
    this.focusNode,
    this.selected,
    this.strength = TouchStrength.light,
    super.key,
  });

  final String label;
  final Widget child;
  final VoidCallback? onPressed;
  final double iconSize;
  final FocusNode? focusNode;
  final bool? selected;
  // A route pop already provides its own feedback.
  final TouchStrength? strength;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final tv = prefs.tv;
    final accent = playerAccent(Theme.of(context).colorScheme);
    final size = tv ? 56.0 : 44.0;
    return IconButton(
      tooltip: label,
      isSelected: selected,
      onPressed: strength == null ? onPressed : context.touchAction(onPressed, strength!),
      focusNode: focusNode,
      iconSize: tv ? iconSize + 5 : iconSize,
      style:
          IconButton.styleFrom(
            foregroundColor: selected == true ? accent : Colors.white,
            minimumSize: Size.square(size),
            padding: EdgeInsets.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            visualDensity: VisualDensity.standard,
            sizeVariant: tv ? ButtonSizeVariant.medium : ButtonSizeVariant.small,
            shapeVariant: ButtonShapeVariant.round,
            animationDuration: prefs.timing(context, 150),
            enableFeedback: false,
          ).copyWith(
            // Hover is understated; focus needs a distinct outline for the remote.
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) return accent.withValues(alpha: .24);
              if (states.contains(WidgetState.focused)) return tv ? Colors.white30 : Colors.white12;
              if (states.contains(WidgetState.hovered)) return Colors.white10;
              return Colors.transparent;
            }),
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(color: Colors.white, width: tv ? 3 : 1.5)
                  : BorderSide.none,
            ),
            backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          ),
      icon: child,
    );
  }
}

/// The preview and both transport bars use the same morph and touch target.
class PlayerPlayButton extends StatelessWidget {
  const PlayerPlayButton({
    required this.playing,
    required this.label,
    required this.onPressed,
    this.ended = false,
    this.focusNode,
    super.key,
  });

  final bool playing, ended;
  final String label;
  final VoidCallback onPressed;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    return PlayerControlButton(
      label: label,
      focusNode: focusNode,
      strength: TouchStrength.medium,
      onPressed: onPressed,
      iconSize: 26,
      child: ended
          ? const Icon(Icons.replay_rounded)
          : TweenAnimationBuilder<double>(
              tween: Tween(end: playing ? 1.0 : 0.0),
              curve: Curves.easeInOutCubic,
              duration: prefs.timing(context, 220),
              builder: (_, t, _) => AnimatedIcon(
                icon: AnimatedIcons.play_pause,
                size: prefs.tv ? 32 : 26,
                progress: AlwaysStoppedAnimation(t),
              ),
            ),
    );
  }
}

class PlayerTimecode extends StatelessWidget {
  const PlayerTimecode({
    required this.position,
    required this.duration,
    required this.large,
    this.tv = false,
    super.key,
  });

  final Duration position, duration;
  final bool large, tv;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text.rich(
        TextSpan(
          text: durationLabel(position.inSeconds),
          children: [
            if (duration > Duration.zero)
              TextSpan(
                text: ' / ${durationLabel(duration.inSeconds)}',
                style: const TextStyle(color: Colors.white70),
              ),
          ],
        ),
        style: playerTimeStyle.copyWith(
          fontSize: tv
              ? 19
              : large
              ? 15
              : 13,
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.ltr,
      ),
    ),
  );
}

/// The hover target and seek slider share the same track bounds, including at the edges.
class PlayerTimeline extends StatelessWidget {
  const PlayerTimeline({
    required this.duration,
    required this.position,
    required this.buffered,
    required this.accent,
    required this.height,
    required this.preview,
    required this.engaged,
    required this.hovering,
    required this.focusNode,
    required this.onHover,
    required this.onExit,
    required this.onSeekStart,
    required this.onSeekUpdate,
    required this.onSeekEnd,
    required this.onSeekCancel,
    super.key,
  });

  final Duration duration, position, buffered;
  final Duration? preview;
  final Color accent;
  final double height;
  final bool engaged, hovering;
  final FocusNode focusNode;
  final ValueChanged<Duration> onHover, onSeekStart, onSeekUpdate, onSeekEnd;
  final VoidCallback onExit, onSeekCancel;

  @override
  Widget build(BuildContext context) {
    final motion = context.watch<Preferences>().timing(context, 130);
    final total = duration.inMilliseconds.toDouble().clamp(1.0, double.infinity);
    final current = position.inMilliseconds.toDouble().clamp(0.0, total);
    final loaded = buffered.inMilliseconds.toDouble().clamp(current, total);
    Duration timeAt(double value) => Duration(milliseconds: value.round());

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: SizedBox(
        height: height,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 2) return const SizedBox.shrink();
              void hover(PointerEvent event) {
                if (isPlayerHoverPointer(event.kind)) {
                  onHover(timeAt(total * (event.localPosition.dx / box.maxWidth).clamp(0.0, 1.0)));
                }
              }

              final fraction = ((preview?.inMilliseconds ?? 0) / total).clamp(0.0, 1.0);
              return MouseRegion(
                key: const ValueKey('player-timeline-hover'),
                onEnter: hover,
                onHover: hover,
                onExit: (event) {
                  if (isPlayerHoverPointer(event.kind)) onExit();
                },
                child: Stack(
                  clipBehavior: Clip.none,
                  fit: StackFit.expand,
                  children: [
                    Listener(
                      onPointerCancel: (_) => onSeekCancel(),
                      child: TweenAnimationBuilder<double>(
                        duration: motion,
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(end: engaged ? 1 : 0),
                        builder: (context, emphasis, _) {
                          final handle = (16 + emphasis * 8).clamp(0.0, height - 2);
                          return SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              padding: EdgeInsets.zero,
                              trackShape: const GappedSliderTrackShape(),
                              trackGap: 5 + emphasis,
                              activeTrackColor: accent,
                              thumbColor: accent,
                              secondaryActiveTrackColor: Color.lerp(
                                accent,
                                Colors.white,
                                .42,
                              )!.withValues(alpha: .56),
                              inactiveTrackColor: Colors.white24,
                              overlayColor: accent.withValues(alpha: .22),
                              trackHeight: 4 + emphasis * 4,
                              showValueIndicator: ShowValueIndicator.never,
                              thumbShape: const HandleThumbShape(),
                              thumbSize: WidgetStateProperty.resolveWith(
                                (states) =>
                                    Size(states.contains(WidgetState.pressed) ? 3 : 4, handle),
                              ),
                              overlayShape: RoundSliderOverlayShape(
                                overlayRadius: 10 + emphasis * 4,
                              ),
                            ),
                            child: Slider(
                              key: const ValueKey('player-timeline'),
                              focusNode: focusNode,
                              max: total,
                              value: current,
                              secondaryTrackValue: loaded,
                              allowedInteraction: SliderInteraction.tapAndSlide,
                              semanticFormatterCallback: (value) => durationLabel(value ~/ 1000),
                              onChangeStart: (value) => onSeekStart(timeAt(value)),
                              onChanged: (value) => onSeekUpdate(timeAt(value)),
                              onChangeEnd: (value) => onSeekEnd(timeAt(value)),
                            ),
                          );
                        },
                      ),
                    ),
                    if (hovering && preview != null)
                      Positioned(
                        left: (box.maxWidth * fraction - 1).clamp(0.0, box.maxWidth - 2),
                        top: (height - 10) / 2,
                        child: const IgnorePointer(
                          child: SizedBox(
                            key: ValueKey('player-hover-marker'),
                            width: 2,
                            height: 10,
                            child: ColoredBox(color: Colors.white),
                          ),
                        ),
                      ),
                    if (preview case final label?)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomSingleChildLayout(
                            delegate: _PreviewPosition(fraction),
                            child: DecoratedBox(
                              key: const ValueKey('player-hover-time'),
                              decoration: BoxDecoration(
                                color: Color.alphaBlend(
                                  accent.withValues(alpha: .11),
                                  Colors.black87,
                                ),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(color: accent.withValues(alpha: .32)),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        durationLabel(label.inSeconds),
                                        key: ValueKey('player-hover-position-${label.inSeconds}'),
                                        style: playerTimeStyle,
                                        maxLines: 1,
                                      ),
                                      Text(
                                        ' / ${durationLabel(duration.inSeconds)}',
                                        style: playerTimeStyle.copyWith(color: Colors.white70),
                                        maxLines: 1,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PreviewPosition extends SingleChildLayoutDelegate {
  const _PreviewPosition(this.fraction);

  final double fraction;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  Offset getPositionForChild(Size size, Size childSize) => Offset(
    (size.width * fraction - childSize.width / 2).clamp(0.0, size.width - childSize.width),
    size.height / 2 - childSize.height - 11,
  );

  @override
  bool shouldRelayout(_PreviewPosition oldDelegate) => oldDelegate.fraction != fraction;
}

/// A single, noninteractive track when controls are hidden.
class PlayerProgressHint extends StatelessWidget {
  const PlayerProgressHint({
    required this.played,
    required this.buffered,
    required this.accent,
    super.key,
  });

  final double played, buffered;
  final Color accent;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: SizedBox(
      height: 2,
      child: Stack(
        fit: StackFit.expand,
        children: [
          const ColoredBox(color: Colors.white24),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: buffered,
            child: const ColoredBox(color: Colors.white38),
          ),
          FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: played,
            child: ColoredBox(color: accent),
          ),
        ],
      ),
    ),
  );
}
