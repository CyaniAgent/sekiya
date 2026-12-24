import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'level_badge.dart';
import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/inline_images.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import 'login.dart';
import 'browse.dart';
import 'core.dart';
import 'post_actions.dart';
import 'motion.dart';
import 'gallery.dart';
import 'member.dart';
import 'member_actions.dart';
import 'inline_body.dart';
import '../domain/content_link.dart';
import 'share.dart';

class TimelineTile extends StatelessWidget {
  const TimelineTile(this.item, {required this.open, this.autofocus = false, super.key});
  final Entry item;
  final ValueChanged<Object?> open;
  final bool autofocus;

  Future<void> _like(BuildContext context) async {
    if (!context.read<Accounts>().signedIn) {
      await signIn(context);
      return;
    }
    final shelf = context.read<Shelf>();
    if (!shelf.beginLike(item)) return;
    final session = context.read<Accounts>().sessionVersion;
    try {
      final result = await context.read<Library>().toggleLike(item, current: shelf.likeOf(item));
      shelf.endLike(item, liked: result.liked, count: result.count);
    } on Exception catch (error) {
      shelf.endLike(item);
      if (context.mounted && context.read<Accounts>().sessionVersion == session) {
        toast(context, context.l10n.interactionIssue(errorText(error), favorite: false));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final (reaction, busy) = context.select<Shelf, (({bool liked, int count})?, bool)>(
      (s) => (s.likeOf(item), s.liking(item)),
    );
    final liked = reaction?.liked ?? item.liked;
    final prefs = context.watch<Preferences>();
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final hide =
        item.sensitive &&
        prefs.on(item.kind == Kind.post ? Option.hideSensitivePosts : Option.blockSensitive);
    final author = item.author.isNotEmpty
        ? item.author
        : item.uid.isEmpty
        ? context.l10n.anonymous
        : context.l10n.accountNumber(item.uid);
    final video = item.kind == Kind.video;
    final tag = video && !hide ? origin(context, item.key) : null;
    final avatarTag = origin(context, 'author:${item.uid}');
    final inline = InlineImages(item.description);
    final message = inline
        .preview(marker: '')
        .trim()
        .replaceAllMapped(
          RegExp(r'\[([^\]]+)\]\((https?://[^)]*)\)'),
          (m) => ContentLink.parse(m[2]!) == null ? m[1]! : m[0]!,
        )
        .replaceAll(RegExp(r'^#{1,6}\s+', multiLine: true), '')
        .replaceAllMapped(RegExp(r'\\([!*_#`~\[\]()])'), (m) => m[1]!)
        .replaceAll(RegExp(r'\s*\n\s*'), '\n')
        .trim();
    final images = {
      ...inline.urls,
      ...item.attachments,
      if (item.attachments.isEmpty && !inline.hasImages && item.cover.isNotEmpty) item.cover,
    }.toList();
    void openActions() => showPostActions(context, item, showBody: !hide);
    final card = Material(
      color: c.surface,
      child: InkWell(
        enableFeedback: false,
        onTap: context.touchAction(() => open(tag)),
        onLongPress: openActions,
        onSecondaryTap: openActions,
        autofocus: autofocus,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            prefs.tv ? 22 : 16,
            10,
            prefs.tv ? 22 : 16,
            prefs.on(Option.showStats) ? 0 : 12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: item.uid.isEmpty || prefs.tv
                    ? null
                    : context.touchAction(
                        () =>
                            openMember(context, item.uid, item.author, item.avatar, tag: avatarTag),
                      ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    children: [
                      Avatar(item.avatar, tag: avatarTag, size: prefs.tv ? 46 : 40),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    author,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      color: c.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (item.experience case final points?)
                                  Padding(
                                    padding: const EdgeInsets.only(left: 6),
                                    child: LevelBadge(points),
                                  ),
                              ],
                            ),
                            if (item.when.isNotEmpty && prefs.on(Option.showDate))
                              Text(
                                context.l10n.dateText(item.when),
                                semanticsLabel: item.when,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: c.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      if ((video || item.kind == Kind.image) &&
                          MediaQuery.textScalerOf(context).scale(14) < 20)
                        Icon(
                          video ? Icons.play_circle_outline_rounded : Icons.image_outlined,
                          color: c.onSurfaceVariant,
                        ),
                      FollowButton(item.uid, author),
                    ],
                  ),
                ),
              ),
              if (hide)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    children: [
                      Icon(Icons.visibility_off_outlined, color: c.onSurfaceVariant),
                      const SizedBox(width: 10),
                      Expanded(child: Text(context.l10n.sensitiveHidden)),
                    ],
                  ),
                )
              else ...[
                if (item.sensitive) ...[const SizedBox(height: 8), const SensitivePostLabel()],
                if (item.title.trim().isNotEmpty && !video)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      item.title.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                  ),
                if (message.isNotEmpty && message != item.title.trim() && !video)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: LinkedText(
                      message,
                      maxLines: prefs.value(Choice.postLines),
                      expandable: true,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: prefs.tv ? 17 : 15,
                        height: 1.55,
                      ),
                    ),
                  ),
                if (!video && images.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: PictureGrid(images, limit: prefs.value(Choice.postImages)),
                  ),
                if (video || item.videoId.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: LinkedVideo(item, tag: tag, interactive: !video && !prefs.tv),
                  ),
              ],
              if (prefs.on(Option.showStats))
                Row(
                  children: [
                    for (final (icon, count, unit, action, selected)
                        in <(IconData, int, String, VoidCallback, bool)>[
                          if (prefs.on(Option.showViews))
                            (
                              Icons.visibility_outlined,
                              item.views,
                              context.l10n.views,
                              () => open(tag),
                              false,
                            ),
                          if (video || item.kind == Kind.post)
                            (
                              Icons.mode_comment_outlined,
                              item.comments,
                              context.l10n.comments,
                              () => openEntry(context, item, tag: tag, showComments: true),
                              false,
                            ),
                          if ((video || item.kind == Kind.post) && prefs.on(Option.showLikes))
                            (
                              liked ? Icons.thumb_up_alt_rounded : Icons.thumb_up_alt_outlined,
                              reaction?.count ?? item.likes,
                              liked ? context.l10n.unlike : context.l10n.like,
                              () {
                                if (hide) {
                                  open(tag);
                                } else if (!busy) {
                                  _like(context);
                                }
                              },
                              liked,
                            ),
                        ])
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            foregroundColor: selected ? c.primary : c.onSurfaceVariant,
                            textStyle: theme.textTheme.bodySmall,
                          ),
                          onPressed: context.touchAction(action),
                          icon: Icon(icon, size: 17),
                          label: Text(
                            context.l10n.countText(count),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            semanticsLabel: '$unit $count',
                          ),
                        ),
                      ),
                    if (ContentLink.of(item.kind, item.id) case final link?)
                      Expanded(
                        child: TextButton.icon(
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            foregroundColor: c.onSurfaceVariant,
                            textStyle: theme.textTheme.bodySmall,
                          ),
                          onPressed: context.touchAction(
                            () => shareContent(context, link, item.title),
                          ),
                          icon: const Icon(Icons.share_outlined, size: 17),
                          label: Text(context.l10n.share, maxLines: 1),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.contextMenu): openActions,
        const SingleActivator(LogicalKeyboardKey.f10, shift: true): openActions,
      },
      child: card,
    );
  }
}

