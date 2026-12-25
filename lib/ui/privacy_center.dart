import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'community.dart';
import 'core.dart';
import 'document_page.dart';
import 'local_page.dart';
import 'motion.dart';
import 'profile_editor.dart';

class PrivacyCenter extends StatelessWidget {
  const PrivacyCenter({super.key});
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final prefs = context.watch<Preferences>();
    final accounts = context.watch<Accounts>();
    final shelf = context.watch<Shelf>();
    Widget section(String title, List<Widget> items) => Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: c.primary)),
          ),
          Material(
            color: c.surfaceContainerLow,
            clipBehavior: Clip.antiAlias,
            borderRadius: BorderRadius.circular(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: items),
          ),
        ],
      ),
    );
    Widget detail(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(height: 1.58)),
    );
    Widget link(String title, IconData icon, Widget target, {bool autofocus = false}) => ListTile(
      autofocus: autofocus,
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: context.touchAction(() => openPage<void>(context, target)),
    );
    Widget clear({required bool history}) {
      final enabled = history ? shelf.history.isNotEmpty : shelf.queries.isNotEmpty;
      return ListTile(
        enabled: enabled,
        leading: Icon(history ? Icons.history_rounded : Icons.manage_search),
        title: Text(history ? l.clearLocalHistory : l.clearSearchHistory),
        trailing: const Icon(Icons.delete_outline_rounded),
        onTap: !enabled
            ? null
            : () async {
                if (await confirm(
                      context,
                      history ? l.clearHistoryQuestion : l.clearSearchQuestion,
                      l.clearAction,
                      body: history ? l.keepCloud : l.clearSearchDetails,
                    ) &&
                    context.mounted &&
                    context.read<Shelf>() == shelf) {
                  if (history) {
                    shelf.clearHistory();
                  } else {
                    shelf.clearQueries();
                  }
                }
              },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.privacyCenter)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  section(l.platformDocuments, [
                    for (final (type, icon) in [
                      (ServiceDocument.privacy, Icons.privacy_tip_outlined),
                      (ServiceDocument.terms, Icons.description_outlined),
                      (ServiceDocument.content, Icons.policy_outlined),
                    ])
                      link(
                        documentTitle(context, type),
                        icon,
                        DocumentPage(type),
                        autofocus: prefs.tv && type == ServiceDocument.privacy,
                      ),
                  ]),
                  section(l.clientNotice, [
                    detail(l.clientIndependent),
                    ExpansionTile(title: Text(l.accounts), children: [detail(l.clientAccounts)]),
                    ExpansionTile(title: Text(l.localData), children: [detail(l.clientLocal)]),
                    ExpansionTile(
                      title: Text(l.communityHelp),
                      children: [detail(l.clientCommunity)],
                    ),
                    ExpansionTile(
                      title: Text(l.privacyProtection),
                      children: [
                        detail(l.clientOther),
                        if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
                          detail(l.updateCheckingPrivacy),
                      ],
                    ),
                  ]),
                  section(l.localData, [
                    detail(l.localDataHelp),
                    SwitchListTile(
                      title: Text(l.privateMode),
                      subtitle: Text(l.privateModeHelp),
                      value: prefs.on(Option.privateMode),
                      secondary: Icon(
                        prefs.on(Option.privateMode) ? Icons.shield_rounded : Icons.shield_outlined,
                      ),
                      onChanged: context.touchChange(
                        (v) => prefs.toggle(Option.privateMode, v),
                        TouchStrength.light,
                      ),
                    ),
                    clear(history: true),
                    clear(history: false),
                    link(
                      l.watchLater,
                      Icons.watch_later_outlined,
                      const LocalPage(LocalList.saved),
                    ),
                    if (!kIsWeb)
                      link(
                        l.downloads,
                        Icons.file_download_outlined,
                        const LocalPage(LocalList.offline),
                      ),
                  ]),
                  section(l.communityHelp, [
                    detail(l.communityHelpText),
                    if (accounts.signedIn) link(l.siteBlocks, Icons.block, const SiteBlocksPage()),
                  ]),
                  section(l.accountRights, [
                    detail(l.accountRightsHelp),
                    if (accounts.signedIn)
                      ListTile(
                        leading: const Icon(Icons.edit_outlined),
                        title: Text(l.editProfile),
                        onTap: context.touchAction(
                          () => openPage<bool>(context, const ProfileEditor()),
                        ),
                      ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
