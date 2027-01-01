import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../data/error_log.dart';
import '../data/library.dart';
import '../data/mapping.dart';
import '../data/offline.dart';
import '../data/preferences.dart';
import '../domain/content.dart';
import '../domain/media_expiry.dart';
import 'engine.dart';
import 'system_playback.dart';

bool shouldMinimize(
  ReturnMode mode, {
  required bool playing,
  required bool ready,
  required bool tv,
}) => !tv && ready && (mode == ReturnMode.minimize || mode == ReturnMode.playing && playing);

/// Navigation can pass through search, a profile or a new incoming link.
/// Keep one playback state per watch route and suspend decoders on covered routes.
class WatchStack {
  WatchStack(this._system);
  final SystemPlayback _system;
  final _pages = <Playback>[];

  Playback enter(Playback root) {
    final parent = _pages.lastOrNull;
    parent?._suspend();
    final player = parent == null
        ? root
        : (Playback(
            parent._library,
            parent._shelf,
            parent.prefs,
            parent.downloads,
            platformPlayer: parent.platformPlayer,
          ).._nested = true);
    _pages.add(player);
    _system.bind(player);
    return player;
  }

  void exit(Playback player) {
    final wasTop = _pages.lastOrNull == player;
    _pages.remove(player);
    if (wasTop && _pages.isNotEmpty) {
      _system.bind(_pages.last);
      unawaited(_pages.last._resumePage());
    }
  }
}

class Playback extends ChangeNotifier {
  Playback(this._library, this._shelf, this.prefs, this.downloads, {this.platformPlayer = false});
  final bool platformPlayer;
  bool get _useMpv =>
      !platformPlayer &&
      !kIsWeb &&
      switch (defaultTargetPlatform) {
        TargetPlatform.android => prefs.on(Option.useMpv),
        TargetPlatform.windows || TargetPlatform.linux || TargetPlatform.macOS => true,
        _ => false,
      };
  final Library _library;
  Shelf _shelf;
  final Preferences prefs;
  Downloads downloads;
  int _compositionCount = 0;

  Future<T> duringComposition<T>(Future<T> Function() edit) async {
    _compositionCount++;
    try {
      return await edit();
    } finally {
      _compositionCount--;
    }
  }

  void bindAccount(Shelf shelf, Downloads files) {
    if (_shelf == shelf && downloads == files) return;
    _cancelAudioHandoff();
    final leavingAccount = _shelf.owner != 'guest';
    _shelf = shelf;
    downloads = files;
    if (item == null) return;
    if (leavingAccount &&
        shelf.owner != 'guest' &&
        _compositionCount > 0 &&
        !local &&
        !live &&
        !mini &&
        !_suspended) {
      // Let a deliberate identity switch from the editor keep the video and
      // timestamp, but never keep the previous account's authenticated source.
      final entry = item!;
      _checkpoint = position;
      _wantPlay = false;
      _release(save: false);
      unawaited(start(entry, refresh: true));
    } else if (leavingAccount || local && (mini || _suspended)) {
      stop(save: false);
    } else if (!live && !local) {
      unawaited(_refreshActions(shelf, item!));
    }
  }

  Future<void> _refreshActions(Shelf shelf, Entry entry) async {
    final generation = _generation;
    try {
      final data = await _library.resolve(entry, private: true);
      if (!_current(generation) || _shelf != shelf) return;
      if (!liking) _liked = data.liked;
      if (!favoriting) favorited = data.favorited;
      _changed();
    } on Exception {
      // A profile change should not interrupt the running video.
    }
  }

  Entry? item;
  Playable? details;
  PlaybackEngine? controller;
  String? error, _notice;
  Timer? _noticeTimer;
  String? get notice => _notice;
  set notice(String? value) {
    _noticeTimer?.cancel();
    _notice = value;
    if (value == null || _closed) return;
    _noticeTimer = Timer(const Duration(seconds: 4), () {
      _notice = null;
      _changed();
    });
  }

