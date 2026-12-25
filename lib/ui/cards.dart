import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../domain/content.dart';
import '../data/preferences.dart';
import '../data/accounts.dart';
import 'core.dart';
import 'community.dart';
import '../domain/content_link.dart';
import 'share.dart';
import 'motion.dart';
import 'video_cover.dart';
import 'video_rules.dart';
import 'inline_body.dart';

double videoTextHeight(Preferences prefs, TextScaler scale) {
  final below = !prefs.tv && prefs.showVideoCounts && !prefs.on(Option.overlayStats);
  return scale.scale(prefs.titleSize) * 1.42 * prefs.titleLines +
      (prefs.on(Option.showAuthor) ? scale.scale(prefs.tv ? 15 : 12) * 1.5 : 0) +
      (below ? scale.scale(11.5) * 1.5 : 0) +
      (prefs.tv ? 14 : 15);
}

double videoRowWidth(double width) => math.min(160.0, width * .43);

bool supportsVideoRow(Preferences prefs, TextScaler scale, double width) {
  final cover = videoRowWidth(width);
  return width - cover - 40 >= scale.scale(prefs.titleSize) * 5;
}

double videoTileHeight(
  Preferences prefs,
  TextScaler scale,
  double width, {
  required bool horizontal,
}) {
  final text = videoTextHeight(prefs, scale);
  return horizontal
      ? math.max(videoRowWidth(width) / prefs.cardRatio, text)
      : width / prefs.cardRatio + text;
}

/// Shared by content and its loading state so text settings cannot shift the cover.
class VideoCardLayout extends StatelessWidget {
  const VideoCardLayout({
    required this.horizontal,
    required this.cover,
    required this.title,
    this.author,
    this.counts,
    super.key,
  });

