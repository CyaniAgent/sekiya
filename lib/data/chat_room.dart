import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

enum RoomState { inactive, connecting, online, readOnly, retrying, denied, offline }

enum SendIssue { uncertain, rejected, rateLimited, sensitive, invalidReply, muted, tooLong }

typedef RoomQuote = ({int id, String uid, String name, String text, bool deleted});

@immutable
class RoomMessage {
  const RoomMessage(this.id, this.uid, this.name, this.text, this.time, this.quote);
  final int id;
  final String uid, name, text, time;
  final RoomQuote? quote;

  static RoomMessage? parse(ChatMessage message) {
    final id = int.tryParse(message.id ?? '') ?? 0;
    final uid = message.userId ?? '';
    final text = message.string('content') ?? '';
    if (id <= 0 ||
        uid.isEmpty ||
        text.trim().isEmpty ||
        (message.room != null && message.room != 'main')) {
      return null;
    }
    final reply = message.reply;
    final name = message.username?.trim() ?? '';
    return RoomMessage(
      id,
      uid,
      name.isEmpty ? 'UID $uid' : name,
      text,
      message.createdAt ?? '',
      reply == null
          ? null
          : (
              id: int.tryParse(reply['id'].toString()) ?? 0,
              uid: reply['uid']?.toString() ?? '',
              name: reply['username']?.toString() ?? '',
              text: reply['content']?.toString() ?? '',
              deleted: reply['deleted'] == true || reply['deleted'] == 1,
            ),
    );
  }
}

/// One account, one visible room. The UI owns the editable draft. No frames,
/// connection errors (which can contain a signed URL) or tokens are logged.
class ChatRoom extends ChangeNotifier {
  ChatRoom(this._api, this.owner) : _session = _api.token;
  static const limit = 300;
  static const _pageSize = 50;
  static const _liveWindow = 1000;
  int _window = _liveWindow;
  final OttohubClient _api;
  final String owner;
  final String? _session;
  final _rows = <int, RoomMessage>{};
  final _deleted = <int>{};
  final _blocked = <String, String>{};
  List<RoomMessage> _visible = const [];
  List<RoomMessage> get messages => _visible;
  Map<String, String> get blocks => Map.unmodifiable(_blocked);
  bool hidden(RoomQuote quote) =>
      quote.deleted || _deleted.contains(quote.id) || _blocked.containsKey(quote.uid);
  bool contains(int id) => _rows.containsKey(id);
  RoomState state = RoomState.inactive;
  String announcement = '';
  int? online;
  bool muted = false;
  String muteReason = '';
  DateTime? mutedUntil;
  bool olderBusy = false, hasOlder = false, historyFailed = false, changing = false;
  int? _oldest;
  int _run = 0, _attempts = 0;
  bool _active = false, _closed = false;
  OttohubCancellationToken? _requests;
  OttohubChatConnection? _connection;
  StreamSubscription<Object?>? _subscription;
  Timer? _retry, _ping, _timeout, _unmute, _receipt;
  ({String text, int? quote, int after})? _pending;
  bool get sending => _pending != null;
  int delivered = 0;
  SendIssue? issue;
  bool get _sameAccount => !_closed && _session != null && _session == _api.token;
  bool _current(int run) => _active && _sameAccount && run == _run;
  bool get canSend => _sameAccount && state == RoomState.online && !muted && !sending;
  bool get canManage =>
      _sameAccount && !changing && (state == RoomState.online || state == RoomState.readOnly);

  void setActive(bool value) {
    if (_closed || value == _active) return;
    _active = value;
    if (value) {
      retry();
    } else {
      _stop();
      state = RoomState.inactive;
      notifyListeners();
    }
  }

  void retry() {
    if (!_active || _closed) return;
    _attempts = 0;
    unawaited(_open());
  }

  Future<void> _open() async {
    _stop();
    if (!_sameAccount) {
      state = RoomState.denied;
      notifyListeners();
      return;
    }
    final run = _run;
    state = RoomState.connecting;
    historyFailed = false;
    notifyListeners();
    final requests = _requests = OttohubCancellationToken();
    try {
      // The typed exchange writes into the shared client before the caller
      // can check account changes. Install the credential only after checking.
      if (_api.chatToken == null) {
        final response = await _api.raw.request(
          method: 'POST',
          path: '/api/auth/exchange',
          host: ApiHost.chat,
          body: {'main_token': _session},
          cancellationToken: requests,
        );
        if (!_current(run)) return;
        if (response.data case {'chat_token': final String token} when token.isNotEmpty) {
          _api.chatToken = token;
        } else {
          throw const FormatException();
        }
      }
      final blocks = await _api.withCancellationToken(requests, () => _api.chat.blocks());
      if (!_current(run)) return;
      _blocked.clear();
      for (final block in blocks.data.items) {
        final id = block.userId;
        if (id != null && id.isNotEmpty) _blocked[id] = block.username ?? '';
      }
      _rows.removeWhere((_, row) => _blocked.containsKey(row.uid));
      _sort();

      // The SDK wrapper exposes the frame stream but not the independent
      // handshake future. Observe both error paths without logging the URL.
      final uri = _api.options.chatBaseUri;
      final channel = _api.options.webSocketConnector(
        uri.replace(
          scheme: uri.scheme == 'https' ? 'wss' : 'ws',
          path: '/ws',
          queryParameters: {'room': 'main', 'token': _api.chatToken!},
        ),
      );
      final socket = _connection = OttohubChatConnection(channel);
      _timeout = Timer(const Duration(seconds: 15), () => _lost(run));
      _subscription = socket.stream.listen(
        (data) => _frame(run, data),
        onDone: () => _lost(run),
        onError: (Object _) => _lost(run),
        cancelOnError: true,
      );
      await channel.ready;
    } catch (error) {
      _failed(run, error);
    }
  }

