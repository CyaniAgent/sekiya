import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/preferences.dart';
import '../domain/content.dart';
import 'cards.dart';
import 'motion.dart';

class FeedTabBar extends StatelessWidget {
  const FeedTabBar({
    required this.tabs,
    required this.tv,
    this.section = false,
    this.controller,
    this.onTap,
    super.key,
  });

  final List<Tab> tabs;
  final bool tv, section;
  final TabController? controller;
  final ValueChanged<int>? onTap;

  static double height(BuildContext context, {required bool tv, bool section = false}) => tv
      ? 68
      : (section ? 50 : 46) + (MediaQuery.textScalerOf(context).scale(14) - 14).clamp(0, 26);

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final theme = Theme.of(context);
    return SizedBox(
      height: height(context, tv: tv, section: section),
      child: TabBar(
        controller: controller,
        onTap: context.touchChange((i) => onTap?.call(i)),
        isScrollable: true,
        tabAlignment: tv || section ? TabAlignment.start : TabAlignment.center,
        padding: EdgeInsets.symmetric(horizontal: tv ? 16 : 6),
        labelPadding: EdgeInsets.symmetric(
          horizontal: tv
              ? 20
              : section && width < 420
              ? 12
              : 16,
        ),
        splashBorderRadius: BorderRadius.circular(12),
        overlayColor: tv
            ? WidgetStateProperty.resolveWith(
                (states) => states.contains(WidgetState.focused)
                    ? theme.colorScheme.primary.withValues(alpha: .32)
                    : null,
              )
            : null,
        labelStyle: tv
            ? const TextStyle(fontSize: 21, fontWeight: FontWeight.w600)
            : section
            ? theme.textTheme.titleSmall?.copyWith(fontSize: 15, fontWeight: FontWeight.w600)
            : null,
        unselectedLabelStyle: tv
            ? const TextStyle(fontSize: 19)
            : section
            ? const TextStyle(fontSize: 14, fontWeight: FontWeight.w400)
            : null,
        tabs: tabs,
      ),
    );
  }
}

extension FeedLayout on Feed {
  bool get artGrid => this == Feed.images || this == Feed.imagesFound || this == Feed.authorArt;
  bool get directoryGrid => const {
    Feed.media,
    Feed.mediaFound,
    Feed.authorMedia,
    Feed.channels,
    Feed.channelsFound,
  }.contains(this);

  bool get timelineLayout =>
      Feed.timeline.contains(this) ||
      const {Feed.authorPosts, Feed.favoritePosts, Feed.postsFound, Feed.myPosts}.contains(this);

  // A channel may also contain posts. Its actual rows take precedence once known.
  bool get videoGrid => const {
    Feed.live,
    Feed.recommended,
    Feed.popular,
    Feed.latest,
    Feed.sections,
    Feed.channelItems,
    Feed.videosFound,
    Feed.uploads,
    Feed.related,
    Feed.favorites,
    Feed.cloudHistory,
  }.contains(this);

  bool preferVideoRow(Preferences prefs) =>
      !prefs.tv &&
      (this == Feed.videosFound
          ? prefs.on(Option.searchList)
          : this == Feed.related ||
                prefs.on(Option.homeList) &&
                    (Feed.home.contains(this) ||
                        this == Feed.channelItems ||
                        this == Feed.favorites));

  double get listWidth => timelineLayout ? 760 : 840;
}

typedef FeedGrid = ({
  double inset,
  double spacing,
  double width,
  double extent,
  int columns,
  bool horizontal,
});

extension FeedGridView on FeedGrid {
  EdgeInsets padding(bool tv) => EdgeInsets.fromLTRB(inset, tv ? 14 : 8, inset, tv ? 14 : 6);
  SliverGridDelegateWithFixedCrossAxisCount get delegate =>
      SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        crossAxisSpacing: spacing,
        mainAxisSpacing: spacing,
        mainAxisExtent: extent,
      );
}

FeedGrid feedGrid(
  Preferences prefs,
  TextScaler textScale,
  double maxWidth, {
  required bool preferRow,
  bool directory = false,
  bool art = false,
}) {
  final tv = prefs.tv;
  final inset = tv ? 22.0 : 12.0;
  final spacing = tv ? 22.0 : 8.0;
  final available = math.max(1.0, maxWidth - 2 * inset);
  final horizontal = preferRow && supportsVideoRow(prefs, textScale, available);
  final preferredColumns = directory
      ? math.max(1, ((available + spacing) / (tv ? 400 : 326)).floor())
      : art && !tv
      ? math.max(1, (available / (prefs.value(Choice.density).clamp(180, 300) + spacing)).ceil())
      : horizontal
      ? math.max(
          1,
          ((available + spacing) /
                  math.max(
                    math.max(300, prefs.value(Choice.density) * 1.5),
                    200 + spacing + textScale.scale(prefs.titleSize) * 5,
                  ))
              .floor(),
        )
      : tv
      ? math.min(
          prefs.value(Choice.tvColumns),
          math.max(
            1,
            ((available + spacing) /
                    (math.max(150, textScale.scale(prefs.titleSize) * 7.5) + spacing))
                .floor(),
          ),
        )
      : math.max(1, (available / (prefs.value(Choice.density) + spacing)).ceil());
  final columns = preferRow && !horizontal
      ? 1
      : tv || horizontal || directory
      ? preferredColumns
      : math.min(
          preferredColumns,
          math.max(
            1,
            ((available + spacing) / (math.max(134, textScale.scale(110)) + spacing)).floor(),
          ),
        );
  final width = (available - (columns - 1) * spacing) / columns;
  final extent = art
      ? width * (tv ? .70 : .94) +
            textScale.scale(tv ? 17 : 14) * 1.5 +
            textScale.scale(tv ? 14 : 12) * 1.5 +
            21
      : directory
      ? math.max(
          tv ? 112.0 : 96.0,
          textScale.scale(tv ? 17 : 15) * 1.5 + textScale.scale(tv ? 14 : 12) * 3 + 30,
        )
      : videoTileHeight(prefs, textScale, width, horizontal: horizontal);
  return (
    inset: inset,
    spacing: spacing,
    width: width,
    extent: extent,
    columns: columns,
    horizontal: horizontal,
  );
}
