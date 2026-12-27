import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../l10n/strings.dart';
import '../domain/content.dart';
import 'main_navigation.dart';
import 'motion.dart';
import 'settings_preview.dart';

typedef ShortcutLabel = ({String title, IconData icon});

extension ProfileLabel on ProfileShortcut {
  ShortcutLabel label(BuildContext context) => switch (this) {
    ProfileShortcut.history => (title: context.l10n.history, icon: Icons.history),
    ProfileShortcut.saved => (title: context.l10n.watchLater, icon: Icons.watch_later_outlined),
    ProfileShortcut.offline => (title: context.l10n.downloads, icon: Icons.download_outlined),
    ProfileShortcut.favorites => (
      title: context.l10n.favorites,
      icon: Icons.bookmark_border_rounded,
    ),
    ProfileShortcut.search => (title: context.l10n.search, icon: Icons.search_rounded),
    ProfileShortcut.studio => (title: context.l10n.studio, icon: Icons.video_library_outlined),
  };
  bool get available => !kIsWeb || this != ProfileShortcut.offline;
}

extension FullscreenLabel on FullscreenShortcut {
  ShortcutLabel label(BuildContext context) => switch (this) {
    FullscreenShortcut.like => (title: context.l10n.like, icon: Icons.thumb_up_outlined),
    FullscreenShortcut.favorite => (title: context.l10n.favorite, icon: Icons.star_border_rounded),
    FullscreenShortcut.download => (
      title: context.l10n.download,
      icon: Icons.file_download_outlined,
    ),
    FullscreenShortcut.share => (title: context.l10n.share, icon: Icons.share_outlined),
    FullscreenShortcut.watchLater => (
      title: context.l10n.watchLater,
      icon: Icons.watch_later_outlined,
    ),
  };
  bool get available => !kIsWeb || this != FullscreenShortcut.download;
}

enum ShortcutArea { navigation, profile, player }

class ShortcutPage extends StatelessWidget {
  const ShortcutPage(this.area, {super.key});
  final ShortcutArea area;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final l = context.l10n;
    return switch (area) {
      ShortcutArea.navigation => ShortcutEditor<int>(
        title: l.navigationOrder,
        description: l.navigationHint,
        items: prefs.order,
        options: {
          for (final i in prefs.defaultOrder)
            i: (title: destinationTitle(context, i), icon: mainDestinations[i].$2),
        },
        defaults: prefs.defaultOrder,
        autofocus: prefs.tv,
        canHide: (id) => id != 3 && prefs.order.length > 2,
        onChanged: prefs.setOrder,
        preview: prefs.tv ? null : const BottomBarPreview(),
      ),
      ShortcutArea.profile => ShortcutEditor<ProfileShortcut>(
        title: l.profileShortcuts,
        description: l.profileShortcutHint,
        items: prefs.profileShortcuts.where((e) => e.available).toList(),
        options: {
          for (final item in ProfileShortcut.values)
            if (item.available) item: item.label(context),
        },
        defaults: ProfileShortcut.defaults.where((e) => e.available).toList(),
        autofocus: prefs.tv,
        canHide: (_) => true,
        onChanged: prefs.setProfileShortcuts,
      ),
      ShortcutArea.player => ShortcutEditor<FullscreenShortcut>(
        title: l.fullscreenShortcuts,
        description: l.fullscreenShortcutHint,
        items: prefs.fullscreenShortcuts.where((e) => e.available).toList(),
        options: {
          for (final item in FullscreenShortcut.values)
            if (item.available) item: item.label(context),
        },
        defaults: FullscreenShortcut.defaults.where((e) => e.available).toList(),
        autofocus: prefs.tv,
        canHide: (_) => prefs.fullscreenShortcuts.where((e) => e.available).length > 1,
        onChanged: prefs.setFullscreenShortcuts,
        preview: PlayerControlsPreview(
          shortcuts: [
            for (final item in prefs.fullscreenShortcuts)
              if (item.available) item.label(context),
          ],
        ),
      ),
    };
  }
}

