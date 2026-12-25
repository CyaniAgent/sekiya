import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/content.dart';
import '../domain/image_url.dart';
import 'library.dart' show CreatorDraft, Library;

part 'looks.dart';
part 'shortcuts.dart';

enum ReturnMode { playing, close, minimize }

enum BarStyle { adaptive, bottom, floating, rail }

enum Option {
  dynamicColor(true),
  expressiveColors(false),
  black(false),
  hideSearchBar(true),
  hideBottomBar(true),
  foldPaused(true),
  fullscreenActions(true),
  fullscreenClock(true),
  fullscreenCapture(true),
  playerHomeButton(true),
  playerBulletSettings(true),
  homeList(false),
  searchList(true),
  oldestComments(false),
  showSavedPreview(true),
  showHistoryPreview(true),
  messagePreview(true),
  chatTime(true),
  chatPinned(true),
  chatCompact(false),
  chatEnter(false),
  recordSearch(true),
  searchFocus(true),
  showSearchHistory(true),
  quickBullets(false),
  showThemeShortcut(true),
  showSearchAvatar(true),
  showSearchMessages(true),
  artTags(true),
  railLabels(true),
  miniOnTap(true),
  autoplay(true),
  autoplayLive(true),
  autoPip(false),
  backgroundAudio(false),
  splitLine(true),
  useMpv(true),
  resume(true),
  privateMode(false),
  autoCheckUpdates(true),
  danmaku(true),
  merge(true),
  colorBullets(true),
  preloadPage(true),
  showStats(true),
  showViews(true),
  showLikes(true),
  showDuration(true),
  showDate(true),
  showQueueBadge(true),
  overlayStats(false),
  relatedTab(false),
  gestures(true),
  doubleTap(true),
  longPress(true),
  animateFocus(true),
  heroVideo(true),
  heroLive(true),
  heroGallery(true),
  heroMember(true),
  heroSearch(true),
  heroMini(true),
  diskImageCache(true),
  animateBars(true),
  haptics(true),
  predictiveBack(true),
  showAuthor(true),
  showProgress(true),
  boldTitles(false),
  galleryTools(true),
  swipeClose(true),
  snapMini(false),
  doubleTapSeek(false),
  tvFullscreen(true),
  tvHints(true),
  tvRailLabels(false),
  autoReconnect(true),
  recoverVideo(true),
  videoBuffer(true),
  autoLive(false),
  signInLiveTogether(true),
  followLiveAccount(true),
  blockSensitive(true),
  hideSensitivePosts(false),
  tvHistory(true),
  tvSaved(true),
  tvFavorites(false),
  tvDownloads(false),
  showFavorites(true),
  showStudio(true);

  const Option(this.initial);
  final bool initial;
}

enum Choice {
  // Stored language ordinals are stable. Only a missing choice uses the default.
  language(1, 0, 3),
  startDestination(0, 0, 4),
  timelineTab(-1, -1, 2),
  discoverTab(0, 0, 3),
  searchTab(0, 0, 5),
  favoriteTab(0, 0, 1),
  profileColumns(4, 2, 5),
  messageBadge(1, 0, 2),
  previewLimit(10, 1, 20),
  theme(0, 0, 2),
  seed(0, 0, 5),
  customSeed(-1, -1, 0xffffff),
  motionStyle(0, 0, 2),
  pageMotion(0, 0, 2),
  predictiveBackStyle(0, 0, 1),
  motionSpeed(100, 60, 160),
  cardRadius(14, 0, 28),
  cardRatio(0, 0, 2),
  titleLines(2, 1, 3),
  titleSize(14, 12, 18),
  postLines(5, 1, 12),
  postImages(9, 1, 9),
  zoomFactor(250, 150, 500),
  hideDelay(3, 0, 30),
  holdSpeed(200, 125, 400),
  miniWidth(54, 35, 85),
  miniCorner(0, 0, 3),
  focusScale(5, 1, 9),
  barThreshold(28, 12, 80),
  retapAction(1, 0, 2),
  memberSplit(31, 22, 53),
  messagesSplit(38, 22, 60),
  settingsSplit(32, 19, 50),
  watchSplit(65, 36, 80),
  liveSplit(67, 36, 80),
  imageSplit(68, 35, 82),
  postSplit(60, 30, 72),
  profileSplit(56, 38, 70),
  imageMemoryMb(100, 50, 400),
  studioSplit(33, 24, 50),
  navigation(0, 0, 3),
  bottomLabels(0, 0, 2),
  fullscreenDirection(0, 0, 3),
  lockPosition(0, 0, 2),
  progressHint(0, 0, 3),
  back(1, 0, 2),
  density(240, 160, 360),
  tvColumns(4, 2, 8),
  tvInset(2, 0, 5),
  speed(100, 50, 300),
  seek(10, 5, 60),
  mpvVodBuffer(48, 16, 96),
  mpvLiveBuffer(16, 8, 48),
  mpvNetworkTimeout(12, 5, 30),
  bulletArea(50, 10, 100),
  bulletSize(18, 12, 36),
  bulletOpacity(90, 20, 100),
  startTab(1, 0, 4),
  font(0, 0, 2),
  bulletFont(0, 0, 2);

