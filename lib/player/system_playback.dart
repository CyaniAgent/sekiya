import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../data/preferences.dart';
import 'engine.dart';
import 'playback.dart';

/// One bridge follows the active decoder, including nested watch pages and
/// the in-app mini-player. A suspended parent never owns the media controls.
class SystemPlayback extends ChangeNotifier with WidgetsBindingObserver {
  SystemPlayback(this._player) {
    if (!supported) return;
    _channel.setMethodCallHandler(_handle);
    WidgetsBinding.instance.addObserver(this);
    _player.addListener(_sync);
    _player.prefs.addListener(_preferencesChanged);
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null) didChangeAppLifecycleState(state);
    unawaited(_configure());
  }

  static const _channel = MethodChannel('dev.skono.sekiya/system_playback');
  static bool get desktop => !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;
  static bool get android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  static bool get supported => desktop || android;
  Playback _player;
  Playback get player => _player;
  bool _disposed = false, _visible = false, _hidden = false, _entering = false;
  bool _connected = false, _pip = false, _supportsPip = false, _audioFailed = false;
  bool _stopped = false, _pausing = false;
  Record? _last;
  int _update = 0;
  String? _item;
  int _session = 0;
  bool get pip => _pip;
  bool get supportsPip => _supportsPip;
  bool get audioFailed => _audioFailed;
  bool get _backgroundRequested =>
      android && _player.audioOnly || _player.prefs.on(Option.backgroundAudio);
  bool get _background => _backgroundRequested && !_audioFailed && (desktop || _connected);
  bool get _video {
    final size = _player.controller?.value.size;
    return _player.ready && !_player.audioOnly && size != null && !size.isEmpty && size.isFinite;
  }

  Future<T?> _invoke<T>(String method, [Object? args]) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      debugPrint('System player $method failed (${error.code})');
      return null;
    }
  }

  Future<void> _configure() async {
    final result = await _invoke<bool>('configure');
    if (_disposed || result == null) return;
    _connected = true;
    _supportsPip = result && !(android && _player.prefs.tv);
    _applyPolicy();
    notifyListeners();
    _sync();
  }

  void bind(Playback player) {
    if (!supported || identical(_player, player)) return;
    _player.removeListener(_sync);
    _player = player;
    _player.addListener(_sync);
    _visible = false;
    _last = null;
    _item = null;
    _session++;
    _audioFailed = false;
    _stopped = false;
    _applyPolicy();
    _sync();
  }

  void setRoute(Playback player, bool visible) {
    if (!supported || _player != player || _visible == visible) return;
    _visible = visible;
    _sync();
  }

  void _preferencesChanged() {
    if (!_backgroundRequested && _audioFailed) {
      _audioFailed = false;
      notifyListeners();
    }
    _applyPolicy();
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.detached) {
      _hidden = true;
      _player.allowPlayback(false);
      return;
    }
    _hidden = state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    if (state == AppLifecycleState.resumed && _audioFailed) {
      _audioFailed = false;
      _sync();
      notifyListeners();
    }
    _applyPolicy();
  }

  void _applyPolicy() {
    final allowed = !_hidden || _background || _entering || _pip && android;
    if (_pausing) return;
    _pausing = true;
    try {
      _player.allowPlayback(allowed);
    } finally {
      _pausing = false;
    }
  }

  void _sync() {
    if (_disposed) return;
    if (_audioFailed && (!_backgroundRequested || _item != _player.item?.key)) {
      _audioFailed = false;
      notifyListeners();
    }
    if (_hidden && (_player.playing || _player.wantsPlayback)) _applyPolicy();
    if (!_connected) return;
    final p = _player;
    final item = p.item;
    if (_item != item?.key) {
      _item = item?.key;
      _session++;
      _stopped = false;
    }
    if (p.playing && p.wantsPlayback) _stopped = false;
    final active =
        item != null &&
        !p.suspended &&
        !_stopped &&
        (p.ready && !p.controller!.value.isCompleted ||
            p.loading && (p.wantsPlayback || android && p.audioOnly));
    final title = p.prefs.on(Option.privateMode) ? 'Sekiya' : item?.title ?? '';
    final artist = p.prefs.on(Option.privateMode) ? '' : item?.author ?? '';
    final playing = p.playing && p.wantsPlayback;
    final loading = p.wantsPlayback && (p.loading || p.waitingForMedia);
    final auto =
        _supportsPip &&
        android &&
        _visible &&
        !p.mini &&
        _video &&
        playing &&
        p.prefs.on(Option.autoPip);
    final ratio = _video ? p.controller!.value.aspectRatio : 0.0;
    final duration = p.live ? 0 : p.duration.inMilliseconds;
    final position = p.live ? 0 : p.position.inMilliseconds;
    final key = (
      active,
      item?.key,
      title,
      artist,
      playing,
      auto,
      ratio,
      _background,
      p.controller is MpvEngine,
      duration,
      position ~/ 5000,
      p.rate,
      loading,
      _pip,
    );
    if (_last == key) return;
    _last = key;
    if (!active && desktop && _pip && (item == null || p.suspended || p.error != null)) {
      unawaited(exitPip());
    }
    unawaited(
      _publish({
        'session': _session,
        'active': active,
        'playing': playing,
        'background': _background,
        'auto': auto,
        'ratio': ratio,
        'title': title,
        'artist': artist,
        'duration': duration,
        'position': position,
        'rate': p.rate,
        'mpv': p.controller is MpvEngine,
        'loading': loading,
      }),
    );
  }

  Future<void> _publish(Map<String, Object> state) async {
    final update = ++_update;
    final ok = await _invoke<bool>('update', state);
    if (_disposed || update != _update || state['session'] != _session) return;
    if (ok != true && state['background'] == true && _background) {
      _audioFailed = true;
      _applyPolicy();
      _sync();
      notifyListeners();
    }
  }

  Future<bool> enterPip(Playback player) async {
    if (_disposed || !_supportsPip || _pip || _entering || !_video || _player != player) {
      return false;
    }
    _entering = true;
    FocusManager.instance.primaryFocus?.unfocus();
    if (desktop) _setPip(true);
    try {
      final ok = await _invoke<bool>('enterPip', player.controller!.value.aspectRatio);
      if (_disposed) return false;
      if (ok != true) {
        _setPip(false);
        return false;
      }
      if (desktop && (player != _player || !_video)) {
        await exitPip();
        return false;
      }
      return true;
    } finally {
      _entering = false;
      if (!_disposed) _applyPolicy();
    }
  }

  Future<void> exitPip() async {
    if (!_pip || _disposed) return;
    if (await _invoke<bool>('exitPip') == true && !_disposed) _setPip(false);
  }

  void dragPip({bool resize = false}) {
    if (desktop && _pip) unawaited(_invoke<void>(resize ? 'resizePip' : 'dragPip'));
  }

  void _setPip(bool value) {
    if (_pip == value) return;
    _pip = value;
    _applyPolicy();
    _sync();
    notifyListeners();
  }

  Future<void> _handle(MethodCall call) async {
    if (_disposed) return;
    if (call.method == 'pipChanged') {
      _setPip(call.arguments == true);
      return;
    }
    if (call.method == 'restore') {
      await exitPip();
      return;
    }
    if (call.method != 'command') return;
    final args = call.arguments as Map<Object?, Object?>;
    if (args['session'] != _session || _stopped || _player.item == null) return;
    final p = _player;
    switch (args['action']) {
      case 'play':
        await p.setPlaying(true);
      case 'pause':
        await p.setPlaying(false);
      case 'stop':
        _stopped = true;
        _session++;
        await p.setPlaying(false);
        if (!_disposed && p == _player) _sync();
      case 'seek':
        if (args['position'] case final int ms) await p.seek(Duration(milliseconds: ms));
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (supported) {
      _player.removeListener(_sync);
      _player.prefs.removeListener(_preferencesChanged);
      WidgetsBinding.instance.removeObserver(this);
      _channel.setMethodCallHandler(null);
      if (_connected) unawaited(_invoke<void>('dispose'));
    }
    super.dispose();
  }
}
