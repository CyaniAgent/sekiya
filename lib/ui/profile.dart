import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'level_badge.dart';
import 'unread_badge.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/library.dart';
import 'feed_model.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import 'browse.dart';
import 'core.dart';
import 'split.dart';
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
import 'video_rules.dart';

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
          ProfileShortcut.messages => const BrowsePage.messages(),
          ProfileShortcut.search => const SearchPage(),
          ProfileShortcut.studio => const StudioPage(),
          ProfileShortcut.filters => const VideoRulesPage(),
        }),
        active: true,
        visual: id == ProfileShortcut.messages
            ? UnreadBadge(child: Icon(label.icon, size: 24))
            : null,
      );
    }

    Widget tile(IconData icon, String title, Widget destination) => ListTile(
      leading: Icon(icon, color: colors.onSurfaceVariant),
      title: Text(title),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => open(destination),
    );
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
          if (user != null || auth.savedAccounts.isNotEmpty)
            IconButton(
              tooltip: context.l10n.switchAccount,
              onPressed: busy ? null : () => open(const AccountSwitcher()),
              icon: const Icon(Icons.switch_account_outlined),
            ),
          if (!prefs.profileShortcuts.contains(ProfileShortcut.messages))
            IconButton(
              tooltip: context.l10n.messages,
              onPressed: () => open(const BrowsePage.messages()),
              icon: const UnreadBadge(child: Icon(Icons.notifications_none_rounded)),
            ),
          if (prefs.on(Option.showThemeShortcut))
            IconButton(
              tooltip: Theme.of(context).brightness == Brightness.dark
                  ? context.l10n.switchLight
                  : context.l10n.switchDark,
              onPressed: () => prefs.select(
                Choice.theme,
                Theme.of(context).brightness == Brightness.dark ? 1 : 2,
              ),
              icon: Icon(
                Theme.of(context).brightness == Brightness.dark
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
            ),
          IconButton(
            tooltip: context.l10n.settings,
            onPressed: () => open(const SettingsPage()),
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
        _Preview(context.l10n.queuedVideos, const LocalPage(LocalList.saved), shelf.saved),
    ];
    final services = Material(
      color: colors.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      borderRadius: BorderRadius.circular(20),
      child: Column(
        children: [
          if (prefs.on(Option.showStudio) && !shortcuts.contains(ProfileShortcut.studio))
            tile(Icons.video_library_outlined, context.l10n.studio, const StudioPage()),
          if (!shortcuts.contains(ProfileShortcut.filters))
            tile(Icons.visibility_off_outlined, context.l10n.videoFilters, const VideoRulesPage()),
          SwitchListTile(
            secondary: Icon(Icons.shield_outlined, color: colors.onSurfaceVariant),
            title: Text(context.l10n.privateMode),
            subtitle: Text(
              prefs.on(Option.privateMode)
                  ? context.l10n.privateSummary
                  : context.l10n.pauseRecording,
            ),
            value: prefs.on(Option.privateMode),
            onChanged: (value) => prefs.toggle(Option.privateMode, value),
          ),
        ],
      ),
    );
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
                if (split) ...[
                  SplitView(
                    ratio: Choice.profileSplit,
                    minLeft: 360,
                    minRight: 270,
                    left: Column(children: account),
                    right: services,
                  ),
                  if (previews.isNotEmpty) Column(children: previews),
                ] else ...[
                  ...account,
                  const SizedBox(height: 14),
                  services,
                  if (previews.isNotEmpty) Column(children: previews),
                ],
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
          onTap: () => openPage<void>(context, destination),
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
                    onTap: () => openEntry(context, entry, tag: origin(context, entry.key)),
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