  String line = '';
  String? _lastVideoLine;
  // Listening can be a presentation change only. Keep the real video decoder
  // and source across renewals and nested pages so the picture can come back.
  bool _listenInPlace = false;
  Completer<void>? _audioHandoff;
  bool get _audioSource => item != null && !live && line == Playable.audioSource;
  bool get audioOnly => _audioSource || _listenInPlace;
  bool get canReturnToVideo =>
      audioOnly &&
      item?.kind == Kind.video &&
      !live &&
      (_listenInPlace || _audioSource && listenTarget != null);
  bool get canToggleListening =>
      item?.kind == Kind.video && ready && (!_audioSource || listenTarget != null);
  String? get listenTarget {
    final sources = details?.sources;
    if (_listenInPlace || live || sources == null || !sources.containsKey(Playable.audioSource)) {
      return null;
    }
    if (!_audioSource) return Playable.audioSource;
    return sources.containsKey(_lastVideoLine) ? _lastVideoLine : alternateLine;
  }

  Future<void> toggleListening() async {
    if (_closed || _suspended) return;
    if (audioOnly) {
      if (canReturnToVideo) await returnToVideo();
      return;
    }
    if (loading || !canToggleListening) return;
    final target = listenTarget;
    _listenInPlace = true;
    if (_wasPlaying) unawaited(_wake(false));
    _changed();
    if (target != null && _listenInPlace && !_closed && !_suspended) {
      await _prepareListeningAudio(target);
    }
  }

  Future<void> returnToVideo() async {
    if (_closed || _suspended || !canReturnToVideo) return;
    if (_listenInPlace) {
      _cancelAudioHandoff();
      _listenInPlace = false;
      if (_wasPlaying) unawaited(_wake(true));
      _changed();
      return;
    }
    if (listenTarget case final target?) await _changeLine(target, replace: true);
  }

  void _cancelAudioHandoff() {
    final handoff = _audioHandoff;
    _audioHandoff = null;
    handoff?.complete();
  }

  Future<void> _prepareListeningAudio(String target) async {
    final video = controller;
    if (video == null || !ready) return;
    final handoff = _audioHandoff = Completer<void>();
    bool current() => _audioHandoff == handoff && identical(controller, video);
    PlaybackEngine? pending;
    var pausedForHandoff = false;
    try {
      Playable? fresh;
      var uri = details?.sources[target];
      if (needsRenewal(uri)) {
        fresh = await _library.resolve(item!, private: true);
        if (!current()) return;
        uri = fresh.sources[target];
      }
      if (uri == null || needsRenewal(uri)) return;
      final audio = pending = await _createEngine(uri, audioOnly: true);
      if (!current()) return;
      await Future.any([audio.initialize(), handoff.future]).timeout(const Duration(seconds: 18));
      if (!current() || !audio.value.isInitialized || audio.value.hasError) return;

      await audio.setVolume(_volume);
      if (!current()) return;
      await audio.setPlaybackSpeed(_speed);
      if (!current()) return;
      final resume = position;
      if (resume > audio.value.duration || resume == audio.value.duration && _wantPlay) return;
      if (resume > Duration.zero) await audio.seekTo(resume);
      if (!current() || audio.value.hasError) return;

      // If a slow seek fell behind the live position, keep listening in place.
      if ((position - resume).abs() > const Duration(seconds: 1)) return;
      pausedForHandoff = playing;
      if (pausedForHandoff) await video.pause();
      if (!current() || audio.value.hasError) return;
      if ((position - resume).abs() > const Duration(seconds: 1)) return;
      if (audio.value.volume != _volume) await audio.setVolume(_volume);
      if (!current()) return;
      if (audio.value.playbackSpeed != _speed) await audio.setPlaybackSpeed(_speed);
      if (!current() || audio.value.hasError) return;

      _audioHandoff = null;
      _release();
      if (fresh != null) {
        details = fresh;
        item = fresh.item;
      }
      line = target;
      _listenInPlace = false;
      _checkpoint = resume;
      controller = audio;
      pending = null;
      _observeEngine(audio);
      if (_wantPlay && _allowPlayback) await setPlaying(true);
    } catch (e) {
      if (current() && kDebugMode) debugPrint('独立音轨预加载失败 · ${e.runtimeType}');
    } finally {
      if (_audioHandoff == handoff) _cancelAudioHandoff();
      if (pausedForHandoff &&
          controller == video &&
          _audioHandoff == null &&
          _wantPlay &&
          _allowPlayback) {
        unawaited(setPlaying(true));
      }
      if (pending != null) await pending.dispose();
    }
  }

