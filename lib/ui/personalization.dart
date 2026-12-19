import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'motion.dart';

void applyStyle(BuildContext context, Look look, {LookGroup? group, required String label}) {
  final prefs = context.read<Preferences>();
  final before = prefs.snapshot();
  prefs.applyLook(look, group: group);
  ScaffoldMessenger.of(context)
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        persist: false,
        content: Text(label),
        action: SnackBarAction(
          label: context.l10n.undo,
          onPressed: () => prefs.applyLook(before, group: group),
        ),
      ),
    );
}

Future<void> restoreSavedPreferences(BuildContext context) async {
  final saved = context.read<Preferences>().savedLooks;
  final name = await showDialog<String>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(context.l10n.restorePrevious),
      children: [
        for (final name in saved.keys)
          SimpleDialogOption(onPressed: () => Navigator.pop(dialog, name), child: Text(name)),
      ],
    ),
  );
  if (name != null && context.mounted) {
    applyStyle(context, saved[name]!, label: context.l10n.restored(name));
  }
}

class ChannelEditor extends StatelessWidget {
  const ChannelEditor({super.key});
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final active = prefs.channels;
    void move(int i, int dest) {
      final items = List.of(active);
      items.insert(dest, items.removeAt(i));
      prefs.setChannels(items);
      prefs.feedback();
    }

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.homeChannels)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 16),
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Text(context.l10n.homeChannelHint),
                ),
                for (final (index, feed) in active.indexed)
                  ListTile(
                    contentPadding: const EdgeInsets.only(left: 18, right: 6),
                    selected: feed == prefs.firstChannel,
                    title: Text(context.l10n.feed(feed)),
                    subtitle: feed == prefs.firstChannel ? Text(context.l10n.startPage) : null,
                    onTap: () => prefs.select(Choice.startTab, Feed.home.indexOf(feed)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: context.l10n.moveUpName(context.l10n.feed(feed)),
                          onPressed: index > 0 ? () => move(index, index - 1) : null,
                          icon: const Icon(Icons.keyboard_arrow_up_rounded),
                        ),
                        IconButton(
                          tooltip: context.l10n.moveDownName(context.l10n.feed(feed)),
                          onPressed: index + 1 < active.length
                              ? () => move(index, index + 1)
                              : null,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded),
                        ),
                        IconButton(
                          tooltip: context.l10n.hideName(context.l10n.feed(feed)),
                          onPressed: active.length == 1
                              ? null
                              : () => prefs.setChannels(List.of(active)..remove(feed)),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                      ],
                    ),
                  ),
                if (active.length < Feed.home.length) ...[
                  const Divider(height: 28),
                  for (final feed in Feed.home.where((f) => !active.contains(f)))
                    ListTile(
                      title: Text(context.l10n.feed(feed)),
                      trailing: const Icon(Icons.add_circle_outline_rounded),
                      onTap: () => prefs.setChannels([...active, feed]),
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