  final bool horizontal;
  final Widget cover, title;
  final Widget? author, counts;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final tv = prefs.tv;
    final colors = Theme.of(context).colorScheme;
    final reserveTitle = !tv && (horizontal || author == null && counts == null);
    return horizontal
        ? LayoutBuilder(
            builder: (context, constraints) {
              final width = videoRowWidth(constraints.maxWidth);
              return Row(
                children: [
                  SizedBox(
                    width: width,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(prefs.cardRadius),
                      child: cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Padding(
                            padding: EdgeInsets.only(right: reserveTitle ? 30 : 0),
                            child: title,
                          ),
                        ),
                        if (author case final author?) ...[
                          const SizedBox(height: 5),
                          Padding(padding: const EdgeInsets.only(right: 30), child: author),
                        ],
                        if (counts case final counts?)
                          Padding(padding: const EdgeInsets.only(right: 30), child: counts),
                      ],
                    ),
                  ),
                ],
              );
            },
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cover,
              Expanded(
                child: Padding(
                  padding: tv
                      ? const EdgeInsets.fromLTRB(8, 9, 8, 2)
                      : const EdgeInsets.fromLTRB(7, 5, 6, 5),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: reserveTitle ? 27 : 0),
                          child: title,
                        ),
                      ),
                      if (counts case final counts?)
                        Padding(
                          padding: EdgeInsets.only(right: author != null ? 0 : 27),
                          child: counts,
                        ),
                      if (author case final author?)
                        Row(
                          children: [
                            if (tv) ...[
                              Icon(
                                Icons.person_outline_rounded,
                                size: 16,
                                color: colors.onSurfaceVariant,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Expanded(child: author),
                            if (!tv) const SizedBox(width: 27),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
  }
}

class VideoTile extends StatefulWidget {
  const VideoTile(
    this.item, {
    required this.open,
    required this.ratio,
    this.horizontal = false,
    this.preview,
    this.showOverlay = true,
    this.removeSaved,
    this.node,
    this.onFocused,
    this.autofocus = false,
    super.key,
  });
  final Entry item;
  final double ratio;
  final Widget? preview;
  final FocusNode? node;
  final ValueChanged<Object?> open;
  final VoidCallback? onFocused;
  final VoidCallback? removeSaved;
  final bool autofocus, showOverlay, horizontal;
  @override
  State<VideoTile> createState() => _VideoTileState();
}

class _VideoTileState extends State<VideoTile> {
  bool focused = false;
  Timer? _confirm;

  @override
  void dispose() {
    _confirm?.cancel();
    super.dispose();
  }

  KeyEventResult _remote(KeyEvent event, Object? tag) {
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.contextMenu || key == LogicalKeyboardKey.info) {
      if (event is KeyDownEvent) _menu(context, widget.item);
    } else if (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter) {
      if (event is KeyDownEvent) {
        _confirm?.cancel();
        _confirm = Timer(const Duration(milliseconds: 550), () {
          _confirm = null;
          if (mounted && focused && ModalRoute.isCurrentOf(context) == true) {
            _menu(context, widget.item);
          }
        });
      } else if (event is KeyUpEvent && _confirm != null) {
        _confirm!.cancel();
        _confirm = null;
        widget.open(tag);
      }
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  void _focus(bool v) {
    if (!v) {
      _confirm?.cancel();
      _confirm = null;
    }
    setState(() => focused = v);
    if (v) {
      widget.onFocused?.call();
      if (widget.node != null) return;
      Scrollable.ensureVisible(
        context,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: context.read<Preferences>().timing(context, 140),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final tv = prefs.tv;
    final item = widget.item;
    final colors = Theme.of(context).colorScheme;
    final showStats = prefs.showVideoCounts;
    final overlay = tv || prefs.on(Option.overlayStats);
    final showAuthor = prefs.on(Option.showAuthor);
    final tag = item.sensitive && prefs.on(Option.blockSensitive)
        ? null
        : origin(context, item.key);
    final cover = VideoCover(
      tag: tag,
      preview: widget.preview,
      repairSaved: widget.removeSaved != null,
      item: item,
      ratio: widget.ratio,
      focused: tv && focused,
      overlay: overlay,
      showStats: prefs.on(Option.showStats) && widget.showOverlay,
      tv: tv,
    );
    final title = Text(
      item.title,
      maxLines: prefs.titleLines,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: tv && focused ? colors.primary : colors.onSurface,
        fontSize: prefs.titleSize,
        fontWeight: tv || prefs.on(Option.boldTitles) ? FontWeight.w600 : FontWeight.w400,
        height: 1.38,
      ),
    );
    final author = Text(
      item.author.isNotEmpty
          ? item.author
          : item.uid.isEmpty
          ? ''
          : context.l10n.accountNumber(item.uid),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(fontSize: tv ? 15 : 12, height: 1.45, color: colors.onSurfaceVariant),
    );
    final body = InkWell(
      enableFeedback: false,
      focusNode: widget.node,
      autofocus: widget.autofocus,
      focusColor: tv ? Colors.transparent : null,
      onFocusChange: _focus,
      onTap: context.touchAction(() => widget.open(tag)),
      onLongPress: () => _menu(context, item),
      onSecondaryTap: () => _menu(context, item),
      child: VideoCardLayout(
        horizontal: widget.horizontal,
        cover: cover,
        title: title,
        author: showAuthor ? author : null,
        counts: !overlay && showStats
            ? VideoCounts(item: item, color: colors.onSurfaceVariant, date: true)
            : null,
      ),
    );
    if (tv) {
      return Focus(
        canRequestFocus: false,
        onKeyEvent: (_, event) => _remote(event, tag),
        child: Material(type: MaterialType.transparency, child: body),
      );
    }
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(prefs.cardRadius)),
      color: widget.horizontal ? Colors.transparent : null,
      margin: EdgeInsets.zero,
      elevation: widget.horizontal ? 0 : 1,
      shadowColor: Colors.transparent,
      surfaceTintColor: Theme.of(context).brightness == Brightness.dark
          ? colors.onSurfaceVariant
          : null,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          body,
          Positioned(
            right: 0,
            bottom: 0,
            child: widget.removeSaved == null
                ? _MoreButton(onPressed: () => _menu(context, item, TouchStrength.light))
                : IconButton(
                    tooltip: context.l10n.remove,
                    alignment: Alignment.bottomRight,
                    padding: const EdgeInsets.fromLTRB(0, 0, 4, 4),
                    iconSize: 20,
                    icon: const Icon(Icons.remove_circle_outline_rounded),
                    onPressed: context.touchAction(widget.removeSaved),
                  ),
          ),
        ],
      ),
    );
  }

  void _menu(BuildContext context, Entry item, [TouchStrength strength = TouchStrength.medium]) {
    context.touch(strength);
    final shelf = context.read<Shelf>();
    final tv = context.read<Preferences>().tv;
    final route = Navigator.of(context).context;
    final safeContext = Scaffold.maybeOf(context)?.context ?? route;
    void block(BlockType type, {String? value, String label = ''}) {
      if (!safeContext.mounted || !context.mounted || context.read<Shelf>() != shelf) return;
      blockVideo(safeContext, type, value: value, label: label);
    }

    Widget actions(BuildContext ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            autofocus: tv,
            leading: const Icon(Icons.play_circle_outline),
            title: Text(item.kind == Kind.live ? context.l10n.enterRoom : context.l10n.open),
            onTap: () {
              ctx.touch();
              Navigator.pop(ctx);
              widget.open(null);
            },
          ),
          ListTile(
            leading: const Icon(Icons.watch_later_outlined),
            title: Text(
              shelf.contains(item) ? context.l10n.removeSaved : context.l10n.addToWatchLater,
            ),
            onTap: () {
              ctx.touch();
              Navigator.pop(ctx);
              if (widget.removeSaved case final remove?) {
                remove();
              } else {
                shelf.toggle(item);
              }
            },
          ),
          if (ContentLink.of(item.kind, item.id) case final link?)
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: Text(context.l10n.share),
              onTap: () {
                ctx.touch();
                Navigator.pop(ctx);
                if (context.mounted) shareContent(context, link, item.title);
              },
            ),
          ListTile(
            leading: const Icon(Icons.copy_rounded),
            title: Text(context.l10n.copyTitle),
            onTap: () async {
              ctx.touch();
              Navigator.pop(ctx);
              await Clipboard.setData(ClipboardData(text: item.title));
              if (safeContext.mounted) toast(safeContext, context.l10n.titleCopied);
            },
          ),
          if (item.kind == Kind.video) ...[
            const Divider(indent: 16, endIndent: 16),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(context.l10n.reportContent),
              onTap: () {
                ctx.touch();
                Navigator.pop(ctx);
                if (context.mounted) reportContent(context, ReportKind.video, item.id);
              },
            ),
            ListTile(
              leading: const Icon(Icons.visibility_off_outlined),
              title: Text(context.l10n.blockVideo),
              onTap: () {
                ctx.touch();
                Navigator.pop(ctx);
                block(BlockType.video, value: item.id, label: item.title);
              },
            ),
            if ((int.tryParse(item.uid) ?? 0) > 0 && item.uid != shelf.owner)
              ListTile(
                leading: const Icon(Icons.person_off_outlined),
                title: Text(context.l10n.blockCreator),
                subtitle: Text(
                  item.author.isEmpty ? context.l10n.accountNumber(item.uid) : item.author,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  ctx.touch();
                  Navigator.pop(ctx);
                  block(BlockType.author, value: item.uid, label: item.author);
                },
              ),
            ListTile(
              leading: const Icon(Icons.filter_alt_outlined),
              title: Text(context.l10n.blockKeyword),
              onTap: () {
                ctx.touch();
                Navigator.pop(ctx);
                block(BlockType.keyword);
              },
            ),
          ],
        ],
      ),
    );
    if (tv) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 20),
          content: Focus(
            canRequestFocus: false,
            onKeyEvent: (_, event) =>
                event is KeyRepeatEvent &&
                    (event.logicalKey == LogicalKeyboardKey.select ||
                        event.logicalKey == LogicalKeyboardKey.enter)
                ? KeyEventResult.handled
                : KeyEventResult.ignored,
            child: SizedBox(width: 440, child: actions(ctx)),
          ),
        ),
      );
    } else {
      showModalBottomSheet<void>(context: context, showDragHandle: true, builder: actions);
    }
  }
}