  const Choice(this.initial, this.min, this.max);
  final int initial, min, max;
}

class Preferences extends ChangeNotifier {
  Preferences(this._store, {required this.tv}) {
    final raw = _store.getString('preferences');
    if (raw == null) return;
    try {
      if (jsonDecode(raw) case final Map<String, Object?> values) {
        _values.addAll(values);
        _values.remove('playerControlStyle');
        _migrateNavigation(_values);
        if (_values['autoplay'] == false) _values.putIfAbsent('autoplayLive', () => false);
        if (values[Option.blockSensitive.name] case final bool hide) {
          _values.putIfAbsent(Option.hideSensitivePosts.name, () => hide);
        }
        // Old visibility switches also suppressed previews. Keep that privacy
        // choice when splitting shortcuts and previews into independent controls.
        final history = _values.remove('showHistory') != false;
        final saved = _values.remove('showSaved') != false;
        if (!history || !saved) {
          if (!history) {
            _values[Option.tvHistory.name] = false;
            _values[Option.showHistoryPreview.name] = false;
          }
          if (!saved) {
            _values[Option.tvSaved.name] = false;
            _values[Option.showSavedPreview.name] = false;
          }
          _values['profileShortcuts'] ??= [
            for (final item in ProfileShortcut.defaults)
              if ((history || item != ProfileShortcut.history) &&
                  (saved || item != ProfileShortcut.saved))
                item.name,
          ];
        }
      }
    } on FormatException {
      failed = true;
    }
  }
  final SharedPreferences _store;
  final bool tv;
  bool failed = false;
  final _values = <String, Object?>{};

  static void _migrateNavigation(Map<String, Object?> data) {
    // A list containing only retired shortcuts is deliberately empty, not invalid.
    if (data['profileShortcuts'] case final List<Object?> entries) {
      data['profileShortcuts'] = entries
          .where((id) => id != 'messages' && id != 'filters')
          .toList();
    }
    if (data.remove('labels') case final bool show) {
      data[Choice.bottomLabels.name] ??= show ? 0 : 2;
      data[Option.railLabels.name] ??= show;
    }
    if (data.remove('hideBars') case final bool hide) {
      data[Option.hideBottomBar.name] ??= hide;
      data[Option.hideSearchBar.name] ??= hide;
    }
  }

  NavigationDestinationLabelBehavior get bottomLabels => switch (value(Choice.bottomLabels)) {
    1 => NavigationDestinationLabelBehavior.onlyShowSelected,
    2 => NavigationDestinationLabelBehavior.alwaysHide,
    _ => NavigationDestinationLabelBehavior.alwaysShow,
  };

  static const colors = [
    Color(0xff7352ab),
    Color(0xffb7436e),
    Color(0xff18766e),
    Color(0xff355fa0),
    Color(0xff995c26),
    Color(0xff466b2b),
  ];
  static const fonts = <String?>[null, 'serif', 'monospace'];
  String? get font => fonts[value(Choice.font)];
  Color get seed => value(Choice.customSeed) < 0
      ? colors[value(Choice.seed)]
      : Color(0xff000000 | value(Choice.customSeed));

