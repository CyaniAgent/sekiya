import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'login.dart';
import 'motion.dart';

Future<void> showAccountSwitcher(BuildContext context, {Site site = Site.main}) =>
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheet) => SafeArea(
        top: false,
        child: AccountSwitcher(site: site, onSelected: () => Navigator.pop(sheet)),
      ),
    );

class AccountSwitcher extends StatelessWidget {
  const AccountSwitcher({this.onSelected, this.site = Site.main, super.key});

  final VoidCallback? onSelected;
  final Site site;

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<Accounts>();
    final user = accounts.profile(site);
    final prefs = context.watch<Preferences>();
    final follow = site == Site.main && prefs.on(Option.followLiveAccount);
    final live = accounts.profile(Site.live);
    final busy =
        accounts.busy(Site.main) || ((follow || site == Site.live) && accounts.busy(Site.live));
    final l = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final saved = site == Site.live ? accounts.savedLiveAccounts : accounts.savedAccounts;
    final rows = [?user, ...saved.where((e) => e.uid != user?.uid)];

    Future<void> choose(Identity row) async {
      if (row != user) {
        if (site == Site.live) {
          await accounts.switchLiveTo(row.uid);
        } else {
          await accounts.switchTo(row.uid, followLive: follow);
        }
        if (!context.mounted || accounts.profile(site)?.uid != row.uid) return;
        if ((follow, accounts.issue(Site.live)) case (true, final issue?)) {
          toast(context, l.liveWarning(l.issue(issue)));
        } else if (follow && live != null && accounts.profile(Site.live) == null) {
          toast(context, l.liveFollowSignedOut);
        }
      }
      onSelected?.call();
    }

    return ListView(
      primary: false,
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      children: [
        if (busy) const LinearProgressIndicator(),
        if (accounts.issue(site) case final issue?)
          Text(l.issue(issue), style: TextStyle(color: colors.error)),
        if (rows.isEmpty) ListTile(title: Text(l.accountSwitchHelp)),
        if (user != null && rows.length > 1 && !saved.any((e) => e.uid == user.uid))
          Text(l.temporaryAccount, style: TextStyle(color: colors.error)),
        for (final row in rows)
          ListTile(
            key: ValueKey('account-${row.uid}'),
            autofocus: prefs.tv && rows.first == row,
            leading: Avatar(row.avatar, size: 40),
            title: Text(
              row.name.isEmpty ? l.accountNumber(row.uid) : row.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            subtitle: Text(
              [l.accountNumber(row.uid), if (row == user) l.currentAccount].join(' · '),
            ),
            selected: row == user,
            trailing: row == user ? const Icon(Icons.check_circle_rounded) : null,
            onTap: context.touchAction(busy ? null : () => choose(row)),
          ),
      ],
    );
  }
}

/// Adding or forgetting credentials is deliberately separate from quick switching.
class SavedAccountSettings extends StatelessWidget {
  const SavedAccountSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<Accounts>();
    final l = context.l10n;
    final busy = accounts.busy(Site.main);
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.person_add_alt_rounded),
          title: Text(l.addAccount),
          subtitle: Text(l.accountSwitchHelp),
          onTap: context.touchAction(
            busy ? null : () => openPage<bool>(context, const LoginPage(Site.main, add: true)),
          ),
        ),
        for (final row in accounts.savedAccounts.where((e) => e.uid != accounts.owner))
          ListTile(
            leading: Avatar(row.avatar, size: 40),
            title: Text(row.name, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(l.accountNumber(row.uid)),
            trailing: IconButton(
              tooltip: l.removeAccount,
              icon: const Icon(Icons.person_remove_outlined),
              onPressed: context.touchAction(
                busy
                    ? null
                    : () async {
                        if (await confirm(
                              context,
                              l.removeAccount,
                              l.remove,
                              body:
                                  '${row.name} · ${l.accountNumber(row.uid)}\n${l.removeAccountHelp}',
                            ) &&
                            context.mounted) {
                          await accounts.removeSaved(row.uid);
                        }
                      },
              ),
            ),
          ),
      ],
    );
  }
}