  bool loading = false, mini = false, _liked = false, favorited = false;
  final _pendingFavorites = <(Shelf, String)>{};
  bool get liking => item != null && _shelf.liking(item!);
  bool get favoriting => _pendingFavorites.contains((_shelf, item?.key));
  bool get liked => item == null ? false : _shelf.likeOf(item!)?.liked ?? _liked;
  int get likeCount => item == null ? 0 : _shelf.likeOf(item!)?.count ?? item!.likes;
  List<Bullet> bullets = const [];
  bool get live => item?.kind == Kind.live;
  bool firstFrameReady = false;
  bool get ready => controller?.value.isInitialized == true && error == null;
  bool get playing => controller?.value.isPlaying == true;
  bool get waitingForMedia => _wantPlay && controller?.value.isBuffering == true;
  int get deliveredBytes => switch (controller) {
    MpvEngine engine => engine.deliveredBytes,
    _ => 0,
  };
  bool _nested = false, _suspended = false;
  bool get nested => _nested;
  bool get suspended => _suspended;
  bool get willMinimize =>
      !_nested &&
      !_suspended &&
      shouldMinimize(prefs.back, playing: playing, ready: ready, tv: prefs.tv);
  bool get local => line == '离线缓存';
  String? get alternateLine => details?.sources.keys
      .where((name) => name != line && name != Playable.audioSource)
      .firstOrNull;
  int _generation = 0, _attempts = 0;
  bool _closed = false, _wasPlaying = false;
  Timer? _progress, _reconnect, _stall;
  bool _wantPlay = false;
  bool get wantsPlayback => _wantPlay && item != null;
  bool _allowPlayback = true;

  // Opening a stream or reconnecting can race a background transition.
  void allowPlayback(bool allowed) {
    _allowPlayback = allowed;
    if (!allowed && (playing || _wantPlay)) unawaited(setPlaying(false));
  }

  Duration _checkpoint = Duration.zero;
  double _volume = 1, _speed = 1, _audibleVolume = 1;
  bool _boosting = false;
  int _healthyTicks = 0;
  Duration _lastTickPosition = Duration.zero, _bufferEnd = Duration.zero;
  // A new decoder reports zero until initialization and the resume seek finish.
  Duration get position =>
      !loading && controller?.value.hasError == false ? controller!.value.position : _checkpoint;
  Duration get duration => controller?.value.duration ?? Duration.zero;
  double get rate => controller?.value.playbackSpeed ?? 1;
  bool _current(int n) => !_closed && n == _generation;
  void _changed() {
    if (!_closed) notifyListeners();
  }

  void _suspend() {
    if (_closed || _suspended || item == null) return;
    _suspended = true;
    _generation++;
    if (ready && !loading) _checkpoint = position;
    _release();
    loading = false;
    notice = null;
    _changed();
  }

  Future<void> _resumePage() async {
    final entry = item;
    if (_closed || !_suspended || entry == null) return;
    _suspended = false;
    if (details == null || line.isEmpty) {
      await start(entry, refresh: true);
      return;
    }
    final n = ++_generation;
    loading = true;
    error = null;
    _changed();
    try {
      if (!live && !local && !_audioSource && bullets.isEmpty) unawaited(_loadBullets(n, entry.id));
      await _activate(n, line, resume: _checkpoint, volume: _volume, speed: _speed);
      if (_current(n) && error != null && !local) {
        await start(entry, refresh: true);
      }
    } finally {
      if (_current(n)) {
        loading = false;
        _changed();
      }
    }
  }

