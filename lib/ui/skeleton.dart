import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';
import 'cards.dart';
import 'discovery.dart';
import 'feed_layout.dart';

enum _Page { feed, works, editor, media }

/// One pulse per visible list, never per placeholder or per card.
class FeedSkeleton extends StatefulWidget {
  const FeedSkeleton(this.feed, {this.grid, this.thread = false, super.key})
    : _page = _Page.feed,
      cover = false;
  const FeedSkeleton.works(this.feed, {super.key})
    : _page = _Page.works,
      grid = null,
      cover = false,
      thread = false;
  const FeedSkeleton.editor({required bool video, super.key})
    : _page = _Page.editor,
      feed = video ? Feed.myVideos : Feed.myPosts,
      grid = null,
      cover = false,
      thread = false;
  const FeedSkeleton.media({required this.cover, super.key})
    : _page = _Page.media,
      feed = Feed.media,
      grid = null,
      thread = false;

  final Feed feed;
  final FeedGrid? grid;
  final bool cover, thread;
  final _Page _page;

  @override
  State<FeedSkeleton> createState() => _FeedSkeletonState();
}

class _FeedSkeletonState extends State<FeedSkeleton> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
  late final _opacity = Tween<double>(begin: .54, end: .93).animate(_pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = context.watch<Preferences>().value(Choice.motionStyle) == 2;
    if (reduced ||
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled) {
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
    final feed = widget.feed;
    final prefs = context.watch<Preferences>();
    final scale = MediaQuery.textScalerOf(context);
    final tv = prefs.tv;
    final c = Theme.of(context).colorScheme;
    final blocks = _Blocks(prefs, scale, c.surfaceContainerHighest);
    Widget content() {
      if (widget._page == _Page.editor || widget._page == _Page.media) {
        final editor = widget._page == _Page.editor;
        return Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: editor ? 780 : 840),
            child: ListView(
              primary: false,
              physics: const NeverScrollableScrollPhysics(),
              padding: editor ? const EdgeInsets.fromLTRB(16, 8, 16, 32) : const EdgeInsets.all(20),
              children: editor
                  ? blocks.fields(video: feed == Feed.myVideos)
                  : blocks.detail(widget.cover),
            ),
          ),
        );
      }
      final works = widget._page == _Page.works;
      if (!works && (widget.grid != null || feed.artGrid || feed.directoryGrid || feed.videoGrid)) {
        return LayoutBuilder(
          builder: (context, box) {
            final layout =
                widget.grid ??
                feedGrid(
                  prefs,
                  scale,
                  box.maxWidth,
                  preferRow: feed.preferVideoRow(prefs),
                  art: feed.artGrid,
                  directory: feed.directoryGrid,
                );
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              primary: false,
              padding: layout.padding(tv),
              gridDelegate: layout.delegate,
              itemCount: layout.columns * (box.maxHeight / (layout.extent + layout.spacing)).ceil(),
              itemBuilder: (_, _) => feed.artGrid
                  ? blocks.art()
                  : feed.directoryGrid
                  ? blocks.directory(
                      layout.width,
                      channel: feed == Feed.channels || feed == Feed.channelsFound,
                    )
                  : blocks.video(layout.horizontal),
            );
          },
        );
      }
      return Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: works ? double.infinity : feed.listWidth),
          child: ListView.separated(
            physics: const NeverScrollableScrollPhysics(),
            primary: false,
            padding: EdgeInsets.zero,
            itemCount: 18,
            separatorBuilder: (_, _) => SizedBox(
              height: works
                  ? 0
                  : feed.timelineLayout
                  ? 8
                  : 1,
            ),
            itemBuilder: (_, i) => works
                ? i == 0
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(10, 6, 8, 8),
                          child: blocks.line(.47, 12),
                        )
                      : blocks.entry(visual: true)
                : feed.timelineLayout
                ? blocks.post(i)
                : blocks.row(feed, thread: widget.thread),
          ),
        ),
      );
    }

    final l = context.l10n;
    return Semantics(
      label: l.loadingSection(switch (widget._page) {
        _Page.media => l.mediaDetails,
        _Page.editor => feed == Feed.myVideos ? l.submitVideo : l.writePost,
        _ => l.feed(feed),
      }),
      liveRegion: true,
      excludeSemantics: true,
      child: IgnorePointer(
        child: FadeTransition(
          opacity: _opacity,
          child: RepaintBoundary(child: content()),
        ),
      ),
    );
  }
}

class _Blocks {
  const _Blocks(this.prefs, this.scale, this.color);

  final Preferences prefs;
  final TextScaler scale;
  final Color color;
  bool get tv => prefs.tv;