  void setSeed(Color color, {int? index}) {
    if (index != null) _values[Choice.seed.name] = index;
    _values[Option.dynamicColor.name] = false;
    _save(Choice.customSeed.name, index == null ? color.toARGB32() & 0xffffff : -1);
  }

  bool get showVideoCounts =>
      on(Option.showStats) && (on(Option.showViews) || on(Option.showLikes) || on(Option.showDate));
  double get cardRadius => value(Choice.cardRadius).toDouble();
  double get cardRatio => const [16 / 10, 16 / 9, 4 / 3][value(Choice.cardRatio)];
  double get titleSize => value(Choice.titleSize) + (tv ? 2.0 : 0.0);
  int get titleLines =>
      tv && !_values.containsKey(Choice.titleLines.name) ? 1 : value(Choice.titleLines);

  List<Feed> get channels {
    final raw = _values['channels'];
    if (raw is List<Object?>) {
      final byName = {for (final feed in Feed.home) feed.name: feed};
      final selected = raw.map((key) => byName[key]).whereType<Feed>().toSet().toList();
      if (selected.isNotEmpty) return selected;
    }
    return Feed.home;
  }

  Feed get firstChannel {
    final wanted = Feed.home[value(Choice.startTab)];
    return channels.contains(wanted) ? wanted : channels.first;
  }

  void setChannels(List<Feed> list) {
    if (list.isEmpty || !list.every(Feed.home.contains)) return;
    final current = firstChannel;
    if (!list.contains(current)) _values[Choice.startTab.name] = Feed.home.indexOf(list.first);
    _save('channels', list.toSet().map((f) => f.name).toList());
  }

  bool on(Option key) => switch (_values[key.name]) {
    final bool v => v,
    _ => key.initial,
  };
  int value(Choice key) => switch (_values[key.name]) {
    final int n when key == Choice.language && (n < key.min || n > key.max) => key.initial,
    final int n => n.clamp(key.min, key.max),
    _ when tv && key == Choice.cardRatio => 1,
    _ when tv && key == Choice.titleSize => 16,
    _ => key.initial,
  };
  ThemeMode get theme => ThemeMode.values[value(Choice.theme)];
  BarStyle get navigation => BarStyle.values[value(Choice.navigation)];
  ReturnMode get back => ReturnMode.values[value(Choice.back)];
  String get filter => _values['filter'] is String ? _values['filter']! as String : '';

  static const lastPage = 4;
  List<int> get defaultOrder => tv ? const [3, 0, 1, 2] : const [0, 1, 2, 3];

  // Keep the profile reachable for settings, and at least two destinations
  // for the bottom bar. A corrupt old order must not silently hide pages.
  static bool _validOrder(List<Object?> ids) =>
      ids.length >= 2 &&
      ids.length <= 4 &&
      ids.contains(3) &&
      ids.every((id) => id is int && id >= 0 && id < 4) &&
      ids.toSet().length == ids.length;

  List<int> get order {
    final saved = _values['order'];
    if (saved is List<Object?> && _validOrder(saved)) return saved.cast<int>().toList();
    return defaultOrder;
  }

  int get startDestination {
    final wanted = value(Choice.startDestination);
    if (wanted == lastPage || order.contains(wanted)) return wanted;
    return order.contains(0) ? 0 : order.first;
  }

  int get initialDestination {
    final wanted = startDestination;
    if (wanted != lastPage) return wanted;
    final previous = _values['lastDestination'];
    if (!on(Option.privateMode) && previous is int && order.contains(previous)) return previous;
    return order.contains(0) ? 0 : order.first;
  }

  void rememberDestination(int id) {
    if (startDestination != lastPage ||
        on(Option.privateMode) ||
        !order.contains(id) ||
        _values['lastDestination'] == id) {
      return;
    }
    _values['lastDestination'] = id;
    _persist(notify: false);
  }

