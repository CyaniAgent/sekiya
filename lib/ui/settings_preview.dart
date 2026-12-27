import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../player/controls.dart';
import '../player/system_playback.dart';
import 'cards.dart';
import 'core.dart';
import 'main_navigation.dart';
import 'motion.dart';

class BottomBarPreview extends StatefulWidget {
  const BottomBarPreview({super.key});

  @override
  State<BottomBarPreview> createState() => _BottomBarPreviewState();
}

class _BottomBarPreviewState extends State<BottomBarPreview> {
  int? selected;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final prefs = context.watch<Preferences>();
    return Semantics(
      container: true,
      label: context.l10n.barPreview,
      child: MediaQuery(
        data: media.copyWith(padding: EdgeInsets.zero, viewPadding: EdgeInsets.zero),
        child: MainBottomBar(
          selected: prefs.order.contains(selected) ? selected! : prefs.initialDestination,
          order: prefs.order,
          labels: prefs.bottomLabels,
          floating: prefs.navigation == BarStyle.floating,
          onSelect: (id) => setState(() => selected = id),
        ),
      ),
    );
  }
}

class PlayerControlsPreview extends StatefulWidget {
  const PlayerControlsPreview({this.shortcuts = const [], super.key});
  final List<({String title, IconData icon})> shortcuts;

  @override
  State<PlayerControlsPreview> createState() => _PlayerControlsPreviewState();
}

class _PlayerControlsPreviewState extends State<PlayerControlsPreview> {
  bool playing = false;
  Duration position = const Duration(seconds: 54);
  Duration? preview, hover;
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    const duration = Duration(minutes: 3, seconds: 42);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Material(
              clipBehavior: Clip.antiAlias,
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  const Positioned.fill(child: _Scenery()),
                  Padding(
                    padding: const EdgeInsets.all(6),
                    child: Column(
                      children: [
                        ExcludeFocus(
                          child: ExcludeSemantics(
                            child: IgnorePointer(
                              child: PlayerToolbar(
                                onBack: _noop,
                                onHome: _noop,
                                onListen: _noop,
                                onPip: context.watch<SystemPlayback?>()?.supportsPip == true
                                    ? _noop
                                    : null,
                                onBulletSettings: _noop,
                                onOptions: _noop,
                              ),
                            ),
                          ),
                        ),
                        if (widget.shortcuts.isNotEmpty)
                          Wrap(
                            children: [
                              for (final shortcut in widget.shortcuts)
                                _previewIcon(shortcut.title, shortcut.icon),
                            ],
                          )
                        else
                          const SizedBox(height: 36),
                        PlayerTimeline(
                          duration: duration,
                          position: preview ?? position,
                          buffered: const Duration(seconds: 132),
                          accent: playerAccent(theme.colorScheme),
                          height: 32,
                          preview: preview ?? hover,
                          engaged: preview != null || hover != null || _focus.hasFocus,
                          hovering: hover != null,
                          focusNode: _focus,
                          onHover: (at) {
                            if (preview == null && hover != at) setState(() => hover = at);
                          },
                          onExit: () {
                            if (hover != null) setState(() => hover = null);
                          },
                          onSeekStart: (at) => setState(() {
                            hover = null;
                            preview = at;
                          }),
                          onSeekUpdate: (at) => setState(() => preview = at),
                          onSeekCancel: () => setState(() => preview = null),
                          onSeekEnd: (at) {
                            if (preview == null) return;
                            context.touch();
                            setState(() {
                              position = at;
                              preview = null;
                            });
                          },
                        ),
                        Row(
                          children: [
                            PlayerPlayButton(
                              playing: playing,
                              label: playing ? l.pause : l.play,
                              onPressed: () => setState(() => playing = !playing),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: PlayerTimecode(
                                position: preview ?? position,
                                duration: duration,
                                large: false,
                              ),
                            ),
                            _previewIcon(l.fullscreen, Icons.fullscreen_rounded),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(l.playerControlsPreview, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }

  static void _noop() {}

  Widget _previewIcon(String label, IconData icon) => ExcludeFocus(
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: PlayerControlButton(label: label, onPressed: () {}, child: Icon(icon)),
      ),
    ),
  );
}

/// The preview uses the feed's own constraints, labels and metadata.
class CardPreview extends StatelessWidget {
  const CardPreview({super.key});

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final horizontal =
                  !prefs.tv &&
                  prefs.on(Option.homeList) &&
                  supportsVideoRow(
                    prefs,
                    MediaQuery.textScalerOf(context),
                    math.min(420.0, box.maxWidth),
                  );
              final width = math.min(
                box.maxWidth,
                horizontal
                    ? 420.0
                    : prefs.tv
                    ? 260.0
                    : prefs.value(Choice.density).toDouble(),
              );
              return SizedBox(
                width: width,
                height: videoTileHeight(
                  prefs,
                  MediaQuery.textScalerOf(context),
                  width,
                  horizontal: horizontal,
                ),
                child: ExcludeFocus(
                  child: IgnorePointer(
                    child: ExcludeSemantics(
                      child: VideoTile(
                        Entry(
                          kind: Kind.video,
                          id: 'preview',
                          title: context.l10n.previewTitle,
                          author: context.l10n.previewAuthor,
                          duration: 222,
                          when: '2025-03-17',
                          views: 17352,
                          likes: 719,
                        ),
                        ratio: prefs.cardRatio,
                        horizontal: horizontal,
                        open: (_) {},
                        preview: const _Scenery(),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Text(context.l10n.cardPreview, style: Theme.of(context).textTheme.labelMedium),
        ],
      ),
    );
  }
}

class MotionPreview extends StatelessWidget {
  const MotionPreview({super.key});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tag = origin(context, 'preview');
    final prefs = context.watch<Preferences>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 0),
      child: Material(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            prefs.feedback();
            openPage<void>(
              context,
              Scaffold(
                appBar: AppBar(title: Text(context.l10n.motionPreview)),
                body: SafeArea(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 820),
                      child: AspectRatio(
                        aspectRatio: 16 / 9,
                        child: SharedVisual(
                          tag: tag,
                          option: Option.heroVideo,
                          child: const _Scenery(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                SharedVisual(
                  tag: tag,
                  option: Option.heroVideo,
                  radius: prefs.cardRadius,
                  shuttle: const _Scenery(),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(prefs.cardRadius),
                    child: const SizedBox(width: 100, height: 72, child: _Scenery()),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(context.l10n.previewTransition, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        prefs.flies(context, Option.heroVideo)
                            ? context.l10n.previewHelp
                            : context.l10n.previewPage,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.open_in_full_rounded, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Scenery extends StatelessWidget {
  const _Scenery();
  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _Landscape(Theme.of(context).colorScheme));
}

class _Landscape extends CustomPainter {
  const _Landscape(this.colors);
  final ColorScheme colors;
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = colors.secondaryContainer);
    canvas.drawCircle(Offset(.72 * w, .34 * h), .18 * h, Paint()..color = colors.tertiary);
    final rear = Path()
      ..moveTo(0, h * .72)
      ..quadraticBezierTo(.23 * w, .19 * h, .55 * w, .59 * h)
      ..quadraticBezierTo(.8 * w, .88 * h, w, .38 * h)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(rear, Paint()..color = colors.primary.withValues(alpha: .55));
    final near = Path()
      ..moveTo(0, h * .55)
      ..cubicTo(.34 * w, .95 * h, .73 * w, .39 * h, w, .75 * h)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(near, Paint()..color = colors.primary);
  }

  @override
  bool shouldRepaint(_Landscape oldDelegate) => oldDelegate.colors != colors;
}