  Widget block({double? height, double? width, double radius = 6, Key? key}) => Container(
    key: key,
    height: height,
    width: width,
    decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius)),
  );

  Widget line(double fraction, double size, {double height = 1.4, Key? key}) => SizedBox(
    key: key,
    height: scale.scale(size) * height,
    child: FractionallySizedBox(
      widthFactor: fraction,
      heightFactor: .53,
      alignment: Alignment.centerLeft,
      child: block(),
    ),
  );

  Widget video(bool horizontal) {
    final cover = AspectRatio(
      key: const ValueKey('skeleton-video-cover'),
      aspectRatio: prefs.cardRatio,
      child: block(radius: horizontal || tv ? prefs.cardRadius : 0),
    );
    final tile = VideoCardLayout(
      horizontal: horizontal,
      cover: cover,
      title: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < prefs.titleLines; i++)
            line(i == prefs.titleLines - 1 ? .68 : .94, prefs.titleSize, height: 1.38),
        ],
      ),
      author: prefs.on(Option.showAuthor) ? line(.49, tv ? 15 : 12, height: 1.45) : null,
      counts: !tv && prefs.showVideoCounts && !prefs.on(Option.overlayStats)
          ? line(.72, 11.5, height: 1.5)
          : null,
    );
    return horizontal || tv
        ? tile
        : ClipRRect(borderRadius: BorderRadius.circular(prefs.cardRadius), child: tile);
  }

  Widget art() => ClipRRect(
    borderRadius: BorderRadius.circular(prefs.cardRadius),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(child: block(radius: 0)),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [line(.83, tv ? 17 : 14), const SizedBox(height: 4), line(.54, tv ? 14 : 12)],
          ),
        ),
      ],
    ),
  );

  Widget directory(double width, {required bool channel}) {
    final side = directoryCoverSize(width, tv: tv);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          block(
            width: side,
            height: side,
            radius: channel ? 18 : 12,
            key: const ValueKey('skeleton-directory-cover'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(.76, tv ? 17 : 15),
                const SizedBox(height: 4),
                line(.54, tv ? 14 : 12),
              ],
            ),
          ),
          if (width > 270) const SizedBox(width: 20),
        ],
      ),
    );
  }

  Widget avatar(double size) =>
      block(width: size, height: size, radius: size / 2, key: const ValueKey('skeleton-avatar'));

  Widget post(int index) => Padding(
    padding: EdgeInsets.fromLTRB(tv ? 22 : 16, 10, tv ? 22 : 16, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              avatar(tv ? 46 : 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [line(.35, 14), line(.22, 12)],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        line(.8, 16),
        const SizedBox(height: 5),
        line(.95, 14),
        if (prefs.value(Choice.postLines) > 1) line(.63, 14),
        if (index.isEven) ...[
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: AspectRatio(aspectRatio: 16 / 9, child: block(radius: 14)),
          ),
        ],
        if (prefs.on(Option.showStats))
          Padding(padding: const EdgeInsets.only(top: 12), child: line(.52, 12)),
      ],
    ),
  );

  Widget entry({bool visual = false}) => Padding(
    padding: EdgeInsets.fromLTRB(14, tv ? 14 : 10, visual ? 2 : 14, tv ? 14 : 10),
    child: LayoutBuilder(
      builder: (_, box) {
        final width = entryCoverWidth(box.maxWidth, tv: tv);
        final compact = box.maxWidth < 270 || scale.scale(14) > 19;
        return Row(
          children: [
            if (visual)
              block(width: width, height: width * .625, radius: 10)
            else
              avatar(tv ? 56 : 44),
            SizedBox(width: compact ? 8 : 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  line(.74, tv ? 16 : 14),
                  const SizedBox(height: 4),
                  line(.46, 12),
                  if (visual) line(.68, 12),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget row(Feed feed, {required bool thread}) {
    if (feed == Feed.inbox) {
      return ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
        leading: avatar(46),
        title: LayoutBuilder(
          builder: (_, box) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              line(.38, 14),
              const SizedBox(height: 4),
              line(
                prefs.on(Option.messagePreview) && !prefs.on(Option.privateMode) ? .76 : .28,
                14,
              ),
              if (box.maxWidth < scale.scale(192)) line(.26, 12),
            ],
          ),
        ),
      );
    }
    final comments = feed == Feed.comments || feed == Feed.postComments;
    if (!comments && !Feed.messages.contains(feed)) return entry();
    return Padding(
      padding: comments
          ? const EdgeInsets.fromLTRB(16, 14, 14, 8)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          avatar(thread ? 30 : 38),
          SizedBox(width: comments ? 11 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                line(.38, 14),
                const SizedBox(height: 5),
                line(.82, 14),
                const SizedBox(height: 5),
                line(.26, 12, height: comments ? 3 : 1.4),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> detail(bool cover) => [
    if (cover) AspectRatio(aspectRatio: 2, child: block(radius: 14)),
    line(.78, 24),
    const SizedBox(height: 8),
    line(.52, 12),
    const SizedBox(height: 18),
    line(.93, 14),
    line(.68, 14),
  ];

  List<Widget> fields({required bool video}) => [
    if (video) ...[block(height: 120, radius: 16), const SizedBox(height: 16)],
    block(height: 56, radius: 12),
    const SizedBox(height: 12),
    if (!video) line(.72, 16, height: 2.5),
    block(height: scale.scale(21) * (video ? 4 : 6) + 32, radius: 12),
    const SizedBox(height: 12),
    block(height: 56, radius: 12),
  ];
}