  Future<void> start(Entry entry, {bool refresh = false}) async {
    if (_suspended || _closed) return;
    if (!refresh && item?.key == entry.key && (ready || loading)) {
      mini = false;
      _changed();
      return;
    }
    final retry = refresh && entry.key == item?.key && !local;
    final preferred = retry ? line : null;
    final resumeAt = retry && !live ? _checkpoint : Duration.zero;
    final shouldPlay = retry
        ? _wantPlay
        : prefs.on(entry.kind == Kind.live ? Option.autoplayLive : Option.autoplay);
    if (!refresh || !live) _attempts = 0;
    final n = ++_generation;
    _release();
    mini = false;
    _wantPlay = shouldPlay && _allowPlayback;
    _checkpoint = resumeAt;
    if (!retry) {
      _listenInPlace = false;
      _lastVideoLine = null;
      _volume = _audibleVolume = 1;
      _speed = prefs.value(Choice.speed) / 100;
    }
    item = entry;
    line = preferred ?? '';
    details = null;
    bullets = const [];
    notice = error = null;
    loading = true;
    _liked = favorited = false;
    _changed();
    try {
      if (!live && downloads.has(entry) && !refresh) {
        details = Playable(entry, const {});
        await _activate(n, '离线缓存', resume: _resume(entry));
        return;
      }
      final data = await _library.resolve(entry, private: retry || prefs.on(Option.privateMode));
      if (!_current(n)) return;
      item = data.item;
      details = data;
      _liked = data.liked;
      favorited = data.favorited;
      if (data.sources.isEmpty) {
        error = live && !data.item.online ? '主播暂未开播' : '没有可用的播放地址';
        return;
      }
      final resume = retry ? resumeAt : _resume(entry, cloud: data.progress);
      _checkpoint = resume;
      final first = preferred != null && data.sources.containsKey(preferred)
          ? preferred
          : data.sources.keys.first;
      if (!live && first != Playable.audioSource) unawaited(_loadBullets(n, data.item.id));
      await _activate(n, first, resume: resume, volume: _volume, speed: _speed);
      // A paused player also needs a valid source. Retry a single video
      // address from fresh details without turning autoplay back on.
      if (!_current(n) ||
          error == null ||
          first == Playable.audioSource ||
          (live && !prefs.on(Option.autoReconnect))) {
        return;
      }
      var backup = alternateLine;
      if (!live && backup == null && !_wantPlay && prefs.on(Option.recoverVideo)) {
        final fresh = await _library.resolve(entry, private: true);
        if (!_current(n)) return;
        details = fresh;
        backup = fresh.sources.keys.where((key) => key != Playable.audioSource).firstOrNull;
      }
      if (backup == null) return;
      _release(save: false);
      error = null;
      notice = first == backup ? null : '$first不可用，已切换至$backup';
      _changed();
      await _activate(n, backup, resume: resume, volume: _volume, speed: _speed);
      if (_current(n) && error != null) notice = null;
    } catch (e) {
      if (_current(n)) error = errorText(e);
    } finally {
      if (_current(n)) {
        loading = false;
        _changed();
        if (error != null && live && item?.online == true) _scheduleReconnect();
        if (error != null && !live && line.isNotEmpty && !local && _wantPlay) _recoverVideo();
      }
    }
  }

  Duration _resume(Entry entry, {int cloud = 0}) {
    if (live || !prefs.on(Option.resume) || prefs.on(Option.privateMode)) return Duration.zero;
    final saved = _shelf.knownPosition(entry) ?? cloud;
    return Duration(seconds: saved.clamp(0, entry.duration > 0 ? entry.duration : 99999999));
  }

  void echoBullet(Entry target, String text, Duration at, int mode, int color) {
    if (_closed || target.key != item?.key || live || local) return;
    final Bullet added = (
      id: null,
      at: at.inMilliseconds,
      text: text,
      mode: switch (mode) {
        4 => 'bottom',
        5 => 'top',
        _ => 'scroll',
      },
      color: 0xff000000 | color,
    );
    bullets = [...bullets, added]..sort((a, b) => a.at.compareTo(b.at));
    _changed();
  }

  Future<void> _loadBullets(int n, String id) async {
    try {
      final data = await _library.bullets(id);
      if (_current(n)) {
        bullets = data;
        _changed();
      }
    } catch (_) {
      if (_current(n)) {
        notice = '弹幕暂时不可用';
        _changed();
      }
    }
  }

  Future<void> changeLine(String name) => _changeLine(name);

