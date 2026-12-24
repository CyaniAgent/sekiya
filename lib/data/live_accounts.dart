part of 'accounts.dart';

extension LiveAccounts on Accounts {
  static const _livePrefix = 'sekiya-live-v1:';

  Future<void> _readLiveAccounts() async {
    if (_liveStorageLoaded || _closed) return;
    final raw = await _storage.read(key: _key(Site.live));
    if (_closed) return;
    if (raw != null && raw.trim().isNotEmpty) {
      if (raw.startsWith(_livePrefix)) {
        final data = jsonDecode(raw.substring(_livePrefix.length));
        if (data is! Map<String, Object?> || data['accounts'] is! Map<String, Object?>) {
          throw const FormatException();
        }
        for (final row in (data['accounts'] as Map<String, Object?>).entries) {
          if (row.value case final String token when token.trim().isNotEmpty) {
            _savedLive[row.key] = token;
          }
        }
        if (data['active'] case final String uid) _selectedLiveUid = uid;
        if (data['legacy'] case final String token when token.trim().isNotEmpty) {
          _legacyLiveToken = token;
          _resumeLegacyLive = data['resumeLegacy'] == true;
        }
      } else {
        _legacyLiveToken = raw;
        _resumeLegacyLive = true;
      }
    }
    _liveStorageLoaded = true;
  }

  Future<void> _writeLiveAccounts(
    Map<String, String> saved,
    String? selected, {
    String? legacy,
    bool resumeLegacy = false,
  }) {
    final key = _key(Site.live);
    if (saved.isEmpty && legacy == null) return _storage.delete(key: key);
    final record = {
      'active': selected,
      'accounts': saved,
      'legacy': ?legacy,
      if (legacy != null && resumeLegacy) 'resumeLegacy': true,
    };
    return _storage.write(key: key, value: '$_livePrefix${jsonEncode(record)}');
  }

  Future<void> _persistLiveAccounts() async {
    try {
      await _writeLiveAccounts(
        _savedLive,
        _selectedLiveUid,
        legacy: _legacyLiveToken,
        resumeLegacy: _resumeLegacyLive,
      );
    } on Exception {
      _issues[Site.live] = profile(Site.live) == null ? '无法访问系统安全存储' : '已登录，但系统无法更新安全存储';
    }
  }

  Identity _liveIdentity(LiveAccountState state) {
    final p = state.user;
    final uid = p?.string('uid')?.trim();
    if (p == null || uid == null || uid.isEmpty) throw const FormatException();
    return (
      uid: uid,
      name: (p.string('username') ?? p.string('name') ?? '').trim(),
      avatar: p.string('avatar_url') ?? p.string('avatar') ?? '',
    );
  }

  void _activateLive(Identity identity, String token) {
    _api.liveToken = token;
    _profiles[Site.live] = identity;
  }

  Future<Identity> _verifyLive(String token) async {
    final candidate = OttohubClient(options: _api.options);
    return _liveIdentity((await candidate.otooLive.resumeSession(token)).data);
  }

  List<Identity> get savedLiveAccounts => [
    for (final uid in _savedLive.keys) _saved[uid]?.identity ?? (uid: uid, name: '', avatar: ''),
  ];

  bool get canSwitchLive => _savedLive.keys.any((uid) => uid != profile(Site.live)?.uid);

  // A manual switch in account settings must not replace the main identity, or
  // discard the current live session if the target is offline or has expired.
  Future<void> switchLiveTo(String uid) => _run(Site.live, () async {
    if (busy(Site.main) || profile(Site.live)?.uid == uid) return;
    final token = _savedLive[uid];
    if (token == null) return;
    late final Identity identity;
    try {
      identity = await _verifyLive(token);
    } on OttohubApiException catch (e) {
      if (!_closed && e.statusCode == 401) {
        _savedLive.remove(uid);
        await _persistLiveAccounts();
      }
      rethrow;
    }
    if (_closed) return;
    if (identity.uid != uid) {
      _savedLive.remove(uid);
      await _persistLiveAccounts();
      _issues[Site.live] = '直播账号与主站 UID 不一致，请单独登录';
      return;
    }
    _selectedLiveUid = uid;
    _resumeLegacyLive = false;
    _activateLive(identity, token);
    await _persistLiveAccounts();
  });