  void _failed(int run, Object error) {
    if (!_current(run)) return;
    final denied =
        error is OttohubApiException && (error.statusCode == 401 || error.statusCode == 403);
    if (denied && _api.chatToken != null && _attempts == 0) {
      _api.chatToken = null;
      _lost(run);
    } else {
      _lost(run, denied: denied);
    }
  }

  // Subscribe before taking the snapshot. Events arriving while it loads
  // stay in the stream and are deduplicated against the snapshot by ID.
  Future<void> _join(int run, Map<String, Object?> welcome) async {
    final member = welcome['role'] == 'member';
    if (member && welcome['uid']?.toString() != owner) {
      _api.chatToken = null;
      _lost(run, denied: true);
      return;
    }
    final subscription = _subscription!;
    subscription.pause();
    try {
      final result = await _api.withCancellationToken(
        _requests!,
        () => _api.chat.roomHistory('main', limit: _pageSize),
      );
      if (!_current(run)) return;
      final history = result.data;
      announcement = history.pinnedAnnouncement?.string('content') ?? '';
      _rows.clear();
      _oldest = null;
      _window = _liveWindow;
      _merge(history.messages);
      _timeout?.cancel();
      _ping = Timer.periodic(const Duration(seconds: 25), (_) {
        if (!_current(run)) return;
        try {
          _connection!.send({'type': 'ping'});
        } catch (_) {
          _lost(run);
        }
      });
      state = member ? RoomState.online : RoomState.readOnly;
      _attempts = 0;
      _mute(welcome['mute']);
      if (welcome.containsKey('pinned_announcement')) _pin(welcome['pinned_announcement']);
      subscription.resume();
      notifyListeners();
    } catch (error) {
      _failed(run, error);
    }
  }

  void _merge(List<ChatMessage> incoming) {
    final previous = _oldest;
    for (final message in incoming) {
      final id = int.tryParse(message.id ?? '') ?? 0;
      if (id > 0 && (_oldest == null || id < _oldest!)) _oldest = id;
      final row = RoomMessage.parse(message);
      if (row != null && !_deleted.contains(row.id) && !_blocked.containsKey(row.uid)) {
        _rows.putIfAbsent(row.id, () => row);
      }
    }
    hasOlder = incoming.length >= _pageSize && _oldest != null && previous != _oldest;
    _sort();
  }

  void _sort() {
    final rows = _rows.values.toList()..sort((a, b) => b.id.compareTo(a.id));
    // Explicit history requests can extend the window. Cap idle live growth
    // while retaining a valid cursor for retrieving displaced messages.
    if (rows.length > _window) {
      for (final row in rows.skip(_window)) {
        _rows.remove(row.id);
      }
      rows.length = _window;
      _oldest = rows.last.id;
      hasOlder = true;
    }
    _visible = List.unmodifiable(rows);
  }

  Future<void> earlier() async {
    if (!hasOlder || olderBusy || !_current(_run) || _requests == null) return;
    final run = _run;
    olderBusy = true;
    historyFailed = false;
    notifyListeners();
    try {
      final result = await _api.withCancellationToken(
        _requests!,
        () => _api.chat.roomHistory('main', beforeId: '$_oldest', limit: _pageSize),
      );
      if (_current(run)) {
        final requested = _rows.length + result.data.messages.length;
        if (requested > _window) _window = requested;
        _merge(result.data.messages);
      }
    } catch (_) {
      if (_current(run)) historyFailed = true;
    } finally {
      if (_current(run)) {
        olderBusy = false;
        notifyListeners();
      }
    }
  }

  void _lost(int run, {bool denied = false}) {
    if (!_current(run)) return;
    _stop();
    if (denied || _attempts >= 6) {
      state = denied ? RoomState.denied : RoomState.offline;
    } else {
      state = RoomState.retrying;
      _retry = Timer(Duration(seconds: 1 << _attempts++), _open);
    }
    notifyListeners();
  }

