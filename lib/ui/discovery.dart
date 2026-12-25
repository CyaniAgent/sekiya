import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/content_link.dart';
import 'core.dart';
import 'motion.dart';
import 'post_actions.dart';

double directoryCoverSize(double width, {required bool tv}) =>
    (width * .25).clamp(38.0, tv ? 92.0 : 76.0);

/// Art stays large enough to browse; channels and files use compact, labelled covers.
class DiscoveryTile extends StatefulWidget {
  const DiscoveryTile(
    this.item, {
    required this.open,
    this.node,
    this.onFocused,
    this.autofocus = false,
    super.key,
  });

  final Entry item;
  final ValueChanged<Object?> open;
  final FocusNode? node;
  final VoidCallback? onFocused;
  final bool autofocus;

  @override
  State<DiscoveryTile> createState() => _DiscoveryTileState();
}

class _DiscoveryTileState extends State<DiscoveryTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final item = widget.item;
    final tv = prefs.tv;
    final masked = item.sensitive && prefs.on(Option.blockSensitive);
    final art = item.kind == Kind.image;
    final channel = item.kind == Kind.channel;
    final tag = !masked && art ? origin(context, item.key) : null;
    final fallback = switch (item.format.toLowerCase()) {
      'mp3' || 'flac' || 'wav' || 'ogg' || 'm4a' => Icons.graphic_eq_rounded,
      'mp4' || 'mkv' || 'avi' || 'mov' => Icons.movie_outlined,
      'zip' || 'rar' || '7z' => Icons.folder_zip_outlined,
      _ =>
        channel
            ? Icons.tag_rounded
            : art
            ? Icons.image_outlined
            : Icons.insert_drive_file_outlined,
    };
    final cover = masked || webUri(item.cover) == null
        ? ColoredBox(
            color: masked
                ? c.surfaceContainerHighest
                : channel
                ? c.secondaryContainer
                : c.tertiaryContainer,
            child: Center(
              child: Icon(
                masked ? Icons.visibility_off_outlined : fallback,
                size: art ? 36 : 28,
                color: masked
                    ? c.onSurfaceVariant
                    : channel
                    ? c.onSecondaryContainer
                    : c.onTertiaryContainer,
              ),
            ),
          )
        : Photo(item.cover, width: art ? 320 : 108, icon: fallback);
    final name = item.title.isEmpty
        ? (art
              ? context.l10n.artLink('#${item.id}')
              : channel
              ? context.l10n.channelLink('#${item.id}')
              : context.l10n.mediaNumber(item.id))
        : item.title;
    final title = Text(
      masked ? context.l10n.sensitiveHidden : name,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: tv
            ? 17
            : art
            ? 14
            : 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
    );
    final meta = theme.textTheme.bodySmall?.copyWith(
      color: c.onSurfaceVariant,
      fontSize: tv ? 14 : 12,
      height: 1.4,
    );
    final subtitle = Text(
      channel
          ? context.l10n.membersJoined(context.l10n.countText(item.views))
          : [
              if (!art && item.format.isNotEmpty) item.format,
              if (item.author.isNotEmpty) item.author,
            ].join(' · '),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: meta,
    );
    final menu = ContentLink.of(item.kind, item.id) == null
        ? null
        : () => showPostActions(context, item, showBody: !masked);
    return Material(
      color: c.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(prefs.cardRadius),
        side: _focused ? BorderSide(width: 3, color: c.primary) : BorderSide.none,
      ),
      borderOnForeground: true,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        enableFeedback: false,
        onTap: context.touchAction(() => widget.open(tag)),
        onLongPress: menu,
        onSecondaryTap: menu,
        focusNode: widget.node,
        autofocus: widget.autofocus,
        onFocusChange: (value) {
          setState(() => _focused = value);
          if (value) {
            widget.onFocused?.call();
            if (widget.node != null) return;
            Scrollable.ensureVisible(
              context,
              alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
            );
          }
        },
        child: art
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CoverOrigin(
                          item.cover,
                          width: 320,
                          radius: prefs.cardRadius,
                          tag: tag,
                          option: Option.heroGallery,
                          child: cover,
                        ),
                        if (item.pages > 1 && !masked)
                          Positioned(
                            top: 7,
                            right: 7,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: .68),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.collections_outlined,
                                      size: 14,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      '${item.pages}',
                                      semanticsLabel: context.l10n.imageCount(item.pages),
                                      style: const TextStyle(color: Colors.white, fontSize: 12),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        title,
                        const SizedBox(height: 4),
                        LayoutBuilder(
                          builder: (context, box) => Row(
                            children: [
                              Expanded(child: subtitle),
                              if (prefs.on(Option.showStats) &&
                                  prefs.on(Option.showViews) &&
                                  item.views > 0 &&
                                  box.maxWidth >= MediaQuery.textScalerOf(context).scale(116)) ...[
                                const SizedBox(width: 4),
                                Icon(
                                  Icons.visibility_outlined,
                                  color: c.onSurfaceVariant,
                                  size: 14,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  context.l10n.countText(item.views),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: meta,
                                  semanticsLabel: context.l10n.viewCount(item.views),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              )
            : LayoutBuilder(
                builder: (context, box) {
                  final size = directoryCoverSize(box.maxWidth, tv: tv);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(channel ? 18 : 12),
                          child: SizedBox.square(dimension: size, child: cover),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              title,
                              if (!masked &&
                                  item.description.isNotEmpty &&
                                  item.description != item.title)
                                Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    item.description,
                                    style: meta,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              const SizedBox(height: 4),
                              subtitle,
                            ],
                          ),
                        ),
                        if (box.maxWidth > 270)
                          Icon(Icons.chevron_right_rounded, color: c.onSurfaceVariant, size: 20),
                      ],
                    ),
                  );
                },
              ),
      ),
    );
  }
}
