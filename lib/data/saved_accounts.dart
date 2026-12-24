part of 'accounts.dart';

typedef _SavedAccount = ({Identity identity, String token});

extension SavedAccounts on Accounts {
  static const _prefix = 'sekiya-v2:';

  // One secure record keeps the active identity and the saved accounts atomic.
  // A single signed-in user still uses the previous plain token format.
  Future<void> _writeAccounts(Map<String, _SavedAccount> accounts, String? active) async {
    final key = _key(Site.main);
    if (accounts.isEmpty) return _storage.delete(key: key);
    if (accounts.length == 1 && accounts.containsKey(active)) {
      return _storage.write(key: key, value: accounts.values.single.token);
    }
    final value = jsonEncode({
      'active': active,
      'accounts': [
        for (final account in accounts.values)
          {'uid': account.identity.uid, 'name': account.identity.name, 'token': account.token},
      ],
    });
    await _storage.write(key: key, value: '$_prefix$value');
  }

  Future<void> _persistAccounts() async {
    try {
      await _writeAccounts(_saved, _rememberMain ? owner : null);
    } on Exception {
      _issues[Site.main] = '已登录，但系统无法更新安全存储';
    }
  }

  Future<void> _restoreAccounts(String? value) async {
    if (value == null || value.trim().isEmpty || _closed) return;
    String? expected;
    String token = value;
    if (value.startsWith(_prefix)) {
      final data = jsonDecode(value.substring(_prefix.length));
      if (data is! Map || data['accounts'] is! List) throw const FormatException();
      final saved = <String, _SavedAccount>{};
      for (final row in data['accounts'] as List) {
        if (row case {'uid': final String uid, 'name': final String name, 'token': final String key}
            when (int.tryParse(uid) ?? 0) > 0 && key.isNotEmpty) {
          saved[uid] = (identity: (uid: uid, name: name, avatar: ''), token: key);
        }
      }
      _saved
        ..clear()
        ..addAll(saved);
      if (data['active'] is! String) return;
      expected = data['active'] as String;
      if (!_saved.containsKey(expected)) return;
      token = _saved[expected]!.token;
    }
    try {
      await _activateAccount(
        OttohubClient(options: _api.options, token: token),
        token,
        true,
        expected: expected,
        restoring: true,
      );
    } on OttohubApiException catch (error) {
      if (error.statusCode == 401) {
        _saved.remove(expected);
        await _writeAccounts(_saved, null);
      }
      rethrow;
    }
  }

  Future<void> _activateAccount(
    OttohubClient candidate,
    String token,
    bool remember, {
    String? expected,
    String? avatar,
    bool restoring = false,
  }) async {
    final p = (await candidate.auth.restoreSession()).data;
    if (_closed) return;
    final uid = p.userId?.trim();
    if (uid == null ||
        !RegExp(r'^[0-9]+$').hasMatch(uid) ||
        (int.tryParse(uid) ?? 0) < 1 ||
        expected != null && expected != uid) {
      throw const FormatException();
    }
    final picture = webUri(p.string('avatar_url')) ?? webUri(avatar);
    final identity = (uid: uid, name: p.username?.trim() ?? '', avatar: picture?.toString() ?? '');
    final next = {..._saved}..remove(uid);
    if (remember) next[uid] = (identity: identity, token: token);
    if (!restoring) {
      try {
        await _writeAccounts(next, remember ? uid : null);
      } on Exception {
        if (signedIn || _saved.isNotEmpty) rethrow;
        remember = false;
        next.clear();
        _issues[Site.main] = '已登录，但系统无法更新安全存储';
      }
    }
    if (_closed) return;
    _saved
      ..clear()
      ..addAll(next);
    _api.token = token;
    _rememberMain = remember;
    _sessionVersion++;
    _experience = p.experience;
    _profiles[Site.main] = identity;
    if (picture == null) unawaited(completeProfile());
  }

  Future<void> switchTo(String uid, {bool followLive = true}) => _run(Site.main, () async {
    final saved = _saved[uid];
    if (uid == owner || saved == null || followLive && busy(Site.live)) return;
    try {
      await _activateAccount(
        OttohubClient(options: _api.options, token: saved.token),
        saved.token,
        true,
        expected: uid,
        avatar: saved.identity.avatar,
      );
    } on OttohubApiException catch (error) {
      if (error.statusCode == 401) {
        _saved.remove(uid);
        await _writeAccounts(_saved, _rememberMain ? owner : null);
      }
      rethrow;
    }
    if (followLive && !_closed) await _followLive(uid);
  });

  Future<void> removeSaved(String uid) => _run(Site.main, () async {
    if (uid == owner || !_saved.containsKey(uid)) return;
    final next = {..._saved}..remove(uid);
    await _writeAccounts(next, _rememberMain ? owner : null);
    _saved.remove(uid);
  });
}