/// The editor is controlled by its caller. IDs, not translated titles, determine order.
class ShortcutEditor<T extends Object> extends StatefulWidget {
  const ShortcutEditor({
    required this.title,
    required this.description,
    required this.items,
    required this.options,
    required this.defaults,
    required this.canHide,
    required this.onChanged,
    this.preview,
    this.autofocus = false,
    super.key,
  });

  final String title, description;
  final List<T> items, defaults;
  final Map<T, ShortcutLabel> options;
  final bool Function(T) canHide;
  final ValueChanged<List<T>> onChanged;
  final Widget? preview;
  final bool autofocus;

  @override
  State<ShortcutEditor<T>> createState() => _ShortcutEditorState<T>();
}

enum _Edit { up, down, hide, add }

class _ShortcutEditorState<T extends Object> extends State<ShortcutEditor<T>> {
  final _nodes = <(T, _Edit), FocusNode>{};

  FocusNode? _node(T id, _Edit action) => widget.autofocus
      ? _nodes.putIfAbsent((id, action), () => FocusNode(debugLabel: 'Shortcut $id $action'))
      : null;

  @override
  void dispose() {
    for (final node in _nodes.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _change(List<T> next, T? id, _Edit action) {
    context.touch(
      next.length == widget.items.length ? TouchStrength.selection : TouchStrength.light,
    );
    widget.onChanged(next);
    if (!widget.autofocus || id == null) return;
    // When a row changes section or reaches an end, its old button disappears
    // or becomes disabled. Keep the remote on the same item.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
      final node = _nodes[(id, action)];
      final target = node?.context;
      if (node == null || target == null || !node.canRequestFocus) return;
      node.requestFocus();
      Scrollable.ensureVisible(target, alignment: .5);
    });
  }

  void _move(int index, int delta) {
    final next = List.of(widget.items);
    final id = next.removeAt(index);
    final dest = index + delta;
    next.insert(dest, id);
    _change(next, id, dest == 0 || (dest < next.length - 1 && delta > 0) ? _Edit.down : _Edit.up);
  }

