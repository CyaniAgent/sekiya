import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'level_badge.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import 'feed_model.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'core.dart';
import 'motion.dart';
import 'local_page.dart';
import 'login.dart';
import 'account_switcher.dart';
import 'member.dart';
import 'settings.dart';
import 'search.dart';
import 'shortcut_editor.dart';
import 'studio.dart';
import 'video_cover.dart';

export 'local_page.dart' show LocalList, LocalPage;

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<Accounts>();
    final prefs = context.watch<Preferences>();
    final shelf = context.watch<Shelf>();
    final colors = Theme.of(context).colorScheme;
    void open(Widget page) => openPage<void>(context, page);
    Widget shortcut(ProfileShortcut id) {
      final label = id.label(context);
      return IconAction(
        label.icon,
        label.title,
        () => open(switch (id) {
          ProfileShortcut.history => const LocalPage(LocalList.history),
          ProfileShortcut.saved => const LocalPage(LocalList.saved),
          ProfileShortcut.offline => const LocalPage(LocalList.offline),
          ProfileShortcut.favorites => const BrowsePage.favorites(),
          ProfileShortcut.search => const SearchPage(),
          ProfileShortcut.studio => const StudioPage(),
        }),
        active: true,
        strength: TouchStrength.light,
      );
    }

    final user = auth.profile(Site.main);
    final busy = auth.busy(Site.main);
    final avatarTag = user == null ? null : origin(context, user.uid);
    final mainAccount = Material(
      color: colors.secondaryContainer,
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        autofocus: prefs.tv,
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        leading: Avatar(user?.avatar ?? '', size: 54, tag: avatarTag),
        title: Text(
          user == null
              ? context.l10n.loginMain
              : user.name.isEmpty
              ? Site.main.label
              : user.name,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: colors.onSecondaryContainer, fontWeight: FontWeight.w600),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Wrap(
          spacing: 6,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              context.l10n.optionalIssue(auth.issue(Site.main)) ??
                  (busy
                      ? context.l10n.checkingAccount
                      : user == null
                      ? context.l10n.guest
                      : context.l10n.accountNumber(user.uid)),
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: colors.onSecondaryContainer),
            ),
            if (user != null && auth.experience != null) LevelBadge(auth.experience!),
          ],
        ),
        trailing: Icon(Icons.chevron_right_rounded, color: colors.onSecondaryContainer),
        onTap: busy
            ? null
            : () async {
                context.touch(TouchStrength.light);
                if (user == null) {
                  await signIn(context);
                } else {
                  await openMember(context, user.uid, user.name, user.avatar, tag: avatarTag);
                }
              },
      ),
    );

    final header = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Expanded(
            child: Text(
              context.l10n.profileTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          IconButton(
            tooltip: context.l10n.switchAccount,
            onPressed: busy ? null : context.touchAction(() => showAccountSwitcher(context)),
            icon: const Icon(Icons.switch_account_outlined),
          ),
          IconButton(
            tooltip: context.l10n.privateMode,
            isSelected: prefs.on(Option.privateMode),
            selectedIcon: const Icon(Icons.shield_rounded),
            icon: const Icon(Icons.shield_outlined),
            onPressed: context.touchAction(
              () => prefs.toggle(Option.privateMode, !prefs.on(Option.privateMode)),
            ),
          ),
          if (prefs.on(Option.showThemeShortcut)) _ThemeModeButton(prefs),
          IconButton(
            tooltip: context.l10n.settings,
            onPressed: context.touchAction(() => open(const SettingsPage())),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
    );
    final shortcuts = prefs.profileShortcuts.where((item) => item.available).toList();
    final account = <Widget>[
      mainAccount,
      const SizedBox(height: 12),
      if (shelf.failed) ListTile(title: Text(context.l10n.storageFailed)),
      if (shortcuts.isNotEmpty)
        LayoutBuilder(
          builder: (context, constraints) {
            final capacity = (constraints.maxWidth / MediaQuery.textScalerOf(context).scale(68))
                .floor();
            final cols = prefs
                .value(Choice.profileColumns)
                .clamp(1, capacity.clamp(1, shortcuts.length));
            return Wrap(
              runSpacing: 6,
              children: [
                for (final id in shortcuts)
                  SizedBox(
                    key: ValueKey(id),
                    width: constraints.maxWidth / cols,
                    child: shortcut(id),
                  ),
              ],
            );
          },
        ),
    ];
    final previews = <Widget>[
      if (prefs.on(Option.showHistoryPreview) && !prefs.on(Option.privateMode))
        HistorySource(
          revision: shelf.favoritesRevision,
          builder: (entries, _) => entries.isEmpty
              ? const SizedBox.shrink()
              : _Preview(context.l10n.recentHistory, const LocalPage(LocalList.history), entries),
        ),
      if (user != null &&
          prefs.on(Option.showFavorites) &&
          !prefs.on(Option.privateMode) &&
          prefs.tabs(TabArea.collections).contains(Feed.favorites))
        ChangeNotifierProvider(
          key: ValueKey((user.uid, shelf.favoritesRevision)),
          create: (ctx) =>
              FeedModel(ctx.read<Library>(), (feed: Feed.favorites, argument: ''))..refresh(),
          builder: (context, _) {
            final entries = context.watch<FeedModel>().items;
            if (entries.isEmpty) return const SizedBox.shrink();
            return _Preview(
              context.l10n.recentFavorites,
              const BrowsePage.favorites(initial: 0),
              entries,
            );
          },
        ),
      if (prefs.on(Option.showSavedPreview) &&
          !prefs.on(Option.privateMode) &&
          shelf.saved.isNotEmpty)
        _Preview(context.l10n.watchLater, const LocalPage(LocalList.saved), shelf.saved),
    ];
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: LayoutBuilder(
          builder: (context, box) {
            final split =
                box.maxWidth >= 780 && box.maxWidth >= MediaQuery.textScalerOf(context).scale(560);
            final list = ListView(
              physics: user == null ? null : const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                split ? 24 : 12,
                4,
                split ? 24 : 12,
                30 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                header,
                const SizedBox(height: 8),
                ...account,
                if (previews.isNotEmpty) Column(children: previews),
              ],
            );
            return user == null
                ? list
                : RefreshIndicator(
                    onRefresh: () async {
                      shelf.invalidateFavorites();
                      await auth.completeProfile();
                    },
                    child: list,
                  );
          },
        ),
      ),
    );
  }
}

