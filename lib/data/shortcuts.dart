part of 'preferences.dart';

enum ProfileShortcut {
  history,
  saved,
  offline,
  favorites,
  messages,
  search,
  studio,
  filters;

  static const defaults = [history, saved, offline, favorites];
}

enum FullscreenShortcut {
  like,
  favorite,
  download,
  share,
  watchLater;

  static const defaults = [like, favorite, download, share];
}

enum TabArea {
  timeline(Feed.timeline, Choice.timelineTab),
  explore(Feed.explore, Choice.discoverTab),
  search(Feed.search, Choice.searchTab),
  messages(Feed.messages),
  author(Feed.author),
  studio([Feed.myVideos, Feed.myPosts, Feed.myArt, Feed.myMedia, Feed.myChannels]),
  collections(Feed.collections, Choice.favoriteTab);

  const TabArea(this.defaults, [this.choice]);
  final List<Feed> defaults;
  final Choice? choice;
  String get key => 'tabs.$name';
}

extension ShortcutPreferences on Preferences {
  List<T> _selection<T extends Enum>(String key, List<T> all, List<T> fallback) {
    final raw = _values[key];
    if (raw is! List<Object?>) return fallback;
    final byName = {for (final item in all) item.name: item};
    final items = raw.map((name) => byName[name]).whereType<T>().toSet().toList();
    return items.isEmpty && raw.isNotEmpty ? fallback : items;
  }

  List<Feed> tabs(TabArea area) {
    final items = _selection(area.key, area.defaults, area.defaults);
    return items.isEmpty ? area.defaults : items;
  }

  // Existing start preferences refer to canonical positions, never the
  // position in a customized list. -1 is the smart Posts selection.
  int tabChoice(TabArea area) {
    final raw = area.choice == null ? 0 : value(area.choice!);
    if (raw < 0 || tabs(area).contains(area.defaults[raw])) return raw;
    return area.defaults.indexOf(tabs(area).first);
  }

  int firstTab(TabArea area, {bool signedIn = false, int? override}) {
    final value = override ?? (area.choice == null ? 0 : tabChoice(area));
    if (override == null && area.choice == null) return 0;
    final target = value < 0
        ? (signedIn ? Feed.following : Feed.posts)
        : area.defaults.elementAtOrNull(value);
    final visible = tabs(area);
    return target == null || !visible.contains(target) ? 0 : visible.indexOf(target);
  }

  void setTabs(TabArea area, List<Feed> items) {
    if (items.isEmpty || !items.every(area.defaults.contains)) return;
    final start = tabChoice(area);
    if (area.choice != null && start >= 0 && !items.contains(area.defaults[start])) {
      _values[area.choice!.name] = area.defaults.indexOf(items.first);
    }
    _save(area.key, items.toSet().map((e) => e.name).toList());
  }

  List<ProfileShortcut> get profileShortcuts =>
      _selection('profileShortcuts', ProfileShortcut.values, ProfileShortcut.defaults);

  void setProfileShortcuts(List<ProfileShortcut> items) {
    _save('profileShortcuts', items.toSet().map((e) => e.name).toList());
  }

  List<FullscreenShortcut> get fullscreenShortcuts {
    final items = _selection(
      'fullscreenShortcuts',
      FullscreenShortcut.values,
      FullscreenShortcut.defaults,
    );
    return items.isEmpty ? FullscreenShortcut.defaults : items;
  }

  void setFullscreenShortcuts(List<FullscreenShortcut> items) {
    if (items.isEmpty) return;
    _save('fullscreenShortcuts', items.toSet().map((e) => e.name).toList());
  }
}