  @override
  Widget build(BuildContext context) {
    final ShortcutEditor(
      :title,
      :description,
      :options,
      :items,
      :defaults,
      :preview,
      :autofocus,
      :canHide,
    ) = widget;
    final l = context.l10n;
    final theme = Theme.of(context);
    final hidden = options.keys.where((value) => !items.contains(value));
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(color: theme.colorScheme.primary),
      ),
    );
    Widget row(T id, int index) {
      final label = options[id]!;
      final controls = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            focusNode: _node(id, _Edit.up),
            tooltip: l.moveUpName(label.title),
            onPressed: index == 0 ? null : () => _move(index, -1),
            icon: const Icon(Icons.keyboard_arrow_up_rounded),
          ),
          IconButton(
            autofocus: autofocus && index == 0 && items.length > 1,
            focusNode: _node(id, _Edit.down),
            tooltip: l.moveDownName(label.title),
            onPressed: index + 1 == items.length ? null : () => _move(index, 1),
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
          IconButton(
            autofocus: autofocus && items.length == 1 && canHide(id),
            focusNode: _node(id, _Edit.hide),
            tooltip: l.hideName(label.title),
            onPressed: canHide(id)
                ? () => _change(List.of(items)..remove(id), id, _Edit.add)
                : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
          ),
        ],
      );
      return LayoutBuilder(
        key: ValueKey(id),
        builder: (context, box) {
          final narrow = box.maxWidth < 192 + MediaQuery.textScalerOf(context).scale(114);
          final name = Row(
            children: [
              Icon(label.icon, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Text(label.title, style: theme.textTheme.titleSmall)),
            ],
          );
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 4, 6),
            child: narrow
                ? Column(crossAxisAlignment: CrossAxisAlignment.end, children: [name, controls])
                : Row(
                    children: [
                      Expanded(child: name),
                      controls,
                    ],
                  ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(padding: const EdgeInsets.all(10), child: Text(description)),
                  ?preview,
                  if (items.isNotEmpty) ...[
                    heading(l.selectedItems),
                    Material(
                      color: theme.colorScheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(20),
                      child: Column(
                        children: [for (final (index, id) in items.indexed) row(id, index)],
                      ),
                    ),
                  ],
                  if (hidden.isNotEmpty) ...[
                    heading(l.availableItems),
                    for (final id in hidden)
                      ListTile(
                        key: ValueKey(id),
                        focusNode: _node(id, _Edit.add),
                        autofocus:
                            autofocus &&
                            id == hidden.first &&
                            (items.isEmpty || items.length == 1 && !canHide(items.first)),
                        leading: Icon(options[id]!.icon),
                        title: Text(options[id]!.title),
                        trailing: Tooltip(
                          message: l.addName(options[id]!.title),
                          child: const Icon(Icons.add_circle_outline_rounded),
                        ),
                        onTap: () =>
                            _change([...items, id], id, items.isNotEmpty ? _Edit.up : _Edit.hide),
                      ),
                  ],
                  const SizedBox(height: 18),
                  Center(
                    child: TextButton.icon(
                      label: Text(l.resetPage),
                      icon: const Icon(Icons.restore_rounded),
                      onPressed: listEquals(items, defaults)
                          ? null
                          : () => _change(defaults, defaults.firstOrNull, _Edit.down),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

extension TabAreaTitle on TabArea {
  String title(BuildContext context) {
    final l = context.l10n;
    return switch (this) {
      TabArea.timeline => l.timelineTabs,
      TabArea.explore => l.exploreTabs,
      TabArea.search => l.searchTabs,
      TabArea.messages => l.messagesTabs,
      TabArea.author => l.authorTabs,
      TabArea.studio => l.studioTabs,
      TabArea.collections => l.collectionTabs(l.favorites),
    };
  }
}

IconData tabIcon(Feed feed) => switch (feed) {
  Feed.inbox => Icons.chat_bubble_outline_rounded,
  Feed.chat => Icons.forum_outlined,
  Feed.notices => Icons.notifications_outlined,
  Feed.moderation => Icons.fact_check_outlined,
  Feed.replies => Icons.reply_rounded,
  Feed.mentions => Icons.alternate_email_rounded,
  Feed.staffInvites => Icons.movie_outlined,
  Feed.following => Icons.people_outline,
  Feed.hotPosts => Icons.local_fire_department_outlined,
  Feed.usersFound => Icons.person_outline,
  Feed.images || Feed.imagesFound || Feed.myArt || Feed.authorArt => Icons.image_outlined,
  Feed.channels || Feed.channelsFound || Feed.myChannels => Icons.tag_rounded,
  Feed.media || Feed.mediaFound || Feed.myMedia || Feed.authorMedia => Icons.folder_outlined,
  Feed.posts ||
  Feed.postsFound ||
  Feed.authorPosts ||
  Feed.myPosts ||
  Feed.favoritePosts => Icons.article_outlined,
  _ => Icons.video_library_outlined,
};

class TabEditor extends StatelessWidget {
  const TabEditor(this.area, {super.key});
  final TabArea area;
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final items = prefs.tabs(area);
    return ShortcutEditor<Feed>(
      title: area.title(context),
      description: context.l10n.pageTabHelp,
      items: items,
      defaults: area.defaults,
      options: {
        for (final f in area.defaults)
          f: (
            title: area == TabArea.messages && f == Feed.chat
                ? context.l10n.siteChat
                : context.l10n.feed(f),
            icon: tabIcon(f),
          ),
      },
      autofocus: prefs.tv,
      canHide: (_) => items.length > 1,
      onChanged: (value) => prefs.setTabs(area, value),
    );
  }
}