  Future<void> _changeLine(String name, {bool replace = false}) async {
    if (_closed ||
        _suspended ||
        loading && !replace ||
        !(details?.sources.containsKey(name) ?? false)) {
      return;
    }
    final resume = position;
    final oldVolume = _volume;
    final oldRate = _speed;
    _attempts = 0;
    notice = null;
    final n = ++_generation;
    _release(save: !loading);
    if (!live && !local && name != Playable.audioSource && bullets.isEmpty) {
      unawaited(_loadBullets(n, item!.id));
    }
    loading = true;
    error = null;
    try {
      await _activate(n, name, resume: resume, volume: oldVolume, speed: oldRate);
      if (!_current(n) || error == null) return;
      if (live && prefs.on(Option.autoReconnect)) {
        _scheduleReconnect();
      } else if (!live && prefs.on(Option.recoverVideo)) {
        final fresh = await _library.resolve(item!, private: true);
        if (!_current(n) ||
            fresh.sources[name] == null ||
            fresh.sources[name] == details?.sources[name]) {
          return;
        }
        _release(save: false);
        details = fresh;
        error = null;
        await _activate(n, name, resume: resume, volume: oldVolume, speed: oldRate);
      }
    } on Exception catch (e) {
      if (_current(n)) error = errorText(e);
    } finally {
      if (_current(n)) {
        loading = false;
        _changed();
      }
    }
  }

  Future<void> _activate(
    int n,
    String name, {
    required Duration resume,
    double? volume,
    double? speed,
  }) async {
    line = name;
    if (_audioSource) _listenInPlace = false;
    if (!_audioSource && !live && !local) _lastVideoLine = name;
    _checkpoint = resume;
    // Publish the destination mode before awaiting an expiring URL or decoder.
    _changed();
    if (!_current(n)) return;
    try {
      var uri = details!.sources[name];
      if (uri != null && needsRenewal(uri)) {
        final fresh = await _library.resolve(item!, private: true);
        if (!_current(n)) return;
        details = fresh;
        item = fresh.item;
        uri = fresh.sources[name];
        if (uri == null || needsRenewal(uri)) throw const FormatException();
      } else if (uri == null && !local) {
        throw const FormatException();
      }
      final next = await _createEngine(uri, audioOnly: _audioSource);
      if (!_current(n)) {
        await next.dispose();
        return;
      }
      controller = next;
      final opening = next.initialize();
      await opening.timeout(
        Duration(seconds: live ? 25 : 18),
        onTimeout: () {
          if (_current(n) && deliveredBytes > 0) {
            return opening.timeout(const Duration(seconds: 18));
          }
          throw TimeoutException('播放器初始化超时');
        },
      );
      if (!_current(n)) return;
      if (!_audioSource) unawaited(_firstFrame(next));
      if (volume != null && volume != 1) {
        await next.setVolume(volume);
        if (!_current(n)) return;
      }
      if (!live) {
        if (resume > Duration.zero &&
            (resume < next.value.duration || !_wantPlay && resume == next.value.duration)) {
          await next.seekTo(resume);
        }
        if (!_current(n)) return;
        final initialRate = speed ?? prefs.value(Choice.speed) / 100;
        if (initialRate != 1) await setRate(initialRate);
      }
      if (!_current(n)) return;
      if (_wantPlay && _allowPlayback) await next.play();
      if (!_current(n)) return;
      if (next.value.hasError) throw StateError('播放初始化失败');
      _observeEngine(next);
      if (playing) _save();
    } catch (e) {
      if (_current(n)) {
        ErrorLog.instance.recordPlayer(PlayerFailure.initialization);
        if (kDebugMode) debugPrint('播放初始化未完成：$name · ${e.runtimeType}');
        error = local ? '离线文件无法播放，可尝试在线播放' : '播放失败，请重试或切换线路';
        _release(save: false);
      }
    }
  }