  void _frame(int run, Object? data) {
    if (!_current(run) || data is! String) return;
    final Object? decoded;
    try {
      decoded = jsonDecode(data);
    } on FormatException {
      return;
    }
    if (decoded is! Map<String, Object?>) return;
    final frame = decoded;
    if (frame['room'] != null && frame['room'] != 'main') return;
    if (state == RoomState.connecting && frame['type'] == 'message') return;
    final id = int.tryParse(frame['id'].toString());
    switch (frame['type']) {
      case 'welcome':
        if (state == RoomState.connecting) unawaited(_join(run, frame));
        return;
      case 'online_count':
        online = int.tryParse(frame['count'].toString());
      case 'message':
        final row = RoomMessage.parse(ChatMessage(frame));
        if (row == null ||
            _blocked.containsKey(row.uid) ||
            _deleted.contains(row.id) ||
            _rows.containsKey(row.id)) {
          return;
        }
        _rows[row.id] = row;
        _sort();
        final pending = _pending;
        if (pending != null &&
            row.uid == owner &&
            row.id > pending.after &&
            row.text == pending.text &&
            row.quote?.id == pending.quote) {
          delivered++;
          _finish(null);
        }
      case 'message_deleted':
        if (id == null || id <= 0) return;
        _remove(id);
      case 'pinned_announcement':
        _pin(frame['pinned_announcement']);
      case 'muted':
        if (frame['uid']?.toString() != owner) return;
        _mute(frame);
        if (sending) _finish(SendIssue.muted);
      case 'error':
        if (frame['code'] == 'account_banned' || frame['code'] == 'login_required') {
          _api.chatToken = null;
          _lost(run, denied: true);
          return;
        }
        _finish(switch (frame['code']) {
          'rate_limited' => SendIssue.rateLimited,
          'warn' => SendIssue.sensitive,
          'muted' => SendIssue.muted,
          'invalid_reply_to' || 'reply_target_deleted' => SendIssue.invalidReply,
          'too_long_message' => SendIssue.tooLong,
          _ => SendIssue.rejected,
        });
      default:
        return;
    }
    notifyListeners();
  }

  void _pin(Object? value) {
    announcement = value is Map ? value['content']?.toString() ?? '' : '';
  }

  void _mute(Object? value) {
    _unmute?.cancel();
    muted = value is Map;
    muteReason = value is Map ? value['reason']?.toString() ?? '' : '';
    mutedUntil = value is Map
        ? DateTime.tryParse(value['muted_until'].toString())?.toLocal()
        : null;
    if (mutedUntil case final DateTime until) {
      final remaining = until.difference(DateTime.now());
      if (remaining.isNegative) {
        muted = false;
      } else {
        _unmute = Timer(remaining, () {
          muted = false;
          if (issue == SendIssue.muted) issue = null;
          notifyListeners();
        });
      }
    }
  }

  bool send(String draft, {int? replyTo}) {
    final text = draft.trim();
    if (!canSend ||
        text.isEmpty ||
        text.length > limit ||
        (replyTo != null && !_rows.containsKey(replyTo))) {
      return false;
    }
    _pending = (text: text, quote: replyTo, after: messages.firstOrNull?.id ?? 0);
    issue = null;
    try {
      _connection!.send({'type': 'message', 'content': text, 'reply_to': ?replyTo});
    } catch (_) {
      _lost(_run);
      return false;
    }
    _receipt = Timer(const Duration(seconds: 12), () {
      _finish(SendIssue.uncertain);
      notifyListeners();
    });
    notifyListeners();
    return true;
  }

  void _finish(SendIssue? failure) {
    _receipt?.cancel();
    _pending = null;
    issue = failure;
  }

  void _remove(int id) {
    _deleted.add(id);
    _rows.remove(id);
    _sort();
  }

  Future<bool> delete(int id) async {
    if (_rows[id]?.uid != owner) return false;
    return _change(() => _api.chat.deleteMessage('$id'), () => _remove(id));
  }

  Future<bool> block(String uid, String name, {bool remove = false}) async {
    if (uid == owner || (int.tryParse(uid) ?? 0) <= 0 || remove != _blocked.containsKey(uid)) {
      return false;
    }
    return _change(() => remove ? _api.chat.removeBlock(uid) : _api.chat.addBlock(uid), () {
      if (remove) {
        _blocked.remove(uid);
      } else {
        _blocked[uid] = name;
        _rows.removeWhere((_, row) => row.uid == uid);
        _sort();
      }
    });
  }

  Future<bool> _change(Future<void> Function() action, VoidCallback apply) async {
    if (!canManage) return false;
    final run = _run;
    changing = true;
    notifyListeners();
    try {
      await _api.withCancellationToken(_requests!, action);
      if (!_current(run)) return false;
      apply();
      return true;
    } catch (_) {
      return false;
    } finally {
      if (_current(run)) {
        changing = false;
        notifyListeners();
      }
    }
  }

  void _stop() {
    _run++;
    _retry?.cancel();
    _ping?.cancel();
    _timeout?.cancel();
    _unmute?.cancel();
    if (sending) _finish(SendIssue.uncertain);
    _requests?.cancel();
    _requests = null;
    _subscription?.cancel().ignore();
    _connection?.close().ignore();
    _subscription = null;
    _connection = null;
    online = null;
    changing = false;
    olderBusy = false;
  }

  @override
  void dispose() {
    _closed = true;
    _stop();
    super.dispose();
  }
}