  Future<void> _resumeSelectedLive() async {
    final uid = _selectedLiveUid;
    final saved = _savedLive[uid];
    final token = saved ?? _legacyLiveToken;
    if (token == null || _closed) return;
    // A saved token never becomes visible to the player until its UID is verified.
    late final Identity identity;
    try {
      identity = await _verifyLive(token);
    } on OttohubApiException catch (e) {
      if (e.statusCode == 401 && !_closed) {
        if (saved == null) {
          _legacyLiveToken = null;
          _resumeLegacyLive = false;
        } else {
          _savedLive.remove(uid);
        }
        if (_legacyLiveToken == null) _selectedLiveUid = null;
        await _persistLiveAccounts();
      }
      rethrow;
    }
    if (_closed) return;
    if (saved == null) {
      _savedLive.putIfAbsent(identity.uid, () => token);
      _legacyLiveToken = null;
      _resumeLegacyLive = false;
      if (uid == null || uid == identity.uid) {
        _selectedLiveUid = identity.uid;
        _activateLive(identity, token);
      }
      await _persistLiveAccounts();
      return;
    }
    if (uid != identity.uid) {
      _savedLive.remove(uid);
      await _persistLiveAccounts();
      _issues[Site.live] = '直播账号与主站 UID 不一致，请单独登录';
      return;
    }
    _activateLive(identity, token);
  }

  Future<void> _loginLive(String id, String password, bool remember, {String? expectedUid}) async {
    await _readLiveAccounts();
    if (_closed) return;
    final candidate = OttohubClient(options: _api.options);
    final token = (await candidate.otooLive.login(uidOrEmail: id, password: password)).data.token;
    if (token == null || token.trim().isEmpty) throw const FormatException();
    final identity = _liveIdentity((await candidate.otooLive.restoreSession()).data);
    if (_closed) return;
    if (expectedUid != null && identity.uid != expectedUid) {
      _issues[Site.live] = '直播账号与主站 UID 不一致，请单独登录';
      return;
    }
    if (_resumeLegacyLive) {
      // Replace the selection, not a potentially different remembered account.
      if (!remember || _legacyLiveToken == token) _legacyLiveToken = null;
      _resumeLegacyLive = false;
    }
    _activateLive(identity, token);
    if (remember) {
      _savedLive[identity.uid] = token;
    } else {
      _savedLive.remove(identity.uid);
    }
    _selectedLiveUid = remember ? identity.uid : null;
    await _persistLiveAccounts();
  }

  Future<void> _followLive(String uid, {Future<void> Function()? signIn}) async {
    if (profile(Site.live)?.uid == uid) return;
    // Clear the previous account before notifying listeners or looking up a replacement.
    _forget(Site.live);
    await _run(Site.live, () async {
      await _readLiveAccounts();
      if (_closed) return;
      if (_selectedLiveUid != uid || _resumeLegacyLive) {
        _selectedLiveUid = uid;
        _resumeLegacyLive = false;
        await _persistLiveAccounts();
      }
      if (canResumeLive) {
        try {
          await _resumeSelectedLive();
        } on OttohubApiException catch (e) {
          if (e.statusCode != 401 || signIn == null) rethrow;
        }
        if (profile(Site.live) != null || signIn == null || _closed) return;
      }
      if (signIn != null) {
        _issues.remove(Site.live);
        await _runLivePassword(signIn);
      }
    });
  }

  Future<void> _runLivePassword(Future<void> Function() signIn) async {
    try {
      await signIn();
    } on OttohubApiException catch (e) {
      if (e.statusCode != 200 &&
          e.statusCode != 400 &&
          e.statusCode != 401 &&
          e.statusCode != 403) {
        rethrow;
      }
      _issues[Site.live] = '登录失败，请检查账号和密码';
    }
  }
}
