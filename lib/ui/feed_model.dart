import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../data/library.dart';
import '../data/mapping.dart';
import '../domain/content.dart';

class FeedModel extends ChangeNotifier {
  FeedModel(
    this.library,
    this.query, {
    this.parent = 0,
    this.ascending,
    this.onReplySent,
    this.onPage,
    this._elapsed,
  });
  final ValueChanged<List<Entry>>? onPage;
  final VoidCallback? onReplySent;
  final _sentReplies = <String, int>{};

  int replyCount(Entry item) => item.comments + (_sentReplies[item.id] ?? 0);

  void recordReply(Entry item) {
    _sentReplies[item.id] = (_sentReplies[item.id] ?? 0) + 1;
    notifyListeners();
  }

  final int parent;
  final bool? ascending;
  final Library library;
  final Query query;
  List<Entry> _items = const [];
  List<Entry> get items => _items;
  bool busy = false, more = true;
  int _offset = 0;
  String? error;
  OttohubCancellationToken? _request;

  final _clock = Stopwatch()..start();
  final Duration Function()? _elapsed;
  Duration get _now => _elapsed?.call() ?? _clock.elapsed;
  static const _preloadLifetime = Duration(seconds: 30);
  Duration _preloadLeadTime = const Duration(milliseconds: 550);
  Duration get preloadLeadTime => _preloadLeadTime;
  bool _failedRefresh = false;
  ({int epoch, Duration started, OttohubCancellationToken token, Future<PageData?> page})? _ahead;

  void _discardExpiredPreload() {
    final ahead = _ahead;
    if (ahead != null &&
        (ahead.epoch != library.preloadEpoch || _now - ahead.started >= _preloadLifetime)) {
      cancelPreload();
    }
  }

  /// Paint the last public page immediately and revalidate in the background.
  Future<void> open({required bool cache}) {
    final previous = cache ? library.recent(query) : null;
    if (previous != null) _items = List.unmodifiable(previous.entries);
    return refresh();
  }

  void preload() {
    _discardExpiredPreload();
    final epoch = library.preloadEpoch;
    if (epoch == null ||
        _ahead != null ||
        busy ||
        !more ||
        error != null ||
        items.isEmpty ||
        query.feed.private ||
        !const {
          Feed.latest,
          Feed.recommended,
          Feed.popular,
          Feed.images,
          Feed.channels,
          Feed.posts,
          Feed.hotPosts,
          Feed.media,
          Feed.uploads,
          Feed.authorPosts,
          Feed.related,
          Feed.channelItems,
        }.contains(query.feed)) {
      return;
    }
    final token = OttohubCancellationToken();
    _ahead = (epoch: epoch, started: _now, token: token, page: _prepare(_offset, token));
  }

  Future<PageData?> _prepare(int offset, OttohubCancellationToken token) async {
    try {
      return await _load(offset, token);
    } on Exception {
      return null;
    }
  }

  Future<PageData> _load(int offset, OttohubCancellationToken token) async {
    final started = _now;
    final result = await library.load(query, offset, token, parent: parent, ascending: ascending);
    if (!token.isCancelled) {
      final sample = (_now - started).inMilliseconds.clamp(250, 1500);
      _preloadLeadTime = Duration(
        milliseconds: (_preloadLeadTime.inMilliseconds * .7 + sample * .3).round(),
      );
    }
    return result;
  }

  void cancelPreload() {
    final ahead = _ahead;
    _ahead = null;
    if (ahead == null) return;
    ahead.token.cancel();
    if (!kReleaseMode) developer.Timeline.instantSync('Feed preload discarded');
  }

  Future<void> refresh() => _fetch(true);
  Future<void> retry() => _failedRefresh ? refresh() : next();
  Future<void> next() async {
    if (!busy && more) await _fetch(false);
  }

  Future<void> _fetch(bool reset) async {
    _request?.cancel();
    if (reset) {
      cancelPreload();
    } else {
      _discardExpiredPreload();
    }
    final ahead = _ahead;
    final request = _request = ahead?.token ?? OttohubCancellationToken();
    _ahead = null;
    busy = true;
    error = null;
    notifyListeners();
    final started = _now;
    try {
      final prepared = ahead == null ? null : await ahead.page;
      if (_request != request) return;
      if (ahead != null && ahead.epoch != library.preloadEpoch) return;
      final result = prepared ?? await _load(reset ? 0 : _offset, request);
      if (_request != request) return;
      if (!kReleaseMode && !reset) {
        developer.Timeline.instantSync(
          'Feed next page',
          arguments: {'usedPreload': prepared != null, 'waitMs': (_now - started).inMilliseconds},
        );
      }
      onPage?.call(result.entries);
      final entries = {
        if (!reset)
          for (final item in _items) item.key: item,
      };
      final count = entries.length;
      if (reset) _sentReplies.clear();
      for (final item in result.entries) {
        entries[item.key] = item;
      }
      _items = List.unmodifiable(entries.values);
      more = result.more && entries.length > count;
      _offset = result.next;
    } catch (e) {
      if (_request == request) {
        _failedRefresh = reset;
        error = errorText(e);
      }
    } finally {
      if (_request == request) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _request?.cancel();
    _request = null;
    cancelPreload();
    super.dispose();
  }
}