  Future<PlaybackEngine> _createEngine(Uri? uri, {required bool audioOnly}) async {
    if (_useMpv) {
      return MpvEngine(
        uri ?? await downloads.fileUri(item!),
        live: live,
        audioOnly: audioOnly,
        bufferMiB: prefs.value(live ? Choice.mpvLiveBuffer : Choice.mpvVodBuffer),
        timeoutSeconds: prefs.value(Choice.mpvNetworkTimeout),
        prefetch:
            !live &&
            uri != null &&
            !audioOnly &&
            !uri.path.toLowerCase().endsWith('.m3u8') &&
            prefs.on(Option.videoBuffer),
      );
    }
    final options = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? VideoPlayerOptions(allowBackgroundPlayback: true)
        : null;
    return PlatformEngine(
      uri == null
          ? await downloads.controller(item!, options: options)
          : VideoPlayerController.networkUrl(
              uri,
              videoPlayerOptions: options,
              formatHint: uri.path.endsWith('.m3u8') ? VideoFormat.hls : null,
            ),
    );
  }

  void _observeEngine(PlaybackEngine engine) {
    engine.addListener(_observe);
    _lastTickPosition = engine.value.position;
    _progress = Timer.periodic(const Duration(seconds: 15), (_) {
      if (playing && !engine.value.isBuffering) {
        if (live || position > _lastTickPosition && ++_healthyTicks >= 2) _attempts = 0;
        _lastTickPosition = position;
        _save();
      }
    });
    _armStallTimer();
    _observe();
  }

  Future<void> _firstFrame(PlaybackEngine engine) async {
    try {
      await engine.firstFrame.timeout(const Duration(seconds: 4));
    } catch (_) {
      // Some renderers never send a frame notification.
      if (controller == engine) debugPrint('未收到视频首帧通知，回退到播放状态');
    }
    if (controller != engine || _closed) return;
    firstFrameReady = true;
    _changed();
  }

  Record? _lastTick;

  void _observe() {
    final v = controller?.value;
    if (v == null || _closed) return;
    final prematureEnd =
        !live &&
        !local &&
        v.isCompleted &&
        _wantPlay &&
        v.duration > Duration.zero &&
        v.position + const Duration(seconds: 4) < v.duration;
    if (v.hasError || live && v.isCompleted || prematureEnd) {
      if (error == null) ErrorLog.instance.recordPlayer(PlayerFailure.interrupted);
      if (!live && !local && !loading && _wantPlay && _recoverVideo()) return;
      error = live ? '直播连接中断' : '视频播放中断';
      if (live) _scheduleReconnect();
    } else if (v.isInitialized) {
      final end = v.buffered.lastOrNull?.end ?? Duration.zero;
      if (!live &&
          (v.position != _checkpoint ||
              end > _bufferEnd && end <= v.position + const Duration(seconds: 5))) {
        _checkpoint = v.position;
        _armStallTimer();
        if (v.isPlaying && error == '视频长时间未响应，请重试或切换线路') error = null;
      }
      _bufferEnd = end;
      _volume = v.volume;
      if (v.volume > 0) _audibleVolume = v.volume;
      if (!_boosting) _speed = v.playbackSpeed;
      if (v.isCompleted) {
        _wantPlay = false;
        _stall?.cancel();
      }
      if (v.isPlaying && error == '视频播放中断') error = null;
    }
    final active = v.isPlaying && !v.hasError && !v.isCompleted;
    if (_wasPlaying != active) {
      _wasPlaying = active;
      if (!audioOnly) unawaited(_wake(active));
      if (!active) _save();
    }
    // Limit the publication rate of native progress/buffer events.
    final tick = (
      v.position.inMilliseconds ~/ 100,
      v.isPlaying,
      v.isBuffering,
      v.playbackSpeed,
      v.volume,
      v.size,
      v.isCompleted,
      v.hasError,
      v.duration.inSeconds,
      v.buffered.lastOrNull?.end.inSeconds,
    );
    if (_lastTick == tick) return;
    _lastTick = tick;
    _changed();
  }

