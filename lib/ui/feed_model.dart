import 'package:flutter/foundation.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../data/library.dart';
import '../data/mapping.dart';
import '../domain/content.dart';

class FeedModel extends ChangeNotifier {
  FeedModel(this.library, this.query, {this.parent = 0, this.ascending, this.onReplySent});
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

  bool _failedRefresh = false;
  OttohubCancellationToken? _prefetch;
  Future<PageData?>? _ahead;
  DateTime? _started;

  /// Paint the last public page immediately and revalidate in the background.
  Future<void> open({required bool cache}) {
    final previous = cache ? library.recent(query) : null;
    if (previous != null) _items = List.unmodifiable(previous.entries);
    return refresh();
  }

  void preload() {
    if (_ahead != null ||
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
    final token = _prefetch = OttohubCancellationToken();
    _started = DateTime.now();
    _ahead = _prepare(_offset, token);
  }

  Future<PageData?> _prepare(int offset, OttohubCancellationToken token) async {
    try {
      return await library.load(query, offset, token);
    } on Exception {
      return null;
    }
  }

  void cancelPreload() {
    _prefetch?.cancel();
    _prefetch = null;
    _ahead = null;
    _started = null;
  }

  Future<void> refresh() => _fetch(true);
  Future<void> retry() => _failedRefresh ? refresh() : next();
  Future<void> next() async {
    if (!busy && more) await _fetch(false);
  }

  Future<void> _fetch(bool reset) async {
    _request?.cancel();
    if (reset ||
        _started != null && DateTime.now().difference(_started!) > const Duration(seconds: 30)) {
      cancelPreload();
    }
    final ahead = _ahead;
    final request = _request = _prefetch ?? OttohubCancellationToken();
    _ahead = null;
    _prefetch = null;
    _started = null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final prepared = ahead == null ? null : await ahead;
      if (_request != request) return;
      final result =
          prepared ??
          await library.load(
            query,
            reset ? 0 : _offset,
            request,
            parent: parent,
            ascending: ascending,
          );
      if (_request != request) return;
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
