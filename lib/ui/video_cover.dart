import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/library.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/media_expiry.dart';
import 'core.dart';
import 'motion.dart';

class VideoCover extends StatelessWidget {
  const VideoCover({
    this.tag,
    this.preview,
    this.repairSaved = false,
    required this.item,
    required this.ratio,
    required this.focused,
    required this.overlay,
    required this.showStats,
    required this.tv,
    super.key,
  });

  final Object? tag;
  final Widget? preview;
  final Entry item;
  final double ratio;
  final bool focused, overlay, showStats, tv, repairSaved;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final colors = Theme.of(context).colorScheme;
    final live = item.kind == Kind.live;
    final private = preview == null && prefs.on(Option.privateMode);
    final marked =
        !private &&
        prefs.on(Option.showQueueBadge) &&
        context.select<Shelf, bool>((s) => s.contains(item));
    final progress = private
        ? 0
        : preview == null
        ? context.select<Shelf, int>((s) => s.position(item))
        : item.duration ~/ 3;
    final mask = item.sensitive && prefs.on(Option.blockSensitive);
    void repair() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.read<Shelf>().repairCover(item, context.read<Library>());
      });
    }

    final uri = repairSaved ? webUri(item.cover) : null;
    final missing = repairSaved && (uri == null || needsRenewal(uri));
    if (!mask && missing) repair();
    final url = missing ? '' : item.cover;
    final duration = prefs.on(Option.showDuration) && item.duration > 0
        ? durationLabel(item.duration)
        : '';
    final overlayCounts = prefs.on(Option.showViews) || (!live && prefs.on(Option.showLikes));
    final frame = AspectRatio(
      aspectRatio: ratio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (mask)
            ColoredBox(
              color: colors.surfaceContainerHighest,
              child: const Center(child: Icon(Icons.visibility_off_outlined)),
            )
          else
            preview ??
                CoverOrigin(
                  url,
                  tag: tag,
                  radius: prefs.cardRadius,
                  option: live ? Option.heroLive : Option.heroVideo,
                  child: Photo(
                    url,
                    // A failed image must resolve again even if the replacement
                    // only refreshed its signature and has the same cache key.
                    key: repairSaved ? ValueKey(url) : null,
                    onError: repairSaved ? repair : null,
                    icon: live ? Icons.live_tv : Icons.play_circle_outline_rounded,
                  ),
                ),
          if (showStats && overlay && overlayCounts)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xc9000000)],
                  ),
                ),
                child: Padding(
                  padding: tv
                      ? const EdgeInsets.fromLTRB(12, 20, 12, 8)
                      : const EdgeInsets.fromLTRB(7, 14, 7, 5),
                  child: Row(
                    children: [
                      Expanded(
                        child: VideoCounts(item: item, color: Colors.white, tv: tv),
                      ),
                      if (duration.isNotEmpty)
                        Text(
                          duration,
                          style: TextStyle(fontSize: tv ? 15 : 11, color: Colors.white),
                        ),
                    ],
                  ),
                ),
              ),
            )
          else if (showStats && duration.isNotEmpty)
            Positioned(bottom: 6, right: 7, child: CoverLabel(duration)),
          if (live)
            Positioned(
              left: 7,
              top: 7,
              child: CoverLabel(
                item.online ? context.l10n.liveNow : context.l10n.offline,
                active: item.online,
              ),
            ),
          if (marked)
            Positioned(
              right: 7,
              top: 7,
              child: Icon(
                Icons.watch_later_rounded,
                color: Colors.white,
                semanticLabel: context.l10n.savedForLater,
                shadows: [Shadow(blurRadius: 5)],
              ),
            ),
          if (prefs.on(Option.showProgress) && progress > 0 && item.duration > 0)
            Align(
              alignment: Alignment.bottomLeft,
              child: LinearProgressIndicator(
                value: (progress / item.duration).clamp(0, 1),
                minHeight: 3,
              ),
            ),
        ],
      ),
    );
    if (!tv) return frame;
    final radius = BorderRadius.circular(prefs.cardRadius);
    final animate = prefs.on(Option.animateFocus) && !MediaQuery.disableAnimationsOf(context);
    return LayoutBuilder(
      builder: (context, box) {
        final growth = (prefs.value(Choice.focusScale) / 100).clamp(
          0.0,
          14 / (box.maxWidth / ratio).clamp(1.0, double.infinity),
        );
        return AnimatedScale(
          scale: focused && animate ? 1 + growth : 1,
          curve: Curves.easeOutCubic,
          duration: animate ? prefs.timing(context, 160) : Duration.zero,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: focused ? Border.all(width: 3.5, color: colors.onSurface) : null,
              boxShadow: focused
                  ? [
                      BoxShadow(
                        color: colors.primary.withValues(alpha: .30),
                        blurRadius: 13,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: ClipRRect(borderRadius: radius, child: frame),
          ),
        );
      },
    );
  }
}

class CoverLabel extends StatelessWidget {
  const CoverLabel(this.text, {this.active = false, super.key});
  final String text;
  final bool active;
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: active ? const Color(0xffb32d54) : const Color(0xa6000000),
      borderRadius: BorderRadius.circular(5),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      child: Text(
        text,
        maxLines: 1,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          height: 1.24,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  );
}

class VideoCounts extends StatelessWidget {
  const VideoCounts({
    required this.item,
    required this.color,
    this.date = false,
    this.tv = false,
    super.key,
  });
  final Entry item;
  final Color color;
  final bool date, tv;

  @override
  Widget build(BuildContext context) {
    final live = item.kind == Kind.live;
    final prefs = context.watch<Preferences>();
    final views = prefs.on(Option.showViews);
    final likes = !live && prefs.on(Option.showLikes);
    final published = date && !live && prefs.on(Option.showDate)
        ? DateTime.tryParse(item.when)
        : null;
    final year = published == null || published.year == DateTime.now().year
        ? ''
        : '${(published.year % 100).toString().padLeft(2, '0')}-';
    final stamp = published == null ? '' : '$year${published.month}-${published.day}';
    final dateWidth = MediaQuery.textScalerOf(context)
        .scale((year.isEmpty ? 44.0 : 64.0) + (views ? 42 : 0) + (likes ? 38 : 0));
    if (!views && !likes && stamp.isEmpty) return const SizedBox.shrink();
    return DefaultTextStyle(
      style: Theme.of(context).textTheme.labelSmall!.copyWith(
        fontSize: tv ? 14 : 11.5,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: color,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      child: IconTheme(
        data: IconThemeData(size: tv ? 16 : 14, color: color),
        child: LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              if (views || likes)
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (views) ...[
                            Icon(
                              live ? Icons.people_alt_outlined : Icons.play_circle_outline_rounded,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              context.l10n.countText(item.views),
                              semanticsLabel: live
                                  ? context.l10n.watching(item.views)
                                  : context.l10n.videoViews(item.views),
                            ),
                          ],
                          if (likes) ...[
                            if (views) const SizedBox(width: 7),
                            const Icon(Icons.thumb_up_alt_outlined),
                            const SizedBox(width: 3),
                            Text(
                              context.l10n.countText(item.likes),
                              semanticsLabel: context.l10n.likeCount(item.likes),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              if (stamp.isNotEmpty && box.maxWidth >= dateWidth)
                Text(stamp, style: TextStyle(fontSize: 11, color: color.withValues(alpha: .85))),
            ],
          ),
        ),
      ),
    );
  }
}