  void setOrder(List<int> list) {
    if (!_validOrder(list)) return;
    final start = startDestination;
    if (!list.contains(start) && start != lastPage) {
      _values[Choice.startDestination.name] = list.contains(0) ? 0 : list.first;
    }
    if (!list.contains(_values['lastDestination'])) _values.remove('lastDestination');
    _save('order', List<int>.of(list));
  }

  Set<String> get standardWords {
    final raw = _values['standardWords'];
    return raw is List<Object?> ? raw.whereType<String>().toSet() : const {};
  }

  // Persist a pending first launch before the user can change any settings.
  // Older versions only wrote preferences and per-user library data.
  static Future<bool> beginSetup(SharedPreferences store) async {
    final done = store.getBool('setup.done');
    if (done != null) return !done;
    final existing = store.getKeys().any(
      (key) => key == 'preferences' || key.startsWith('shelf.') || key.startsWith('downloads.'),
    );
    try {
      await store.setBool('setup.done', existing);
    } on Exception {
      // A storage failure must not prevent the app from opening.
    }
    return !existing;
  }

  Future<void> finishSetup() async {
    try {
      if (await _store.setBool('setup.done', true)) return;
    } on Exception {
      // Continue with in-memory preferences for this session.
    }
    if (!_closed) {
      failed = true;
      notifyListeners();
    }
  }

  int get wordingRevision => _wordingRevision;
  int _wordingRevision = 0;

  void setStandardWords(Set<String> keys) {
    _wordingRevision++;
    _save('standardWords', keys.toList()..sort());
  }

  void setFilter(String value) => _save('filter', value.trim());

  bool get canCheckUpdates => on(Option.autoCheckUpdates) && !on(Option.privateMode);

  bool beginUpdateCheck(DateTime now) {
    if (!canCheckUpdates) return false;
    final last = _values['lastUpdateCheck'];
    final time = now.millisecondsSinceEpoch;
    if (last is int && last <= time && time - last < Duration.millisecondsPerDay) return false;
    _values['lastUpdateCheck'] = time;
    _persist(notify: false);
    return true;
  }

  void toggle(Option key, bool v) {
    // Preserve independent live autoplay when an old combined switch is migrated.
    if (key == Option.autoplay) {
      final live = on(Option.autoplayLive);
      _values.putIfAbsent(Option.autoplayLive.name, () => live);
    }
    _save(key.name, v);
  }

  void select(Choice key, int v) => _save(key.name, v.clamp(key.min, key.max));
  void reset() {
    _wordingRevision++;
    _values.removeWhere((key, _) => key != 'looks');
    _persist();
  }

  void _save(String key, Object value) {
    _values[key] = value;
    _persist();
  }

  Future<void> _persist({bool notify = true}) async {
    if (notify) notifyListeners();
    try {
      if (await _store.setString('preferences', jsonEncode(_values))) return;
    } catch (_) {
      // The in-memory settings remain usable until the next launch.
    }
    if (!_closed) {
      failed = true;
      notifyListeners();
    }
  }

  bool _closed = false;
  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}

enum BlockType { keyword, author, video }

class VideoRules {
  VideoRules([Object? raw]) {
    if (raw is! Map<String, Object?>) return;
    for (final type in BlockType.values) {
      if (raw[type.name] case final Map<String, Object?> rows) {
        for (final entry in rows.entries) {
          if (entry.value case final String label) add(type, entry.key, label);
        }
      }
    }
  }