/// Keep the dots on the author line, independent of the touch target.
class _MoreButton extends StatefulWidget {
  const _MoreButton({required this.onPressed});
  final VoidCallback onPressed;
  @override
  State<_MoreButton> createState() => _MoreButtonState();
}

class _MoreButtonState extends State<_MoreButton> {
  final _states = WidgetStatesController();

  @override
  void dispose() {
    _states.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return Semantics(
      label: context.l10n.moreActions,
      child: SizedBox.square(
        dimension: 48,
        child: IconButton(
          statesController: _states,
          onPressed: widget.onPressed,
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            visualDensity: VisualDensity.standard,
            overlayColor: Colors.transparent,
            alignment: Alignment.bottomRight,
          ),
          icon: ValueListenableBuilder(
            valueListenable: _states,
            builder: (context, states, child) {
              final focused = states.contains(WidgetState.focused);
              final pressed = states.contains(WidgetState.pressed);
              final hovered = states.contains(WidgetState.hovered);
              return AnimatedContainer(
                duration: context.read<Preferences>().timing(context, 110),
                width: 25,
                height: 27,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: c.onSurface.withValues(
                    alpha: pressed
                        ? .12
                        : hovered
                        ? .06
                        : 0,
                  ),
                  border: focused ? Border.all(color: c.primary, width: 1.5) : null,
                ),
                child: child,
              );
            },
            child: Icon(Icons.more_vert_rounded, size: 19, color: c.onSurfaceVariant),
          ),
        ),
      ),
    );
  }
}

