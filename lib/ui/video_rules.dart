import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import 'core.dart';

extension on BlockType {
  String title(BuildContext context) => switch (this) {
    BlockType.keyword => context.l10n.titleKeyword,
    BlockType.author => context.l10n.creator,
    BlockType.video => context.l10n.individualVideo,
  };
  String prompt(BuildContext context) => switch (this) {
    BlockType.keyword => context.l10n.enterKeyword,
    BlockType.author => context.l10n.enterCreatorId,
    BlockType.video => context.l10n.enterVideoNumber,
  };
  String describe(BuildContext context, String key) => switch (this) {
    BlockType.keyword => key,
    BlockType.author => context.l10n.accountNumber(key),
    BlockType.video => 'OV$key',
  };
}

Future<void> blockVideo(
  BuildContext context,
  BlockType type, {
  String? value,
  String label = '',
  bool remove = false,
}) async {
  final shelf = context.read<Shelf>();
  final raw =
      value ??
      await inputText(context, type.prompt(context), max: type == BlockType.keyword ? 100 : 25);
  if (!context.mounted || raw == null || shelf != context.read<Shelf>()) return;
  final key = VideoRules.normalize(type, raw);
  if (key.isEmpty) {
    toast(context, context.l10n.promptRequired(type.prompt(context)));
    return;
  }
  if (!shelf.changeRule(type, key, label: label, remove: remove)) {
    if (!remove) toast(context, context.l10n.duplicateRule);
    return;
  }
  final name = label.isEmpty ? type.describe(context, key) : label;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        persist: false,
        content: Text(
          '${remove ? context.l10n.unblocked : context.l10n.blocked} · $name',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        action: SnackBarAction(
          label: context.l10n.undo,
          onPressed: () {
            shelf.changeRule(type, key, label: label, remove: !remove);
          },
        ),
      ),
    );
}

class VideoRulesPage extends StatelessWidget {
  const VideoRulesPage({super.key});
  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<Shelf>();
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.videoFilters)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                Text(
                  context.l10n.blockHelp,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.55,
                  ),
                ),
                for (final type in BlockType.values) ...[
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(type.title(context), style: theme.textTheme.titleMedium),
                      ),
                      TextButton.icon(
                        onPressed: () => blockVideo(context, type),
                        icon: const Icon(Icons.add),
                        label: Text(context.l10n.addRule(type.title(context))),
                      ),
                    ],
                  ),
                  Material(
                    color: theme.colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(18),
                    child: Column(
                      children: [
                        if (shelf.rules.entries(type).isEmpty)
                          ListTile(
                            title: Text(
                              context.l10n.noRules(type.title(context)),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        for (final row in shelf.rules.entries(type).entries)
                          ListTile(
                            title: SelectionArea(
                              child: Text(
                                row.value.isEmpty ? type.describe(context, row.key) : row.value,
                              ),
                            ),
                            subtitle: row.value.isEmpty
                                ? null
                                : SelectionArea(child: Text(type.describe(context, row.key))),
                            trailing: IconButton(
                              tooltip: context.l10n.unblock,
                              icon: const Icon(Icons.remove_circle_outline_rounded),
                              onPressed: () => blockVideo(
                                context,
                                type,
                                value: row.key,
                                label: row.value,
                                remove: true,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
