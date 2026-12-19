import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/accounts.dart';
import '../domain/content.dart';
import '../domain/content_link.dart';
import '../l10n/strings.dart';
import 'community.dart';
import 'core.dart';

/// Shared by the post body and the comment thread. The page owns all mutations.
class PostActionBar extends StatelessWidget {
  const PostActionBar({
    required this.liked,
    required this.saved,
    required this.likes,
    required this.onLike,
    required this.onSave,
    required this.onComment,
    this.commentLabel,
    required this.onShare,
    super.key,
  });

  final bool liked, saved;
  final int likes;
  final VoidCallback? onLike, onSave, onShare;
  final VoidCallback onComment;
  final String? commentLabel;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final c = Theme.of(context).colorScheme;
    final scale = MediaQuery.textScalerOf(context);
    final like = liked ? l.liked : l.like;
    final save = saved ? l.favorited : l.favorite;
    final count = l.countText(likes);
    return BottomAppBar(
      height: scale.scale(14).clamp(14.0, 26.0) + 54,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth;
              final showCount = width >= 140 + scale.scale(138);
              final showLabels = width >= 140 + scale.scale(210);
              Widget action(
                String label,
                IconData icon,
                VoidCallback? onTap, {
                String? caption,
                bool selected = false,
              }) {
                final color = selected ? c.primary : c.onSurfaceVariant;
                if (caption == null) {
                  return IconButton(
                    tooltip: label,
                    onPressed: onTap,
                    color: color,
                    icon: Icon(icon),
                  );
                }
                return Tooltip(
                  message: label,
                  excludeFromSemantics: true,
                  child: TextButton.icon(
                    onPressed: onTap,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor: color,
                      minimumSize: const Size(48, 48),
                    ),
                    icon: Icon(icon, size: 22),
                    label: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: width * .16),
                      child: Text(
                        caption,
                        semanticsLabel: label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                );
              }

              return Row(
                children: [
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, prompt) {
                        if (prompt.maxWidth < 57 + scale.scale(66)) {
                          return IconButton.filledTonal(
                            tooltip: commentLabel ?? l.writeComment,
                            onPressed: onComment,
                            icon: const Icon(Icons.edit_outlined),
                          );
                        }
                        return FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            alignment: Alignment.centerLeft,
                            minimumSize: const Size(0, 48),
                            foregroundColor: c.onSurfaceVariant,
                            backgroundColor: c.surface,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 19),
                          label: Text(
                            commentLabel ?? l.writeComment,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: onComment,
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 6),
                  action(
                    '$like $count',
                    liked ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                    onLike,
                    selected: liked,
                    caption: showCount
                        ? (likes > 0
                              ? count
                              : showLabels
                              ? like
                              : null)
                        : null,
                  ),
                  action(
                    save,
                    saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
                    onSave,
                    selected: saved,
                    caption: showLabels ? save : null,
                  ),
                  if (onShare != null)
                    action(
                      l.share,
                      Icons.share_outlined,
                      onShare,
                      caption: width >= 240 + scale.scale(280) ? l.share : null,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

enum _Action { copy, link, report }

class PostMenu extends StatelessWidget {
  const PostMenu(this.item, {this.showBody = true, super.key});
  final Entry item;
  final bool showBody;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final link = ContentLink.of(item.kind, item.id);
    final body = [item.title, item.description].join('\n').trim();
    final options = <(_Action, IconData, String)>[
      if (showBody && item.kind == Kind.post && body.isNotEmpty)
        (_Action.copy, Icons.copy_rounded, l.copyBody),
      if (link != null) (_Action.link, Icons.link_rounded, l.copyLink),
      if (!item.owned && (int.tryParse(item.id) ?? 0) > 0)
        (_Action.report, Icons.flag_outlined, l.reportContent),
    ];
    if (options.isEmpty) return const SizedBox.shrink();
    return PopupMenuButton<_Action>(
      tooltip: l.moreActions,
      icon: const Icon(Icons.more_horiz_rounded),
      itemBuilder: (_) => [
        for (final (value, icon, text) in options)
          PopupMenuItem(
            value: value,
            child: Row(
              children: [
                Icon(icon, size: 20),
                const SizedBox(width: 12),
                Flexible(child: Text(text)),
              ],
            ),
          ),
      ],
      onSelected: (value) async {
        if (value == _Action.report) {
          await reportContent(
            context,
            item.kind == Kind.video ? ReportKind.video : ReportKind.post,
            item.id,
          );
          return;
        }
        final copyBody = value == _Action.copy;
        await Clipboard.setData(ClipboardData(text: copyBody ? body : link!.url.toString()));
        if (context.mounted) toast(context, copyBody ? l.bodyCopied : l.linkCopied);
      },
    );
  }
}