  final _rules = {for (final type in BlockType.values) type: <String, String>{}};
  Map<String, Object> get json => {for (final type in BlockType.values) type.name: _rules[type]!};
  Map<String, String> entries(BlockType type) => Map.unmodifiable(_rules[type]!);
  int get count => _rules.values.fold(0, (n, map) => n + map.length);
  static String keyword(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  static String normalize(BlockType type, String raw) {
    if (type == BlockType.keyword) return keyword(raw);
    final digits = raw.trim().toLowerCase().replaceFirst(
      type == BlockType.author ? RegExp(r'^(?:uid|oid)\s*') : RegExp(r'^ov\s*'),
      '',
    );
    if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return '';
    final id = int.tryParse(digits);
    return id != null && id > 0 ? id.toString() : '';
  }

  bool add(BlockType type, String value, String label) {
    final key = normalize(type, value);
    if (key.isEmpty || _rules[type]!.containsKey(key)) return false;
    _rules[type]![key] = label.trim();
    return true;
  }

  bool remove(BlockType type, String key) => _rules[type]!.remove(normalize(type, key)) != null;
  bool blocks(Entry item) {
    if (item.kind != Kind.video || count == 0) return false;
    if (_rules[BlockType.video]!.containsKey(item.id) ||
        _rules[BlockType.author]!.containsKey(item.uid)) {
      return true;
    }
    final words = _rules[BlockType.keyword]!;
    if (words.isEmpty) return false;
    final title = keyword(item.title);
    return words.keys.any(title.contains);
  }
}

// Drafts live only while the account is available in this app session.
class AccountDrafts {
  final text = <String, String>{};
  final creator = <String, ({CreatorDraft draft, bool existing})>{};
}

class SessionDrafts {
  final _main = <String, AccountDrafts>{};
  final _live = <String, Map<String, String>>{};

  void retain({required Set<String> main, required Set<String> live}) {
    _main.removeWhere((uid, _) => !main.contains(uid));
    _live.removeWhere((uid, _) => !live.contains(uid));
  }