class _ThemeModeButton extends StatelessWidget {
  const _ThemeModeButton(this.prefs);
  final Preferences prefs;

  String _label(BuildContext context, ThemeMode mode) => prefs.tv && mode == ThemeMode.system
      ? context.l10n.tvTheme
      : switch (mode) {
          ThemeMode.system => context.l10n.systemDefault,
          ThemeMode.light => context.l10n.lightMode,
          ThemeMode.dark => context.l10n.darkMode,
        };

  IconData _icon(ThemeMode mode) => switch (mode) {
    ThemeMode.system => prefs.tv ? Icons.dark_mode_outlined : Icons.brightness_auto_outlined,
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final tooltip = context.l10n.themeModeCurrent(_label(context, prefs.theme));
    if (prefs.tv) {
      return IconButton(
        key: const ValueKey('profile-theme-mode'),
        tooltip: tooltip,
        onPressed: context.touchAction(
          () => prefs.select(Choice.theme, prefs.theme == ThemeMode.light ? 0 : 1),
          TouchStrength.selection,
        ),
        icon: Icon(_icon(prefs.theme)),
      );
    }
    return PopupMenuButton<ThemeMode>(
      key: const ValueKey('profile-theme-mode'),
      tooltip: tooltip,
      initialValue: prefs.theme,
      icon: Icon(_icon(prefs.theme)),
      onOpened: context.touch,
      onSelected: context.touchChange(
        (mode) => prefs.select(Choice.theme, mode.index),
        TouchStrength.selection,
      ),
      itemBuilder: (context) => [
        for (final mode in ThemeMode.values)
          CheckedPopupMenuItem(
            value: mode,
            checked: prefs.theme == mode,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_icon(mode), size: 20),
                const SizedBox(width: 12),
                Text(_label(context, mode)),
              ],
            ),
          ),
      ],
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview(this.title, this.destination, this.items);
  final String title;
  final Widget destination;
  final List<Entry> items;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prefs = context.watch<Preferences>();
    final width = prefs.tv
        ? 192.0
        : MediaQuery.textScalerOf(context).scale(146).clamp(146.0, 214.0);
    final section = switch (destination) {
      LocalPage(:final type) => type.name,
      _ => 'favorites',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          title: Text(title, style: theme.textTheme.titleSmall),
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: context.touchAction(() => openPage<void>(context, destination)),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final entry in items.take(prefs.value(Choice.previewLimit)))
                SizedBox(
                  key: ValueKey('$section:${entry.key}'),
                  width: width,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: context.touchAction(
                      () => openEntry(context, entry, tag: origin(context, entry.key)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: VideoCover(
                              tag: origin(context, entry.key),
                              item: entry,
                              repairSaved: section == LocalList.saved.name,
                              ratio: 16 / 10,
                              focused: false,
                              overlay: false,
                              showStats: prefs.on(Option.showStats),
                              tv: false,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            entry.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const Divider(height: 24, indent: 16, endIndent: 16),
      ],
    );
  }
}
