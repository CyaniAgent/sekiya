import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

typedef LiveComment = ({
  int id,
  int thread,
  String uid,
  String author,
  String text,
  String time,
  String? quote,
  int? quoteId,
  bool pinned,
});

enum LiveChatIssue { unavailable, expired, refused, unconfirmed, tooFast, tooLong }

String _plain(String text) => text
    .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'</?span(?:\s+style="[^"]*")?>', caseSensitive: false), '')
    .replaceAll('&lt;', '<')
    .replaceAll('&gt;', '>')
    .replaceAll('&quot;', '"')
    .replaceAll('&#39;', "'")
    .replaceAll('&amp;', '&')
    .trim();

String _escape(String text) => text
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#39;');

List<LiveComment> _comments(List<Object?> list) {
  final result = <int, LiveComment>{};
  for (final json in list.whereType<Map<String, Object?>>()) {
    final row = ApiObject(json);
    final id = row.integer('bcid') ?? 0;
    final text = _plain(row.string('content') ?? '');
    if (id <= 0 || text.isEmpty || result.containsKey(id)) continue;
    final parent = row.integer('parent_bcid') ?? 0;
    final quoted = row.object('parent');
    final quote = quoted?['content'];
    result[id] = (
      id: id,
      thread: parent > 0 ? parent : id,
      uid: row.string('uid') ?? '',
      author: row.string('username') ?? '',
      text: text,
      time: row.string('time') ?? '',
      quote: quote is String ? '${quoted?['username'] ?? ''} · ${_plain(quote)}' : null,
      quoteId: parent > 0 && parent != id ? parent : null,
      pinned: row.integer('is_pinned') == 1 || json['is_pinned'] == true,
    );
    if (result.length == 100) break;
  }
  // A pinned comment can be returned before newer replies. The list view is reversed.
  return result.values.toList()..sort((a, b) => b.id.compareTo(a.id));
}

/// otoo.live uses room-scoped HTTP snapshots, independently of OTTOchat.
/// A chat instance belongs to one verified live identity (or a guest).
class LiveChat extends ChangeNotifier {
  LiveChat(this._api, String room, {required bool signedIn})
    : _path = '/api/live/room/${Uri.encodeComponent(room)}/danmaku',
      _token = signedIn ? _api.liveToken : null;

  static const limit = 300;
  static const _interval = Duration(seconds: 5);
  final OttohubClient _api;
  final String _path;
  final String? _token;
  Timer? _timer, _cooldown;
  OttohubCancellationToken? _read, _write;
  bool _active = false, _disposed = false;
  bool loaded = false, disabled = false;
  LiveChatIssue? readIssue, sendIssue;
  List<LiveComment> comments = const [];

  bool get sending => _write != null;
  bool get cooling => _cooldown != null;
  bool get expired => readIssue == LiveChatIssue.expired || sendIssue == LiveChatIssue.expired;
  bool get _sameSession => _token == null || _api.liveToken == _token;
  bool get canSend =>
      _active &&
      loaded &&
      !disabled &&
      !sending &&
      !cooling &&
      !expired &&
      _token != null &&
      _token.isNotEmpty &&
      _sameSession;
  Map<String, String> get _headers => {if (_token != null) 'Authorization': 'Bearer $_token'};

  void setActive(bool active) {
    if (_disposed || _active == active) return;
    _active = active;
    if (active) {
      unawaited(refresh());
    } else {
      _cancelRead();
    }
  }

  void _cancelRead() {
    _timer?.cancel();
    _read?.cancel();
    _read = null;
  }

  Future<void> refresh() async {
    if (!_active || _read != null || sending || expired) return;
    if (!_sameSession) return;
    _timer?.cancel();
    final request = _read = OttohubCancellationToken();
    try {
      final response = await _api.raw.request(
        host: ApiHost.live,
        method: 'GET',
        path: _path,
        headers: _headers,
        query: const {'offset': 0, 'num': 100, 'asc': 0},
        cancellationToken: request,
      );
      if (request != _read || !_sameSession) return;
      final raw = response.raw;
      final list = raw['list'];
      if (response.status != 'success' || list is! List<Object?>) throw const FormatException();
      disabled =
          {true, 1, '1'}.contains(raw['danmaku_disabled']) ||
          raw.containsKey('bid') && (ApiObject(raw).integer('bid') ?? 0) <= 0;
      comments = _comments(list);
      loaded = true;
      readIssue = null;
    } on Exception catch (error) {
      if (request != _read || !_sameSession) return;
      readIssue = error is OttohubApiException && error.statusCode == 401 && _token != null
          ? LiveChatIssue.expired
          : LiveChatIssue.unavailable;
    } finally {
      if (request == _read) {
        _read = null;
        if (_sameSession && !expired && !disabled) _timer = Timer(_interval, refresh);
        notifyListeners();
      }
    }
  }

  Future<bool> send(String input, {LiveComment? reply}) async {
    final text = input.trim();
    if (text.isEmpty || !canSend) return false;
    if (text.length > limit) {
      sendIssue = LiveChatIssue.tooLong;
      notifyListeners();
      return false;
    }
    _cancelRead();
    final request = _write = OttohubCancellationToken();
    sendIssue = null;
    notifyListeners();
    try {
      final response = await _api.raw.request(
        host: ApiHost.live,
        method: 'POST',
        path: _path,
        headers: _headers,
        body: {'content': _escape(text), 'parent_bcid': reply?.thread ?? 0},
        cancellationToken: request,
      );
      if (_disposed || !_sameSession) return false;
      if (response.status != 'success') {
        sendIssue = LiveChatIssue.unconfirmed;
        return false;
      }
      _startCooldown();
      return true;
    } on Exception catch (error) {
      if (_disposed || !_sameSession) return false;
      sendIssue = switch (error) {
        OttohubApiException(statusCode: 401) => LiveChatIssue.expired,
        OttohubApiException(statusCode: 429) => LiveChatIssue.tooFast,
        OttohubApiException(statusCode: < 500) => LiveChatIssue.refused,
        _ => LiveChatIssue.unconfirmed,
      };
      if (sendIssue == LiveChatIssue.tooFast) _startCooldown();
      return false;
    } finally {
      _write = null;
      if (!_disposed) {
        notifyListeners();
        // Only refresh the list. Never re-submit an unconfirmed message.
        unawaited(refresh());
      }
    }
  }

  void _startCooldown() {
    _cooldown = Timer(_interval, () {
      _cooldown = null;
      if (sendIssue == LiveChatIssue.tooFast) sendIssue = null;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _disposed = true;
    _active = false;
    _cancelRead();
    _write?.cancel();
    _cooldown?.cancel();
    super.dispose();
  }
}
