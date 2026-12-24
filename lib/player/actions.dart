import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/content_link.dart';
import '../ui/core.dart';
import '../ui/downloads.dart';
import '../ui/login.dart';
import '../ui/local_page.dart';
import '../ui/share.dart';
import 'controls.dart';
import 'playback.dart';

Future<void> engageVideo(BuildContext context, {required bool favorite}) async {
  final p = context.read<Playback>();
  if (!context.read<Accounts>().signedIn) {
    await signIn(context);
    return;
  }
  final issue = await p.engage(favorite);
  if (issue != null && context.mounted) {
    toast(context, context.l10n.interactionIssue(issue, favorite: favorite));
  }
}

class FullscreenActions extends StatelessWidget {
  const FullscreenActions(this.item, {super.key});
  final Entry item;

  @override
  Widget build(BuildContext context) {
    final p = context.read<Playback>();
    context.select<Playback, Record>(
      (p) => (p.liked, p.favorited, p.favoriting, p.line, p.details),
    );
    final link = p.details?.downloadSource(p.line);
    final colors = Theme.of(context).colorScheme;
    final active = colors.brightness == Brightness.dark ? colors.primary : colors.inversePrimary;
    final actions = context.watch<Preferences>().fullscreenShortcuts;
    final saved = context.select<Shelf, bool>((shelf) => shelf.contains(item));
    final liking = context.select<Shelf, bool>((shelf) => shelf.liking(item));
    final page = ContentLink.of(item.kind, item.id);
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        for (final action in actions)
          switch (action) {
            FullscreenShortcut.like => PlayerControlButton(
              label: p.liked ? context.l10n.unlike : context.l10n.like,
              onPressed: liking ? null : () => engageVideo(context, favorite: false),
              iconSize: 20,
              child: Icon(
                p.liked ? Icons.thumb_up_rounded : Icons.thumb_up_outlined,
                color: p.liked ? active : Colors.white,
              ),
            ),
            FullscreenShortcut.favorite => PlayerControlButton(
              label: p.favorited ? context.l10n.removeFavorite : context.l10n.favorite,
              onPressed: p.favoriting ? null : () => engageVideo(context, favorite: true),
              iconSize: 22,
              child: Icon(
                p.favorited ? Icons.star_rounded : Icons.star_border_rounded,
                color: p.favorited ? active : Colors.white,
              ),
            ),
            FullscreenShortcut.watchLater => PlayerControlButton(
              label: saved ? context.l10n.removeSaved : context.l10n.saveForLater,
              onPressed: () => context.read<Shelf>().toggle(item),
              iconSize: 21,
              child: Icon(
                saved ? Icons.watch_later_rounded : Icons.watch_later_outlined,
                color: saved ? active : Colors.white,
              ),
            ),
            FullscreenShortcut.download when !kIsWeb && link != null => DownloadButton(
              item,
              link,
              compact: true,
              onManage: () => openPage<void>(context, const LocalPage(LocalList.offline)),
            ),
            FullscreenShortcut.share when page != null => PlayerControlButton(
              label: context.l10n.share,
              onPressed: () => shareContent(context, page, item.title),
              iconSize: 20,
              child: const Icon(Icons.share_outlined),
            ),
            _ => const SizedBox.shrink(),
          },
      ],
    );
  }
}