double entryCoverWidth(double width, {required bool tv}) =>
    (width * .31).clamp(48.0, tv ? 170.0 : 124.0);

class EntryRow extends StatelessWidget {
  const EntryRow(
    this.item, {
    this.open,
    this.autofocus = false,
    this.caption,
    this.detail,
    this.progress,
    this.showDuration = false,
    this.badge,
    this.trailing,
    super.key,
  });
  final Entry item;
  final Widget? trailing;
  final String? caption, detail;
  final double? progress;
  final bool showDuration;
  final Widget? badge;
  final ValueChanged<Object?>? open;
  final bool autofocus;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final hide = item.sensitive && context.watch<Preferences>().on(Option.blockSensitive);
    if (item.kind == Kind.comment || item.kind == Kind.message) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (item.avatar.isNotEmpty || item.kind == Kind.comment) ...[
              Avatar(item.avatar, size: 34),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (item.title.isNotEmpty)
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(color: c.primary),
                    ),
                  if (item.description.isNotEmpty || hide)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: InlineBody(
                        hide ? context.l10n.sensitiveHidden : item.description,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.55),
                      ),
                    ),
                  if (item.when.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        item.when,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: c.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final visual = item.kind != Kind.user;
    final tag = hide ? null : origin(context, item.key);
    final subtitle = [
      if (item.author.isNotEmpty && item.author != item.title) item.author,
      if (!visual && item.uid.isNotEmpty) context.l10n.accountNumber(item.uid),
      if (item.when.isNotEmpty) item.when,
    ].join(' · ');
    final theme = Theme.of(context);
    final secondary =
        caption ??
        [
          if (subtitle.isNotEmpty) subtitle,
          if (item.description.isNotEmpty && !hide) item.description,
        ].join(' · ');
    final info = detail ?? '';
    final tv = context.read<Preferences>().tv;
    final textStyle = theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant);
    return InkWell(
      autofocus: autofocus,
      onTap: open == null ? null : () => open!(tag),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, tv ? 14 : 10, trailing != null ? 2 : 14, tv ? 14 : 10),
        child: LayoutBuilder(
          builder: (context, box) {
            final width = entryCoverWidth(box.maxWidth, tv: tv);
            final compact = box.maxWidth < 270 || MediaQuery.textScalerOf(context).scale(14) > 19;
            return Row(
              children: [
                if (visual)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: width,
                      height: width * .625,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CoverOrigin(
                            item.cover,
                            tag: item.playable || item.kind == Kind.image ? tag : null,
                            width: width,
                            option: item.kind == Kind.live
                                ? Option.heroLive
                                : item.kind == Kind.image
                                ? Option.heroGallery
                                : Option.heroVideo,
                            radius: 10,
                            child: Photo(
                              hide ? '' : item.cover,
                              width: width,
                              icon: hide
                                  ? Icons.visibility_off_outlined
                                  : switch (item.kind) {
                                      Kind.video || Kind.live => Icons.play_circle_outline,
                                      Kind.post => Icons.article_outlined,
                                      Kind.channel => Icons.tag_rounded,
                                      _ => Icons.collections_outlined,
                                    },
                            ),
                          ),
                          if (showDuration && item.duration > 0)
                            Positioned(
                              bottom: 6,
                              right: 6,
                              left: 6,
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: CoverLabel(durationLabel(item.duration)),
                                ),
                              ),
                            ),
                          if (progress != null)
                            Align(
                              alignment: Alignment.bottomLeft,
                              child: LinearProgressIndicator(value: progress, minHeight: 3),
                            ),
                        ],
                      ),
                    ),
                  )
                else
                  Avatar(item.avatar, size: tv ? 56 : 44, tag: tag),
                SizedBox(width: compact ? 8 : 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tv ? theme.textTheme.titleMedium : theme.textTheme.titleSmall,
                      ),
                      if (secondary.isNotEmpty || badge != null) ...[
                        const SizedBox(height: 4),
                        if (badge == null)
                          Text(
                            secondary,
                            maxLines: info.isEmpty ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyle,
                          )
                        else
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              badge!,
                              if (secondary.isNotEmpty) Text(secondary, style: textStyle),
                            ],
                          ),
                      ],
                      if (info.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(info, maxLines: 2, overflow: TextOverflow.ellipsis, style: textStyle),
                      ],
                    ],
                  ),
                ),
                if (trailing != null)
                  trailing!
                else if (!compact && !visual && open != null)
                  const Icon(Icons.chevron_right_rounded),
              ],
            );
          },
        ),
      ),
    );
  }
}
