import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../data/unread.dart';
import '../domain/content.dart';
import '../l10n/strings.dart';

class UnreadBadge extends StatelessWidget {
  const UnreadBadge({required this.child, this.feed, this.count, this.inline = false, super.key});
  final Widget child;
  final Feed? feed;
  final int? count;
  final bool inline;
  @override
  Widget build(BuildContext context) {
    final mode = context.select<Preferences, int>((p) => p.value(Choice.messageBadge));
    final value = count ?? context.select<Unread?, int>((s) => s?.count(feed) ?? 0);
    if (value <= 0 || mode == 0 && count == null) return child;
    final numbered = count != null || mode == 2;
    final colors = Theme.of(context).colorScheme;
    final badge = Badge(
      backgroundColor: colors.error,
      textColor: colors.onError,
      smallSize: inline ? 8 : 10,
      largeSize: 18,
      alignment: AlignmentDirectional.topEnd,
      offset: count == null ? const Offset(4, -4) : const Offset(3, 0),
      label: numbered ? ExcludeSemantics(child: Text(value > 99 ? '99+' : '$value')) : null,
      child: inline ? null : child,
    );
    return Semantics(
      label: numbered ? '${context.l10n.unread} $value' : context.l10n.notificationsUnread,
      child: inline
          ? Row(mainAxisSize: MainAxisSize.min, children: [child, const SizedBox(width: 5), badge])
          : badge,
    );
  }
}
