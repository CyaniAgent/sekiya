import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

/// Locates a quote in one reversed, newest-first, lazily built chat list.
class ChatQuoteLocator {
  final anchor = GlobalKey();
  int? target;
  int _operation = 0;

  void cancel() => _operation++;

  Widget watchScroll(Widget child) => NotificationListener<UserScrollNotification>(
    onNotification: (notification) {
      if (notification.depth == 0 && notification.direction != ScrollDirection.idle) cancel();
      return false;
    },
    child: child,
  );

  Future<void> reveal({
    required int id,
    required int source,
    required ScrollController scroll,
    required bool Function() active,
    required bool Function() contains,
    required VoidCallback rebuild,
    required VoidCallback unavailable,
    required Duration duration,
    Future<bool> Function()? loadEarlier,
  }) async {
    final operation = ++_operation;
    bool current() => operation == _operation && active();
    if (!current() || !scroll.hasClients) return;
    for (var i = 0; !contains() && loadEarlier != null && i < 8; i++) {
      final loaded = await loadEarlier();
      if (!current()) return;
      if (!loaded) break;
    }
    if (!contains()) {
      unavailable();
      return;
    }
    target = id;
    rebuild();
    final start = scroll.offset;
    // Variable-height rows cannot be located by an estimated pixel offset.
    // Small viewport steps lay out every intervening row without missing one.
    for (var i = 0; i < 100; i++) {
      await WidgetsBinding.instance.endOfFrame;
      if (!current() || !scroll.hasClients) return;
      if (!contains()) break;
      final position = scroll.position;
      if (anchor.currentContext?.findRenderObject() case final object?) {
        await position.ensureVisible(
          object,
          alignment: .42,
          duration: duration,
          curve: Curves.easeOutCubic,
        );
        return;
      }
      final step = position.viewportDimension * (id < source ? .75 : -.75);
      final next = (position.pixels + step).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      );
      if (next == position.pixels) break;
      position.jumpTo(next);
    }
    target = null;
    rebuild();
    final position = scroll.position;
    position.jumpTo(start.clamp(position.minScrollExtent, position.maxScrollExtent));
    unavailable();
  }
}

class ChatQuotePreview extends StatelessWidget {
  const ChatQuotePreview(this.text, {this.onTap, super.key});

  final String text;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Semantics(
        hint: onTap == null ? null : context.l10n.quotedMessage,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: chatBlockquotePadding,
            decoration: chatBlockquoteDecoration(context),
            child: Text(
              text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                decoration: onTap != null ? TextDecoration.underline : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const chatBlockquotePadding = EdgeInsets.symmetric(horizontal: 8, vertical: 4);

BoxDecoration chatBlockquoteDecoration(BuildContext context) => BoxDecoration(
  border: BorderDirectional(
    start: BorderSide(color: Theme.of(context).colorScheme.outline, width: 2),
  ),
);