  void _armStallTimer({int extensions = 0}) {
    _stall?.cancel();
    if (!_wantPlay || live || local || _closed || !prefs.on(Option.recoverVideo)) return;
    final delivered = deliveredBytes;
    _stall = Timer(const Duration(seconds: 15), () {
      if (!_wantPlay || !ready || loading || controller!.value.isCompleted) return;
      // Don't discard a slow seek while its bytes are arriving. Bound the
      // extension in case the decoder stays wedged despite receiving data.
      if (extensions < 3 && deliveredBytes > delivered) {
        _armStallTimer(extensions: extensions + 1);
        return;
      }
      if (!_recoverVideo() && prefs.on(Option.recoverVideo)) {
        ErrorLog.instance.recordPlayer(PlayerFailure.stalled);
        error = '视频长时间未响应，请重试或切换线路';
        _changed();
      }
    });
  }

  // Keep the last trustworthy values: platform errors can reset the entire
  // VideoPlayerValue, including position, speed and volume, to their defaults.
  bool _recoverVideo() {
    final entry = item;
    if (_closed ||
        entry == null ||
        live ||
        local ||
        !_wantPlay ||
        !prefs.on(Option.recoverVideo) ||
        _attempts >= 3) {
      return false;
    }
    final attempt = ++_attempts;
    final n = ++_generation;
    final previous = line;
    final backup = _audioSource ? null : alternateLine;
    _release(save: false);
    loading = true;
    error = notice = null;
    _reconnect = Timer(Duration(seconds: 1 << (attempt - 1)), () async {
      _reconnect = null;
      if (!_current(n)) return;
      try {
        if (!prefs.on(Option.recoverVideo)) {
          error = '视频播放中断';
          return;
        }
        // Reuse a known alternative first, then renew any expired signed links.
        var target = attempt.isOdd ? backup : null;
        if (target == null) {
          final fresh = await _library.resolve(entry, private: true);
          if (!_current(n)) return;
          details = fresh;
          target = fresh.sources.containsKey(previous)
              ? previous
              : previous == Playable.audioSource
              ? null
              : alternateLine;
        }
        if (target == null) {
          error = '没有可用的播放地址';
          return;
        }
        if (target != Playable.audioSource && bullets.isEmpty) unawaited(_loadBullets(n, entry.id));
        await _activate(n, target, resume: _checkpoint, volume: _volume, speed: _speed);
        if (_current(n) && error == null && previous != target) notice = '已切换至$target';
      } catch (_) {
        if (_current(n)) error = '视频播放中断，请重试';
      } finally {
        if (_current(n)) {
          loading = false;
          if (error == null || !_recoverVideo()) _changed();
        }
      }
    });
    _changed();
    return true;
  }

  Future<void> _wake(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (_) {
      debugPrint('设备未提供屏幕常亮功能');
    }
  }

  void _scheduleReconnect() {
    if (!_wantPlay ||
        _reconnect != null ||
        !prefs.on(Option.autoReconnect) ||
        _attempts >= 3 ||
        _closed) {
      return;
    }
    final current = item;
    if (current == null) return;
    _attempts++;
    _reconnect = Timer(Duration(seconds: 2 * _attempts), () {
      _reconnect = null;
      if (!_closed && _wantPlay && prefs.on(Option.autoReconnect)) start(current, refresh: true);
    });
  }

  void _save() {
    final entry = item;
    final v = controller?.value;
    if (_closed ||
        entry == null ||
        v == null ||
        !v.isInitialized ||
        v.hasError ||
        live ||
        prefs.on(Option.privateMode)) {
      return;
    }
    final seconds = v.isCompleted ? 0 : v.position.inSeconds;
    _shelf.watch(entry, seconds);
    if (_shelf.owner != 'guest') unawaited(_sync(entry.id, seconds));
  }

  Future<void> _sync(String id, int seconds) async {
    try {
      await _library.savePosition(id, seconds);
    } catch (_) {
      if (item?.id == id && !_closed) {
        notice = '已保存本机进度，云端同步失败';
        _changed();
      }
    }
  }

  Future<void> toggle() => setPlaying(!playing);

