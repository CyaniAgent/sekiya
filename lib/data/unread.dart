import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../domain/content.dart';

/// Read-only counters. A stale request must never populate another user's badge.
class Unread extends ChangeNotifier with WidgetsBindingObserver {
  Unread(this._api) {
    WidgetsBinding.instance.addObserver(this);
  }
  final OttohubClient _api;
  int? _session;
  final _counts = <Feed, int>{};
  Timer? _timer;
  DateTime? _lastRefresh;
  OttohubCancellationToken? _request;
  bool _closed = false;
  bool _refreshAfterRead = false;
  int count(Feed? feed) =>
      feed == null ? _counts.values.fold<int>(0, (a, b) => a + b) : _counts[feed] ?? 0;

  void bind(int? session) {
    if (_session == session) return;
    _session = session;
    _stop();
    if (_counts.isNotEmpty) {
      _counts.clear();
      notifyListeners();
    }
    final state = WidgetsBinding.instance.lifecycleState;
    if (session != null && (state == null || state == AppLifecycleState.resumed)) _start();
  }

  void _start() {
    if (_session == null || _timer != null || _closed) return;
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
        if (n == null || n < 0 || _counts[feed] == n) return;
        _counts[feed] = n;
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

  @override
  void dispose() {
    _closed = true;
    _stop();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
