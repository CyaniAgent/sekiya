import 'package:flutter/foundation.dart';

import 'library.dart';

typedef FollowState = ({int? status, bool busy});

/// Scoped to one signed-in account. Multiple visible posts may have the same author.
class Follows extends ChangeNotifier {
  Follows(this.owner, this._library);
  final String owner;
  final Library _library;
  final _entries = <String, ({int status, DateTime at})>{};
  final _pending = <String>{};
  bool _closed = false;

  FollowState state(String uid) => (status: _entries[uid]?.status, busy: _pending.contains(uid));

  Future<void> load(String uid) async {
    final cached = _entries[uid];
    if (cached != null && DateTime.now().difference(cached.at) < const Duration(minutes: 3)) return;
    await _request(uid, toggle: false);
  }

  // The API toggles rather than setting a desired value. Do not replay a
  // stale confirmation or blindly retry a write that might have succeeded.
  Future<bool> toggle(String uid, int expected) async {
    if (_entries[uid]?.status != expected) return false;
    return _request(uid, toggle: true);
  }

  Future<bool> _request(String uid, {required bool toggle}) async {
    if (_closed || owner == 'guest' || uid == owner || !_pending.add(uid)) return false;
    notifyListeners();
    try {
      final result = await _library.relationship(uid, toggle: toggle);
      if (_closed) return false;
      _entries[uid] = (status: result, at: DateTime.now());
      return true;
    } catch (_) {
      _entries.remove(uid);
      if (toggle) rethrow;
      // An unknown relationship exposes only a read-only retry.
      return false;
    } finally {
      _pending.remove(uid);
      if (!_closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