  AccountDrafts main(String uid) => _main.putIfAbsent(uid, AccountDrafts.new);
  Map<String, String> live(String uid) => _live.putIfAbsent(uid, () => {});
}

class Shelf extends ChangeNotifier {
  Shelf(this._store, this.owner, {AccountDrafts? drafts}) : _drafts = drafts ?? AccountDrafts() {
    final raw = _store.getString(_key);
    if (raw == null) return;
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, Object?>) return;
      if (json['phrases'] case final List<Object?> rows) {
        final values = rows.whereType<String>().toList();
        if (validPhrases(values)) _phrases = values;
      }
      rules = VideoRules(json['videoRules']);
      for (final (key, list) in [('history', _history), ('saved', _saved)]) {
        final entries = json[key];
        if (entries is List<Object?>) {
          list.addAll(entries.map(Entry.fromSummary).whereType<Entry>());
        }
      }
      for (final (key, target) in [('positions', _positions), ('watched', _watched)]) {
        if (json[key] case final Map<String, Object?> values) {
          for (final e in values.entries) {
            if (e.value case final int n when n >= 0 && n <= 8640000000000000) target[e.key] = n;
          }
        }
      }
      if (json['queries'] case final List<Object?> queries) {
        _queries.addAll(queries.whereType<String>());
      }
      if (json['pinnedConversations'] case final List<Object?> pins) {
        _pinnedConversations.addAll(pins.whereType<String>().where(_validConversationId));
      }
      for (final (key, target) in [('savedImages', _savedImages), ('stickers', _stickers)]) {
        if (json[key] case final List<Object?> urls) {
          target.addAll(urls.whereType<String>().map(reusableImageUrl).nonNulls);
        }
      }
    } on FormatException {
      failed = true;
    }
  }
  final SharedPreferences _store;
  final String owner;
  VideoRules rules = VideoRules();
  int ruleRevision = 0;

  bool changeRule(BlockType type, String key, {String label = '', bool remove = false}) {
    if (_closed) return false;
    final changed = remove ? rules.remove(type, key) : rules.add(type, key, label);
    if (changed) {
      ruleRevision++;
      _persist();
    }
    return changed;
  }

  String get _key => 'shelf.$owner';
  final _history = <Entry>[], _saved = <Entry>[], _queries = <String>[];
  final _pinnedConversations = <String>{};
  final _savedImages = <String>{}, _stickers = <String>{};
  List<String> imageLinks({bool stickers = false}) =>
      (stickers ? _stickers : _savedImages).toList().reversed.toList();

  bool hasImage(String url, {bool sticker = false}) =>
      (sticker ? _stickers : _savedImages).contains(reusableImageUrl(url));

  bool toggleImage(String raw, {bool sticker = false}) {
    final url = reusableImageUrl(raw);
    if (_closed || url == null) return false;
    final images = sticker ? _stickers : _savedImages;
    if (!images.remove(url)) images.add(url);
    _persist();
    return true;
  }

  int pinRevision = 0;

  static bool _validConversationId(String id) => (int.tryParse(id) ?? 0) > 0;

  bool conversationPinned(String id) => _pinnedConversations.contains(id);

  void setConversationPinned(String id, bool pinned) {
    if (_closed || owner == 'guest' || !_validConversationId(id)) return;
    final changed = pinned ? _pinnedConversations.add(id) : _pinnedConversations.remove(id);
    if (!changed) return;
    pinRevision++;
    _persist();
  }

  // Only save explicitly edited phrases, never derive these from message drafts.
  List<String> _phrases = const [];
  List<String> get phrases => List.unmodifiable(_phrases);
  static bool validPhrases(List<String> values) =>
      values.length <= 8 &&
      values.every((s) => s.trim().isNotEmpty && s.characters.length <= 24 && !s.contains('\n'));

  void setPhrases(List<String> values) {
    if (_closed || !validPhrases(values)) return;
    _phrases = values.map((s) => s.trim()).toSet().toList();
    _persist();
  }

  // Account-scoped, memory-only state. Never persist drafts or message text.
  final AccountDrafts _drafts;
  Map<String, ({CreatorDraft draft, bool existing})> get creatorDrafts => _drafts.creator;
  String draft(String key) => _drafts.text[key] ?? '';
  void setDraft(String key, String value) {
    if (_closed) return;
    if (value.isEmpty) {
      _drafts.text.remove(key);
    } else {
      _drafts.text[key] = value;
    }
  }

  // Session-local overrides keep mixed timelines and open details in sync.
  final _likes = <String, ({bool liked, int count})>{};
  final _pendingLikes = <String>{};

  ({bool liked, int count})? likeOf(Entry entry) => _likes[entry.key];
  bool liking(Entry entry) => _pendingLikes.contains(entry.key);

  bool beginLike(Entry entry) {
    if (_closed || !_pendingLikes.add(entry.key)) return false;
    notifyListeners();
    return true;
  }

  void endLike(Entry entry, {bool? liked, int? count}) {
    if (_closed) return;
    _pendingLikes.remove(entry.key);
    if (liked != null && count != null) {
      _likes.remove(entry.key);
      _likes[entry.key] = (liked: liked, count: count.clamp(0, 1 << 40));
      if (_likes.length > 200) _likes.remove(_likes.keys.first);
    }
    notifyListeners();
  }

  int followingRevision = 0;
  void invalidateFollowing() {
    if (_closed) return;
    followingRevision++;
    notifyListeners();
  }

  int timelineRevision = 0;
  void invalidateTimeline() {
    if (_closed) return;
    timelineRevision++;
    notifyListeners();
  }

  int inboxRevision = 0;
  int favoritesRevision = 0;
  int favoritePostsRevision = 0;
  void invalidateInbox() {
    if (_closed) return;
    inboxRevision++;
    notifyListeners();
  }

  void invalidateFavorites({bool posts = false}) {
    if (_closed) return;
    if (posts) {
      favoritePostsRevision++;
    } else {
      favoritesRevision++;
    }
    notifyListeners();
  }

  final _positions = <String, int>{}, _watched = <String, int>{};
  bool failed = false, _closed = false;
  List<Entry> get history => List.unmodifiable(_history);
  List<Entry> get saved => List.unmodifiable(_saved);
  List<String> get queries => List.unmodifiable(_queries);
  int? knownPosition(Entry item) {
    final local = _positions[item.key];
    final remote = item.lastPosition;
    if (remote == null || remote < 0) return local;
    if (local == null || (item.openedAt ?? 0) > (_watched[item.key] ?? 0)) return remote;
    return local;
  }

  int position(Entry item) => knownPosition(item) ?? 0;
  int watchedAt(Entry item) {
    final local = _watched[item.key] ?? 0;
    final remote = item.openedAt ?? 0;
    return remote > local ? remote : local;
  }

  List<Entry> mergedHistory(Iterable<Entry> cloud) {
    final unique = {for (final item in _history) item.key: item};
    for (final entry in cloud) {
      final previous = unique[entry.key];
      if (previous == null || (entry.openedAt ?? 0) >= (previous.openedAt ?? 0)) {
        unique[entry.key] = entry;
      }
    }
    // Stable order for pre-migration rows and responses without timestamps.
    final rows = unique.values.indexed.toList();
    rows.sort((a, b) {
      final byTime = watchedAt(b.$2).compareTo(watchedAt(a.$2));
      return byTime == 0 ? a.$1.compareTo(b.$1) : byTime;
    });
    return [for (final (_, item) in rows) item];
  }

  bool contains(Entry item) => _saved.any((e) => e.key == item.key);

  final _coverRequests = <String>{};
  final _coverRetries = <String, DateTime>{};

  Future<void> repairCover(Entry item, Library library) async {
    final last = _coverRetries[item.key];
    if (_closed ||
        !_saved.contains(item) ||
        last != null && DateTime.now().difference(last) < const Duration(minutes: 1) ||
        !_coverRequests.add(item.key)) {
      return;
    }
    try {
      final result = await library.savedCover(item);
      final index = _saved.indexOf(item);
      if (_closed || index < 0 || result == null) return;
      _saved[index] = Entry(
        kind: item.kind,
        id: item.id,
        title: item.title,
        uid: item.uid,
        author: item.author,
        duration: item.duration,
        views: item.views,
        likes: item.likes,
        when: item.when,
        sensitive: item.sensitive || result.sensitive,
        cover: result.url,
      );
      await _persist();
    } on Exception {
      // Offline: retain the original row and retry on a later visit.
    } finally {
      _coverRequests.remove(item.key);
      if (!_closed && contains(item)) _coverRetries[item.key] = DateTime.now();
    }
  }

  void watch(Entry item, int seconds) {
    if (_closed) return;
    _history.removeWhere((e) => e.key == item.key);
    _history.insert(0, item);
    if (_history.length > 200) {
      final key = _history.removeLast().key;
      _positions.remove(key);
      _watched.remove(key);
    }
    _watched[item.key] = DateTime.now().millisecondsSinceEpoch;
    _positions[item.key] = seconds;
    _persist();
  }

  void restoreSaved(Entry item, int index) {
    if (_closed || contains(item)) return;
    _saved.insert(index.clamp(0, _saved.length), item);
    _persist();
  }

  void toggle(Entry item) {
    if (contains(item)) {
      _coverRetries.remove(item.key);
      _saved.removeWhere((e) => e.key == item.key);
    } else {
      _saved.insert(0, item);
    }
    _persist();
  }

  void search(String word) {
    _queries.remove(word);
    _queries.insert(0, word);
    if (_queries.length > 20) _queries.removeLast();
    _persist();
  }

  void removeQuery(String word) {
    if (_queries.remove(word)) _persist();
  }

  void clearQueries() {
    _queries.clear();
    _persist();
  }

  void clearHistory() {
    _history.clear();
    _positions.clear();
    _watched.clear();
    _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    try {
      if (await _store.setString(
        _key,
        jsonEncode({
          'history': _history.map((e) => e.summary).toList(),
          'saved': _saved.map((e) => e.summary).toList(),
          'positions': _positions,
          'watched': _watched,
          'queries': _queries,
          if (_pinnedConversations.isNotEmpty) 'pinnedConversations': _pinnedConversations.toList(),
          if (_savedImages.isNotEmpty) 'savedImages': _savedImages.toList(),
          if (_stickers.isNotEmpty) 'stickers': _stickers.toList(),
          if (_phrases.isNotEmpty) 'phrases': _phrases,
          'videoRules': rules.json,
        }),
      )) {
        return;
      }
    } catch (_) {
      // Display the storage warning alongside the local library.
    }
    if (!_closed) {
      failed = true;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
