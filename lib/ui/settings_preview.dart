import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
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
