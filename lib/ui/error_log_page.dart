import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/error_log.dart';
import '../l10n/strings.dart';
import 'core.dart';

class ErrorLogPage extends StatelessWidget {
  const ErrorLogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final log = ErrorLog.instance;
    final l = context.l10n;
    return ListenableBuilder(
      listenable: log,
      builder: (context, _) {
        final entries = log.entries;
        return Scaffold(
          appBar: AppBar(
            title: Text(l.errorLog),
            actions: [
              IconButton(
                tooltip: l.copy,
                icon: const Icon(Icons.copy_rounded),
                onPressed: entries.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: entries.join('\n')));
                        if (context.mounted) toast(context, l.copied);
                      },
              ),
              IconButton(
                tooltip: l.clear,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: entries.isEmpty
                    ? null
                    : () async {
                        if (await confirm(context, l.clearErrorsQuestion, l.clear)) log.clear();
                      },
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                  itemCount: entries.isEmpty ? 2 : entries.length + 1,
                  itemBuilder: (context, i) {
                    if (i == 0) {
                      return SwitchListTile(
                        title: Text(l.recordErrors),
                        subtitle: Text(l.errorLogHint),
                        value: log.enabled,
                        onChanged: log.setEnabled,
                      );
                    }
                    if (entries.isEmpty) return ListTile(title: Text(l.emptyErrors));
                    final row = entries[i - 1].split(' · ');
                    return ListTile(
                      title: Text(row.skip(1).join(' · ')),
                      subtitle: Text(row.first),
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
