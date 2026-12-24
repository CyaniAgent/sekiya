import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'motion.dart';

/// Holds incoming rows above the reading position, without freezing deletions,
/// blocking changes, or paginated history. Inputs are sorted newest first.
class ChatReadingPosition {
  int? _newestSeen;

  bool get paused => _newestSeen != null;

  void update({required bool following, required int? newest}) {
    if (following) {
      _newestSeen = null;
    } else {
      _newestSeen ??= newest;
    }
  }

  int pending<T>(List<T> rows, int Function(T) id) {
    final boundary = _newestSeen;
    if (boundary == null) return 0;
    final index = rows.indexWhere((row) => id(row) <= boundary);
    return index < 0 ? rows.length : index;
  }
}

class ChatLatestButton extends StatelessWidget {
  const ChatLatestButton({required this.pending, required this.onPressed, super.key});

  final int pending;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    const icon = Icon(Icons.arrow_downward_rounded);
    return pending == 0
        ? IconButton.filledTonal(
            tooltip: l.latestMessage,
            onPressed: context.touchAction(onPressed),
            icon: icon,
          )
        : Semantics(
            liveRegion: true,
            child: Tooltip(
              message: l.latestMessage,
              child: FilledButton.tonalIcon(
                onPressed: context.touchAction(onPressed),
                icon: icon,
                label: Text(l.newChatMessages(pending)),
              ),
            ),
          );
  }
}
