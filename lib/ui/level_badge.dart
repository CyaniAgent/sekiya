import 'package:material_ui/material_ui.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart' show UserLevel;

import '../l10n/strings.dart';

class LevelBadge extends StatelessWidget {
  const LevelBadge(this.points, {this.expanded = false, super.key});
  final int points;
  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final level = UserLevel.fromExperience(points);
    final next = level.next;
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final info = [
      context.l10n.levelPoints(points < 0 ? 0 : points),
      if (next != null) context.l10n.nextLevel(next.minimum - (points < 0 ? 0 : points)),
    ].join(' · ');
    final badge = DecoratedBox(
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        child: Text(
          level.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onTertiaryContainer,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
    if (!expanded) return Tooltip(message: info, child: badge);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 4,
      children: [
        badge,
        Text(info, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
      ],
    );
  }
}