  Future<void> setPlaying(bool play) async {
    if (_closed || _suspended || play && !_allowPlayback) return;
    final player = controller;
    if (!play) _stall?.cancel();
    if (player == null || !ready) {
      if (item != null && _wantPlay != play && (loading || !play)) {
        _wantPlay = play;
        _changed();
      }
      return;
    }
    try {
      final changed = _wantPlay != play;
      _wantPlay = play;
      _armStallTimer();
      // A buffering decoder may already report paused and emit no new event.
      if (changed && player.value.isPlaying == play) _changed();
      if (_wantPlay) {
        if (!local && needsRenewal(details?.sources[line])) {
          await changeLine(line);
          return;
        }
        await player.play();
      } else {
        await player.pause();
      }
    } catch (_) {
      if (player == controller) {
        error = '无法切换播放状态';
        _changed();
      }
    }
  }

  // A temporary long-press speed must not become the resume speed on a
  // line change, a mini-player transition or an automatic reconnect.
  Future<void> holdSpeed(bool active) async {
    if (active == _boosting || live || !ready) return;
    _boosting = active;
    await setRate(active ? prefs.value(Choice.holdSpeed) / 100 : _speed);
  }

  Future<void> toggleMute() => volume(_volume > 0 ? 0 : _audibleVolume);

  Future<void> setRate(double speed) async {
    if (live || !ready) return;
    try {
      await controller!.setPlaybackSpeed(speed);
    } catch (_) {
      notice = '此设备不支持该倍速';
      _changed();
    }
  }

  Future<void> volume(double value) async {
    if (!ready) return;
    try {
      await controller!.setVolume(value.clamp(0.0, 1.0));
    } catch (_) {
      notice = '无法调节音量';
      _changed();
    }
  }

  Future<void> seek(Duration target) async {
    if (live || !ready) return;
    try {
      await controller!.seekTo(
        Duration(milliseconds: target.inMilliseconds.clamp(0, duration.inMilliseconds)),
      );
    } catch (_) {
      notice = '无法跳转到该位置';
      _changed();
    }
  }

  Future<void> skip(int direction) =>
      seek(position + Duration(seconds: direction * prefs.value(Choice.seek)));

  Future<String?> engage(bool favorite) async {
    final entry = item;
    if (_closed || entry == null) return null;
    final owner = _shelf;
    // A request belongs to the account and video, not to the decoder or line.
    final target = (owner, entry.key);
    bool stillViewing() => !_closed && target == (_shelf, item?.key);
    if (favorite ? !_pendingFavorites.add(target) : !owner.beginLike(entry)) return null;
    final wasFavorited = favorited;
    _changed();
    try {
      if (favorite) {
        final result = await _library.toggleVideoFavorite(entry.id);
        if (stillViewing()) favorited = result ?? !wasFavorited;
        owner.invalidateFavorites();
      } else {
        final result = await _library.toggleLike(entry, detail: true, current: owner.likeOf(entry));
        if (stillViewing()) _liked = result.liked;
        owner.endLike(entry, liked: result.liked, count: result.count);
      }
      return null;
    } catch (e) {
      if (!favorite) owner.endLike(entry);
      return stillViewing() ? errorText(e) : null;
    } finally {
      if (favorite) _pendingFavorites.remove(target);
      if (stillViewing()) _changed();
    }
  }

  void leave() {
    if (willMinimize) {
      if (canReturnToVideo) unawaited(returnToVideo());
      unawaited(holdSpeed(false));
      mini = true;
      _changed();
    } else {
      stop();
    }
  }

  void stop({bool save = true}) {
    _generation++;
    _release(save: save);
    _wantPlay = false;
    _listenInPlace = false;
    item = null;
    details = null;
    _suspended = mini = loading = false;
    error = notice = null;
    bullets = const [];
    _changed();
  }

  void _release({bool save = true}) {
    _cancelAudioHandoff();
    _progress?.cancel();
    _stall?.cancel();
    _healthyTicks = 0;
    _bufferEnd = Duration.zero;
    _reconnect?.cancel();
    _reconnect = null;
    if (save) _save();
    _boosting = false;
    _lastTick = null;
    firstFrameReady = false;
    final old = controller;
    controller = null;
    old?.removeListener(_observe);
    if (old != null) unawaited(old.dispose());
    if (_wasPlaying) {
      _wasPlaying = false;
      if (!audioOnly) unawaited(_wake(false));
    }
  }

  @override
  void dispose() {
    _closed = true;
    _noticeTimer?.cancel();
    _release(save: false);
    super.dispose();
  }
}
