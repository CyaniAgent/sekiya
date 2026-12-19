import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_language.dart';
import '../l10n/meme_chinese.dart';
import 'wording_page.dart';
import '../l10n/strings.dart';
import '../data/accounts.dart';
import '../data/preferences.dart';
import '../player/system_playback.dart';
import '../domain/content.dart';
import 'core.dart';
import 'privacy_center.dart';
import 'about.dart';
import 'community.dart';
import 'profile_editor.dart';
import 'main_navigation.dart';
import 'shortcut_editor.dart';
import 'quick_phrases.dart';
import 'split.dart';
import 'motion.dart';
import 'login.dart';
import 'account_switcher.dart';
import 'welcome.dart';
import 'personalization.dart';
import 'color_picker.dart';
import 'settings_preview.dart';
import 'video_rules.dart';

part 'settings_controls.dart';
part 'settings_search.dart';

enum _Section {
  appearance(Icons.palette_outlined),
  navigation(Icons.dashboard_customize_outlined),
  movement(Icons.animation_rounded),
  account(Icons.manage_accounts_outlined),
  player(Icons.play_circle_outline_rounded),
  bullets(Icons.subtitles_outlined),
  search(Icons.manage_search_rounded),
  cards(Icons.view_quilt_outlined),
  viewer(Icons.photo_library_outlined),
  privacy(Icons.shield_outlined);

  const _Section(this.icon);
  final IconData icon;

  String title(BuildContext context) => switch (this) {
    _Section.appearance => context.l10n.appearance,
    _Section.navigation => context.l10n.navigation,
    _Section.movement => context.l10n.motion,
    _Section.account => context.l10n.accounts,
    _Section.player => context.l10n.playbackSection,
    _Section.bullets => context.l10n.danmaku,
    _Section.search => context.l10n.search,
    _Section.cards => context.l10n.cards,
    _Section.viewer => context.l10n.viewer,
    _Section.privacy => context.l10n.privacy,
  };

  String caption(BuildContext context) => switch (this) {
    _Section.appearance => context.l10n.appearanceSummary,
    _Section.navigation => context.l10n.navigationSummary,
    _Section.movement => context.l10n.motionSummary,
    _Section.account => context.l10n.accountSummary,
    _Section.player => context.l10n.playerSummary,
    _Section.bullets => context.l10n.bulletSummary,
    _Section.search => context.l10n.searchSummary,
    _Section.cards => context.l10n.cardsSummary,
    _Section.viewer => context.l10n.viewerSummary,
    _Section.privacy => context.l10n.privacySummary,
  };
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  _Section _active = _Section.appearance;
  final _details = FocusScopeNode(debugLabel: '设置内容');
  final _categories = {
    for (final section in _Section.values) section: FocusNode(debugLabel: '设置 · ${section.name}'),
  };

