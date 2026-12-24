import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/strings.dart';
import '../domain/content.dart';
import '../domain/content_link.dart';
import 'core.dart';
import 'motion.dart';

Future<void> shareContent(BuildContext context, ContentLink link, String title) async {
  final box = context.findRenderObject();
  final anchor = box is RenderBox && box.hasSize ? box.localToGlobal(Offset.zero) & box.size : null;
  final url = link.url.toString();
  final send = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(
              title.isEmpty ? context.l10n.link(link) : title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(url, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          ListTile(
            leading: const Icon(Icons.ios_share_rounded),
            title: Text(context.l10n.systemShare),
            onTap: sheet.touchAction(() => Navigator.pop(sheet, true)),
          ),
          ListTile(
            leading: const Icon(Icons.link_rounded),
            title: Text(context.l10n.copyLink),
            onTap: sheet.touchAction(() => Navigator.pop(sheet, false)),
          ),
        ],
      ),
    ),
  );
  if (send == null || !context.mounted) return;
  if (send) {
    try {
      await SharePlus.instance.share(
        ShareParams(text: url, subject: title, sharePositionOrigin: anchor),
      );
      return;
    } on Exception {
      if (!context.mounted) return;
      toast(context, context.l10n.shareFailed);
      return;
    }
  }
  await Clipboard.setData(ClipboardData(text: url));
  if (context.mounted) toast(context, context.l10n.linkCopied);
}

class ShareButton extends StatelessWidget {
  const ShareButton(this.item, {super.key});
  final Entry item;

  @override
  Widget build(BuildContext context) {
    final link = ContentLink.of(item.kind, item.id);
    if (link == null) return const SizedBox.shrink();
    return IconButton(
      tooltip: context.l10n.share,
      icon: const Icon(Icons.share_outlined, size: 21),
      onPressed: context.touchAction(() => shareContent(context, link, item.title)),
    );
  }
}