class SensitivePostLabel extends StatelessWidget {
  const SensitivePostLabel({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.tertiaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          child: Text(
            context.l10n.sensitive,
            style: theme.textTheme.labelSmall?.copyWith(color: colors.onTertiaryContainer),
          ),
        ),
      ),
    );
  }
}

class PictureGrid extends StatelessWidget {
  const PictureGrid(this.images, {this.limit = 9, super.key});
  final int limit;
  final List<String> images;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final n = math.min(images.length, limit);
      final group = origin(context, 'grid');
      final cols = n == 1
          ? 1
          : n == 2 || n == 4
          ? 2
          : 3;
      final width = math.min(box.maxWidth, n == 1 ? 420.0 : 500.0);
      final side = (width - (cols - 1) * 4) / cols;
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: width,
          child: Wrap(
            spacing: 4,
            runSpacing: 4,
            children: [
              for (int i = 0; i < n; i++)
                SizedBox(
                  width: side,
                  height: n == 1 ? side * .64 : side,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CoverOrigin(
                        images[i],
                        tag: (group, i, images[i]),
                        width: side,
                        radius: 14,
                        option: Option.heroGallery,
                        child: Photo(images[i], width: side),
                      ),
                      if (i == n - 1 && images.length > n)
                        ColoredBox(
                          color: Colors.black54,
                          child: Center(
                            child: Text(
                              '+${images.length - n}',
                              style: const TextStyle(color: Colors.white, fontSize: 18),
                            ),
                          ),
                        ),
                      Material(
                        color: Colors.transparent,
                        child: Semantics(
                          label: context.l10n.showImage(i + 1),
                          button: true,
                          child: InkWell(
                            onTap: () =>
                                openPhotos(context, images, index: i, group: group, visible: n),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
