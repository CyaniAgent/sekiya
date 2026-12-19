import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../domain/content.dart';

/// Stable geometry while data is in flight. One animation per visible feed.
class FeedSkeleton extends StatefulWidget {
  const FeedSkeleton(
    this.feed, {
    this.columns = 1,
    this.extent,
    this.gap = 8,
    this.inset = 12,
    this.rows = 7,
    this.horizontal = false,
    super.key,
  });
  final Feed feed;
  final int columns, rows;
  final bool horizontal;
  final double? extent;
  final double gap, inset;
  @override
  State<FeedSkeleton> createState() => _FeedSkeletonState();
}

class _FeedSkeletonState extends State<FeedSkeleton> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
  late final _opacity = Tween<double>(begin: .54, end: .93).animate(_pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context) || !TickerMode.valuesOf(context).enabled) {
      _pulse.stop();
      _pulse.value = 1;
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    Widget bar(double width, double height, [double radius = 6]) => FractionallySizedBox(
      widthFactor: width,
      alignment: Alignment.centerLeft,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: c.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
    final post =
        Feed.timeline.contains(widget.feed) ||
        {Feed.myPosts, Feed.authorPosts, Feed.postsFound}.contains(widget.feed);
    Widget row() => Row(
      children: [
        CircleAvatar(radius: 20, backgroundColor: c.surfaceContainerHighest),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              bar(post ? .27 : .38, 13),
              const SizedBox(height: 8),
              bar(post ? .16 : .72, 11),
            ],
          ),
        ),
      ],
    );
    final extent = widget.extent;
    final list = extent == null
        ? Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: post ? 760 : 840),
              child: ListView.separated(
                primary: false,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                itemCount: widget.rows,
                separatorBuilder: (_, _) => const SizedBox(height: 30),
                itemBuilder: (_, _) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    row(),
                    if (post) ...[
                      const SizedBox(height: 14),
                      bar(.95, 13),
                      const SizedBox(height: 9),
                      bar(.63, 13),
                      const SizedBox(height: 12),
                      bar(.8, 162, 14),
                    ],
                  ],
                ),
              ),
            ),
          )
        : GridView.builder(
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.symmetric(horizontal: widget.inset, vertical: 8),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: widget.columns,
              mainAxisExtent: extent,
              crossAxisSpacing: widget.gap,
              mainAxisSpacing: widget.gap,
            ),
            itemCount: widget.columns * widget.rows,
            itemBuilder: (_, _) => widget.horizontal
                ? Row(
                    children: [
                      Expanded(flex: 2, child: bar(.94, math.max(0, extent - 8), 12)),
                      Expanded(
                        flex: 3,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [bar(.95, 13), const SizedBox(height: 10), bar(.56, 10)],
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(1, extent - 63, 12),
                      const SizedBox(height: 10),
                      bar(.94, 13),
                      const SizedBox(height: 9),
                      bar(.62, 11),
                    ],
                  ),
          );
    return Semantics(
      label: context.l10n.loadingSection(context.l10n.feed(widget.feed)),
      liveRegion: true,
      excludeSemantics: true,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity,
          child: RepaintBoundary(child: list),
        ),
      ),
    );
  }
}
