import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'core.dart';
import 'login.dart';

class AccountSwitcher extends StatelessWidget {
  const AccountSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<Accounts>();
    final user = accounts.profile(Site.main);
    final busy = accounts.busy(Site.main);
    final tv = context.read<Preferences>().tv;
    final l = context.l10n;
    final c = Theme.of(context).colorScheme;
    final issue = accounts.issue(Site.main);
    final rows = [?user, ...accounts.savedAccounts.where((e) => e.uid != user?.uid)];
    Future<void> choose(Identity row) async {
      await accounts.switchTo(row.uid);
      if (context.mounted && accounts.owner == row.uid) Navigator.pop(context);
    }

    Future<void> remove(Identity row) async {
      if (await confirm(
            context,
            l.removeAccount,
            l.remove,
            body: '${row.name} · ${l.accountNumber(row.uid)}\n${l.removeAccountHelp}',
          ) &&
          context.mounted) {
        await accounts.removeSaved(row.uid);
      }
    }

    Future<void> add() async {
      final ok = await openPage<bool>(context, const LoginPage(Site.main, add: true));
      if (context.mounted && ok == true) Navigator.pop(context);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l.switchAccount)),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l.accountSwitchHelp,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: c.onSurfaceVariant),
                ),
                if (accounts.temporary)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Text(l.temporaryAccount, style: TextStyle(color: c.error)),
                  ),
                const SizedBox(height: 18),
                if (busy) const LinearProgressIndicator(),
                if (issue != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(l.issue(issue), style: TextStyle(color: c.error)),
                  ),
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Material(
                      color: row == user ? c.secondaryContainer : c.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(24),
                      clipBehavior: Clip.antiAlias,
                      child: ListTile(
                        key: ValueKey('account-${row.uid}'),
                        contentPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                        leading: row.avatar.isNotEmpty
                            ? Avatar(row.avatar, size: 44)
                            : CircleAvatar(
                                child: Text(row.name.isEmpty ? '#' : row.name.characters.first),
                              ),
                        title: Text(
                          row.name.isEmpty ? l.accountNumber(row.uid) : row.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          [l.accountNumber(row.uid), if (row == user) l.currentAccount].join(' · '),
                        ),
                        trailing: row == user
                            ? Icon(Icons.check_circle_rounded, color: c.primary)
                            : IconButton(
                                tooltip: l.removeAccount,
                                onPressed: busy ? null : () => remove(row),
                                icon: const Icon(Icons.person_remove_outlined),
                              ),
                        onTap: busy || row == user ? null : () => choose(row),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  autofocus: tv,
                  onPressed: busy ? null : add,
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                  label: Text(l.addAccount),
                  icon: const Icon(Icons.person_add_alt_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
