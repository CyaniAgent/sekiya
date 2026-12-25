import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/app_updates.dart';
import '../data/preferences.dart';
import 'app_update_dialog.dart';
import 'core.dart';
import 'motion.dart';
import 'privacy_center.dart';

class AboutSekiya extends StatefulWidget {
  const AboutSekiya({super.key});

  @override
  State<AboutSekiya> createState() => _AboutSekiyaState();
}

class _AboutSekiyaState extends State<AboutSekiya> {
  String _version = '0.3.0';

  @override
  void initState() {
    super.initState();
    if (AppUpdates.supported) _readVersion();
  }

  Future<void> _readVersion() async {
    try {
      final app = await context.read<AppUpdates>().installed();
      if (mounted) setState(() => _version = app.version);
    } on Exception {
      // Keep the bundled version when package metadata is not available.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final prefs = context.watch<Preferences>();
    final tv = prefs.tv;
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.about)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 660),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 32, 18, 36),
              children: [
                Center(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      'web/icons/Icon-192.png',
                      width: 96,
                      height: 96,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Sekiya',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  [context.l10n.siteMotto, context.l10n.aboutSummary].join(' · '),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 30),
                Material(
                  color: c.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(22),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        autofocus: tv,
                        leading: Icon(Icons.tag_rounded, color: c.primary),
                        title: Text(context.l10n.appVersion),
                        subtitle: Text(
                          '$_version · ${tv ? context.l10n.tvEdition : context.l10n.standardEdition}',
                        ),
                        trailing: const Icon(Icons.copy_rounded, size: 18),
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(text: 'Sekiya $_version'));
                          if (context.mounted) toast(context, context.l10n.versionCopied);
                        },
                      ),
                      if (AppUpdates.supported) ...[
                        Divider(height: 2, thickness: 2, color: c.surface),
                        ListTile(
                          leading: Icon(Icons.system_update_rounded, color: c.primary),
                          title: Text(context.l10n.checkUpdates),
                          onTap: context.touchAction(() => checkForUpdates(context)),
                        ),
                        SwitchListTile(
                          title: Text(context.l10n.autoCheckUpdates),
                          subtitle: Text(context.l10n.autoCheckUpdatesHelp),
                          value: prefs.on(Option.autoCheckUpdates),
                          onChanged: context.touchChange(
                            (v) => prefs.toggle(Option.autoCheckUpdates, v),
                          ),
                        ),
                      ],
                      Divider(height: 2, thickness: 2, color: c.surface),
                      ListTile(
                        leading: Icon(Icons.privacy_tip_outlined, color: c.primary),
                        title: Text(context.l10n.privacyCenter),
                        subtitle: Text(context.l10n.privacyEntryHint),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => openPage<void>(context, const PrivacyCenter()),
                      ),
                      Divider(height: 2, thickness: 2, color: c.surface),
                      ListTile(
                        leading: Icon(Icons.code_rounded, color: c.primary),
                        title: Text(context.l10n.licenses),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'Sekiya',
                          applicationVersion: _version,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
