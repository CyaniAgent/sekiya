import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:ottohub_sdk_dart/ottohub_sdk_dart.dart';

import '../domain/content.dart';
import 'mapping.dart';

part 'enrollment.dart';
part 'community.dart';
part 'saved_accounts.dart';
part 'live_accounts.dart';
part 'profile_images.dart';

enum Site {
  main('OTTOhub'),
  live('otoo.live');

  const Site(this.label);
  final String label;
}

typedef Identity = ({String uid, String name, String avatar});

class Accounts extends ChangeNotifier {
  Accounts(this._api, {FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();
  final OttohubClient _api;
  final FlutterSecureStorage _storage;
  final _profiles = <Site, Identity>{};
  final _busy = <Site>{};
  final _issues = <Site, String>{};
  bool _closed = false;
  Identity? profile(Site site) => _profiles[site];
  int? _experience;
  int? get experience => _experience;
  bool get signedIn => profile(Site.main) != null;
  String get owner => profile(Site.main)?.uid ?? 'guest';
  bool busy(Site site) => _busy.contains(site);
  String? issue(Site site) => _issues[site];
  String _key(Site site) => 'sekiya.session.${site.name}';
  void _notify() {
    if (!_closed) notifyListeners();
  }

  bool _liveStorageLoaded = false;
  bool _resumeLegacyLive = false;
  String? _legacyLiveToken, _selectedLiveUid;
  final _savedLive = <String, String>{};
  bool _rememberMain = false;
  final _saved = <String, _SavedAccount>{};
  List<Identity> get savedAccounts => [for (final account in _saved.values) account.identity];
  bool get temporary => signedIn && !_rememberMain;
  int _sessionVersion = 0;
  int get sessionVersion => _sessionVersion;

  bool get canResumeLive =>
      (_savedLive.containsKey(_selectedLiveUid) ||
          _legacyLiveToken != null && (_resumeLegacyLive || _selectedLiveUid != null)) &&
      profile(Site.live) == null;

  Future<void> restore({bool autoLive = true}) => Future.wait<void>([
    _run(Site.main, () async => _restoreAccounts(await _storage.read(key: _key(Site.main)))),
    _run(Site.live, () async {
      await _readLiveAccounts();
      if (autoLive && canResumeLive) await _resumeSelectedLive();
    }),
  ]);

  Future<void> resumeLive() => _run(Site.live, () async {
    if (!busy(Site.main) && canResumeLive) await _resumeSelectedLive();
  });

  Future<void> login(
    Site site,
    String account,
    String password, {
    required bool remember,
    bool alsoLive = false,
    bool add = false,
    bool followLive = true,
  }) => _run(site, () async {
    if (_profiles.containsKey(site) && !(add && site == Site.main)) return;
    final id = account.trim();
    if (site == Site.live) {
      if (!busy(Site.main)) await _loginLive(id, password, remember);
      return;
    }
    final previous = profile(Site.main)?.uid;
    if (busy(Site.live) && (add && followLive || alsoLive && profile(Site.live) == null)) return;
    // The candidate borrows the app transport, owned and closed by _api.
    final candidate = OttohubClient(options: _api.options);
    final login = (await candidate.auth.loginWithPassword(uidOrEmail: id, password: password)).data;
    final token = login.token;
    if (token == null || token.trim().isEmpty) throw const FormatException();
    await _activateAccount(
      candidate,
      token,
      remember,
      expected: login.userId,
      avatar: login.avatarUrl,
    );
    if (_closed) return;
    if (followLive && add && previous != owner) {
      await _followLive(
        owner,
        signIn: alsoLive ? () => _loginLive(id, password, remember, expectedUid: owner) : null,
      );
    } else if (alsoLive && (!add || followLive) && profile(Site.live) == null) {
      await _run(
        Site.live,
        () => _loginLive(id, password, remember, expectedUid: owner),
        login: true,
      );
    }
  }, login: true);

  Future<void> editProfile(int version, ProfileText previous, ProfileText next) async {
    _check(version);
    final name = next.name.trim();
    if (name.isEmpty || busy(Site.main)) throw const FormatException();
    if (name == previous.name && next.intro == previous.intro) return;
    final existing = profile(Site.main)!;
    _busy.add(Site.main);
    _issues.remove(Site.main);
    notifyListeners();
    try {
      final result = await _api.auth.updateProfile(
        ProfileUpdateRequest(
          username: name == previous.name ? null : name,
          intro: next.intro == previous.intro ? null : MarkdownText(next.intro),
        ),
      );
      _check(version);
      final data = result.data;
      if (data.userId != null && data.userId != existing.uid) throw const FormatException();
      final token = data.string('new_token') ?? result.raw['new_token']?.toString();
      if (token != null && token.isNotEmpty && token != _api.token) {
        _api.token = token;
        _sessionVersion++;
      }
      final updated = data.username?.trim() ?? '';
      _profiles[Site.main] = (
        uid: existing.uid,
        name: updated.isEmpty ? name : updated,
        avatar: existing.avatar,
      );
      if (_rememberMain) {
        _saved[owner] = (identity: profile(Site.main)!, token: _api.token!);
        await _persistAccounts();
      }
    } finally {
      _busy.remove(Site.main);
      if (!_closed) notifyListeners();
    }
  }

  Future<void> completeProfile() async {
    final current = profile(Site.main);
    if (current == null || _closed) return;
    try {
      final user = (await _api.auth.getUser(current.uid)).data;
      if (_closed || profile(Site.main) != current || user.id != current.uid) return;
      _experience = user.experience ?? _experience;
      final avatar = webUri(user.avatarUrl)?.toString() ?? current.avatar;
      final name = user.username?.trim() ?? '';
      _profiles[Site.main] = (
        uid: current.uid,
        name: name.isEmpty ? current.name : name,
        avatar: avatar,
      );
      if (_saved[current.uid] case final saved?) {
        _saved[current.uid] = (identity: profile(Site.main)!, token: saved.token);
      }
      if (!busy(Site.main)) notifyListeners();
    } on Exception {
      // The public avatar is optional; a failure must not invalidate a valid session.
    }
  }

  void _forget(Site site) {
    _profiles.remove(site);
    if (site == Site.main) {
      _rememberMain = false;
      _experience = null;
      _sessionVersion++;
      _api.token = null;
    } else {
      _api.otooLive.clearSession();
    }
  }

  Future<void> logout(Site site) => _run(site, () async {
    if (site == Site.main) {
      final next = {..._saved}..remove(owner);
      await _writeAccounts(next, null);
      _saved.remove(owner);
    } else {
      if (busy(Site.main)) return;
      await _readLiveAccounts();
      final uid = profile(Site.live)?.uid ?? _selectedLiveUid;
      final next = {..._savedLive}..remove(uid);
      final legacy = _resumeLegacyLive || _selectedLiveUid != null && !_savedLive.containsKey(uid)
          ? null
          : _legacyLiveToken;
      await _writeLiveAccounts(next, null, legacy: legacy);
      _savedLive.remove(uid);
      _selectedLiveUid = null;
      _resumeLegacyLive = false;
      _legacyLiveToken = legacy;
    }
    _forget(site);
  });

  Future<void> _run(Site site, Future<void> Function() action, {bool login = false}) async {
    if (_closed || !_busy.add(site)) return;
    _issues.remove(site);
    notifyListeners();
    try {
      await action();
    } on Exception catch (e) {
      if (!_profiles.containsKey(site)) _forget(site);
      _issues[site] = switch (e) {
        OttohubApiException(statusCode: 200 || 400 || 401 || 403) when login => '登录失败，请检查账号和密码',
        OttohubApiException(statusCode: >= 500) => '服务暂不可用，请稍后重试',
        OttohubFormatException() || FormatException() => '账号信息不完整，请稍后重试',
        OttohubApiException(statusCode: 401) when site == Site.live => '直播登录已过期，请重新登录 otoo.live',
        OttohubApiException(statusCode: 401) => '账号登录已过期，请重新登录',
        OttohubException() => errorText(e),
        _ => '无法访问系统安全存储',
      };
    } finally {
      _busy.remove(site);
      if (!_closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
