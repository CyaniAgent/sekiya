import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../domain/content.dart';

/// Unread counters and local read state. A stale request must never populate another user's badge.
class Unread extends ChangeNotifier with WidgetsBindingObserver {
  Unread(this._api) {
    WidgetsBinding.instance.addObserver(this);
  }
  final OttohubClient _api;
  int? _session;
  bool _polling = false;
  final _threads = <String, ({int count, int stamp})>{};
  final _seen = <String, ({int count, int stamp})>{};
  final _counts = <Feed, int>{};
  // The server can return the previous unread count for a short time after a
  // read request. Keep the locally acknowledged baseline so old badges do not
  // reappear while a genuinely newer notification still increases the count.
  final _acknowledged = <Feed, int>{};
  Timer? _timer;
  DateTime? _lastRefresh;
  OttohubCancellationToken? _request;
  bool _closed = false;
  bool _refreshAfterRead = false;
  int count(Feed? feed) =>
      feed == null ? _counts.values.fold<int>(0, (a, b) => a + b) : _counts[feed] ?? 0;

  void bind(int? session, {required bool polling}) {
    if (_session == session && _polling == polling) return;
    if (_session != session) {
      _threads.clear();
      _seen.clear();
    }
    _session = session;
    _polling = polling;
    _stop();
    _acknowledged.clear();
    _counts.clear();
    notifyListeners();
    final state = WidgetsBinding.instance.lifecycleState;
    if (session != null && (state == null || state == AppLifecycleState.resumed)) _start();
  }

  void _start() {
    if (!_polling || _session == null || _timer != null || _closed) return;
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    unawaited(refresh());
  }

  void _stop() {
    _refreshAfterRead = false;
    _lastRefresh = null;
    _timer?.cancel();
    _timer = null;
    _request?.cancel();
    _request = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _stop();
    }
  }

  Future<void> refresh({bool ifStale = false, bool afterRead = false}) async {
    if (ifStale &&
        _lastRefresh != null &&
        DateTime.now().difference(_lastRefresh!) < const Duration(seconds: 10)) {
      return;
    }
    if (_closed || _session == null || _timer == null) return;
    if (_request != null) {
      if (afterRead) _refreshAfterRead = true;
      return;
    }
    final token = _request = OttohubCancellationToken();
    final m = _api.messages;
    Future<void> read(Feed feed, Future<ApiResponse<ApiObject>> Function() load) async {
      try {
        final response = await _api.withCancellationToken(token, load);
        if (_request != token) return;
        final data = response.data;
        final n =
            data.integer('new_message_num') ??
            data.integer('unread_count') ??
            int.tryParse(response.raw['new_message_num']?.toString() ?? '');
        if (n == null || n < 0) return;
        // When the server count drops, retire the matching local deductions.
        final visible = count(feed);
        final pending = (_acknowledged[feed] ?? 0).clamp(0, (n - visible).clamp(0, n));
        _acknowledged[feed] = pending;
        final remaining = n - pending;
        if (_counts[feed] == remaining) return;
        _counts[feed] = remaining;
        notifyListeners();
      } on Exception {
        // A failed category must not erase the other counts.
      }
    }

    try {
      await Future.wait([
        read(Feed.inbox, m.unreadCount),
        read(Feed.replies, m.commentRepliesUnreadCount),
        read(Feed.mentions, m.mentionsUnreadCount),
        read(Feed.moderation, _api.moderation.unreadCount),
      ]);
    } finally {
      if (_request == token) {
        _request = null;
        _lastRefresh = DateTime.now();
        if (_refreshAfterRead) {
          _refreshAfterRead = false;
          unawaited(refresh());
        }
      }
    }
  }

  // Remember only a fingerprint, never the private message text.
  void observeInbox(int session, List<Entry> rows) {
    if (_session != session) return;
    for (final row in rows) {
      if (row.unread == 0) {
        _threads.remove(row.id);
        _seen.remove(row.id);
        continue;
      }
      final snapshot = (count: row.unread, stamp: Object.hash(row.when, row.description));
      _threads[row.id] = snapshot;
      final seen = _seen[row.id];
      if (seen != null && snapshot.count <= seen.count && snapshot != seen) {
        _seen.remove(row.id);
      }
    }
  }

  int conversationCount(Entry row) =>
      (row.unread - (_seen[row.id]?.count ?? 0)).clamp(0, row.unread);

  void openThread(String uid) {
    final thread = _threads[uid];
    final seen = _seen[uid];
    if (thread == null || seen == thread) return;
    _seen[uid] = thread;
    _deduct(Feed.inbox, thread.count - (seen?.count ?? 0));
    notifyListeners();
  }

  void _deduct(Feed feed, int amount) {
    final previous = count(feed);
    final delta = amount.clamp(0, previous);
    _acknowledged[feed] = (_acknowledged[feed] ?? 0) + delta;
    _counts[feed] = previous - delta;
  }

  void acknowledge(Feed feed) {
    if (_session == null || count(feed) == 0) return;
    _deduct(feed, count(feed));
    notifyListeners();
  }

  Future<void> _markAll(Feed feed) async {
    try {
      switch (feed) {
        case Feed.replies:
          await _api.messages.markAllCommentRepliesRead();
        case Feed.mentions:
          await _api.messages.markAllMentionsRead();
        default:
          return;
      }
    } on Exception {
      // Keep the local acknowledgement. The next refresh can recover from a
      // failed write without making the badge flicker back immediately.
    }
  }

  Future<void> markAllMessages() async {
    if (_session == null) return;
    _seen.addAll(_threads);
    for (final feed in Feed.messages) {
      _deduct(feed, count(feed));
    }
    notifyListeners();
    await Future.wait([_markAll(Feed.replies), _markAll(Feed.mentions)]);
  }

  @override
  void dispose() {
    _closed = true;
    _stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