  @override
  void dispose() {
    _details.dispose();
    for (final node in _categories.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _select(_Section section, bool split) {
    setState(() => _active = section);
    if (!split) {
      openPage<void>(
        context,
        Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: Text(section.title(context))),
            body: SafeArea(child: _Options(section)),
          ),
        ),
      );
    } else if (context.read<Preferences>().tv) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _active != section || _details.context == null) return;
        final target = _details.focusedChild ?? _details.traversalDescendants.firstOrNull;
        (target ?? _details).requestFocus();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.settings),
        actions: [
          IconButton(
            tooltip: context.l10n.searchSettings,
            icon: const Icon(Icons.search_rounded),
            onPressed: () => openPage<void>(context, const _FindSetting()),
          ),
          IconButton(
            tooltip: context.l10n.resetSettings,
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () async {
              if (await confirm(
                    context,
                    context.l10n.resetQuestion,
                    context.l10n.restore,
                    body: context.l10n.resetNotice,
                  ) &&
                  context.mounted) {
                prefs.reset();
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: LayoutBuilder(
              builder: (context, box) {
                final split =
                    box.maxWidth >= 740 &&
                    box.maxWidth >= MediaQuery.textScalerOf(context).scale(550);
                final menu = ListView(
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 28),
                  children: [
                    if (prefs.failed) ListTile(title: Text(context.l10n.preferencesFailure)),
                    for (final section in _Section.values)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: ListTile(
                          focusNode: prefs.tv ? _categories[section] : null,
                          autofocus: prefs.tv && section == _active,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          selected: split && section == _active,
                          selectedTileColor: c.secondaryContainer,
                          selectedColor: c.onSecondaryContainer,
                          tileColor: split ? null : c.surfaceContainerLow,
                          leading: Icon(
                            section.icon,
                            color: split && section == _active ? null : c.primary,
                          ),
                          title: Text(section.title(context), style: theme.textTheme.titleMedium),
                          subtitle: split
                              ? null
                              : Text(
                                  prefs.tv
                                      ? switch (section) {
                                          _Section.navigation => context.l10n.tvNavigationSummary,
                                          _Section.player => context.l10n.tvPlayerSummary,
                                          _Section.viewer => context.l10n.tvViewerSummary,
                                          _Section.movement => context.l10n.tvMotionSummary,
                                          _ => section.caption(context),
                                        }
                                      : section.caption(context),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: c.onSurfaceVariant,
                                  ),
                                ),
                          trailing: split ? null : const Icon(Icons.chevron_right_rounded),
                          onTap: () => _select(section, split),
                        ),
                      ),
                    ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      tileColor: split ? null : c.surfaceContainerLow,
                      leading: Icon(Icons.info_outline_rounded, color: c.primary),
                      title: Text(context.l10n.about, style: theme.textTheme.titleMedium),
                      subtitle: split
                          ? null
                          : Text(
                              context.l10n.aboutDetails,
                              style: theme.textTheme.bodySmall?.copyWith(color: c.onSurfaceVariant),
                            ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => openPage<void>(context, const AboutSekiya()),
                    ),
                  ],
                );
                if (!split) return menu;
                return SplitView(
                  ratio: Choice.settingsSplit,
                  minLeft: 232,
                  minRight: 404,
                  left: prefs.tv
                      ? Focus(
                          canRequestFocus: false,
                          onKeyEvent: (_, event) {
                            if (event is KeyUpEvent ||
                                event.logicalKey != LogicalKeyboardKey.arrowRight) {
                              return KeyEventResult.ignored;
                            }
                            for (final entry in _categories.entries) {
                              if (entry.value.hasPrimaryFocus) {
                                if (event is KeyDownEvent) _select(entry.key, true);
                                return KeyEventResult.handled;
                              }
                            }
                            return KeyEventResult.ignored;
                          },
                          child: menu,
                        )
                      : menu,
                  right: FocusScope(
                    node: _details,
                    onKeyEvent: !prefs.tv
                        ? null
                        : (_, event) {
                            if (event is KeyUpEvent ||
                                event.logicalKey != LogicalKeyboardKey.arrowLeft) {
                              return KeyEventResult.ignored;
                            }
                            final focus = FocusManager.instance.primaryFocus;
                            if (focus != null &&
                                _details.traversalDescendants.any(
                                  (node) =>
                                      node != focus &&
                                      node.rect.center.dx < focus.rect.center.dx &&
                                      node.rect.top <= focus.rect.center.dy &&
                                      node.rect.bottom >= focus.rect.center.dy,
                                )) {
                              return KeyEventResult.ignored;
                            }
                            if (event is KeyDownEvent) _categories[_active]!.requestFocus();
                            return KeyEventResult.handled;
                          },
                    child: _Options(_active, key: ValueKey(_active)),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Options extends StatelessWidget {
  const _Options(this.section, {super.key});
  final _Section section;
  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: ListView(
          key: PageStorageKey(section),
          primary: false,
          padding: const EdgeInsets.only(bottom: 32),
          children: _controls(context, section),
        ),
      ),
    );
  }
}

class _MainAccount extends StatelessWidget {
  const _MainAccount();
  @override
  Widget build(BuildContext context) {
    final accounts = context.watch<Accounts>();
    final user = accounts.profile(Site.main);
    final busy = accounts.busy(Site.main);
    return Column(
      children: [
        ListTile(
          leading: Avatar(user?.avatar ?? '', size: 44),
          title: Text(
            user == null
                ? context.l10n.loginMain
                : user.name.isEmpty
                ? Site.main.label
                : user.name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            context.l10n.optionalIssue(accounts.issue(Site.main)) ??
                (user == null ? context.l10n.signInHint : context.l10n.accountNumber(user.uid)),
          ),
          trailing: busy
              ? const CircularProgressIndicator()
              : user == null
              ? const Icon(Icons.chevron_right_rounded)
              : null,
          onTap: busy || user != null ? null : () => signIn(context),
        ),
        if (user != null)
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(context.l10n.editProfile),
            onTap: busy ? null : () => openPage<bool>(context, const ProfileEditor()),
          ),
        if (user != null)
          ListTile(
            leading: const Icon(Icons.logout_rounded),
            title: Text(context.l10n.signOutMain),
            textColor: Theme.of(context).colorScheme.error,
            iconColor: Theme.of(context).colorScheme.error,
            onTap: busy
                ? null
                : () async {
                    if (await confirm(
                          context,
                          context.l10n.signOutQuestion,
                          context.l10n.signOut,
                          body: context.l10n.signOutDetails,
                        ) &&
                        context.mounted &&
                        accounts.profile(Site.main) == user) {
                      await accounts.logout(Site.main);
                    }
                  },
          ),
      ],
    );
  }
}

class ClearSearchHistory extends StatelessWidget {
  const ClearSearchHistory({super.key, this.compact = false});
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<Shelf>();
    final count = shelf.queries.length;
    Future<void> clear() async {
      if (await confirm(
            context,
            context.l10n.clearSearchQuestion,
            context.l10n.clearAction,
            body: context.l10n.clearSearchDetails,
          ) &&
          context.mounted) {
        shelf.clearQueries();
      }
    }

    if (compact) {
      return IconButton(
        tooltip: context.l10n.clearSearchHistory,
        icon: const Icon(Icons.delete_outline_rounded),
        onPressed: count == 0 ? null : clear,
      );
    }
    return ListTile(
      title: Text(context.l10n.clearSearchHistory),
      subtitle: Text(count == 0 ? context.l10n.noSearchHistory : context.l10n.localRecords(count)),
      trailing: const Icon(Icons.delete_outline_rounded),
      enabled: count > 0,
      onTap: count == 0 ? null : clear,
    );
  }
}
