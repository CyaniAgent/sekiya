import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:image/image.dart' as img;
import 'package:media_kit/media_kit.dart' as mpv;
import 'package:media_kit_video/media_kit_video.dart' as mk;
import 'package:video_player/video_player.dart';

import 'video_buffer.dart';

/// Both renderers expose one timeline to the controls, danmaku and mini-player.
abstract interface class PlaybackEngine implements ValueListenable<VideoPlayerValue> {
  Future<void> initialize();
  Widget view();
  Future<void> get firstFrame;
  Future<void> play();
  Future<void> pause();
  Future<void> seekTo(Duration position);
  Future<void> setPlaybackSpeed(double rate);
  Future<void> setVolume(double volume);
  Future<void> dispose();
}

class PlatformEngine implements PlaybackEngine {
  PlatformEngine(this.controller);
  final VideoPlayerController controller;

  @override
  VideoPlayerValue get value => controller.value;
  @override
  void addListener(VoidCallback listener) => controller.addListener(listener);
  @override
  void removeListener(VoidCallback listener) => controller.removeListener(listener);
  @override
  Future<void> initialize() => controller.initialize();
  @override
  Widget view() => VideoPlayer(controller);
  @override
  Future<void> get firstFrame => WidgetsBinding.instance.endOfFrame;
  @override
  Future<void> play() => controller.play();
  @override
  Future<void> pause() => controller.pause();
  @override
  Future<void> seekTo(Duration position) => controller.seekTo(position);
  @override
  Future<void> setPlaybackSpeed(double rate) => controller.setPlaybackSpeed(rate);
  @override
  Future<void> setVolume(double volume) => controller.setVolume(volume);
  @override
  Future<void> dispose() => controller.dispose();
}

class MpvEngine implements PlaybackEngine {
  MpvEngine(
    this.source, {
    required this.live,
    required this.audioOnly,
    this.prefetch = false,
    required this.bufferMiB,
    required this.timeoutSeconds,
  });
  final bool prefetch;
  final int bufferMiB, timeoutSeconds;
  VideoBuffer? _buffer;
  int get deliveredBytes => _buffer?.deliveredBytes ?? 0;
  final Uri source;
  final bool live, audioOnly;
  final _state = ValueNotifier(const VideoPlayerValue(duration: Duration.zero));
  final _subscriptions = <StreamSubscription<Object?>>[];
  final _ready = Completer<void>();
  late final mpv.Player _player;
  late final mk.VideoController? _video;
  bool _closed = false, _started = false, _requestedPlay = false;
  Timer? _fault;
  Duration _lastPosition = Duration.zero, _lastBuffer = Duration.zero;
  bool _initialized = false;
  @override
  VideoPlayerValue get value => _state.value;
  @override
  void addListener(VoidCallback listener) => _state.addListener(listener);
  @override
  void removeListener(VoidCallback listener) => _state.removeListener(listener);

  @override
  Future<void> initialize() async {
    mpv.MediaKit.ensureInitialized();
    _player = mpv.Player(
      configuration: mpv.PlayerConfiguration(
        // A bounded forward buffer for VOD, with a lower budget for live TV.
        bufferSize: bufferMiB * 1024 * 1024,
      ),
    );
    _started = true;
    _video = audioOnly ? null : mk.VideoController(_player);
    final events = _player.stream;
    for (final stream in <Stream<Object?>>[
      events.duration,
      events.width,
      events.height,
      events.completed,
      events.playing,
      events.buffering,
      events.rate,
      events.volume,
      events.position,
      events.buffer,
    ]) {
      _subscriptions.add(stream.listen((_) => _publish()));
    }
    // mpv also reports recoverable demuxer and decoder warnings on this
    // stream. Let real progress or successful initialization supersede them.
    _subscriptions.add(events.error.listen((_) => _deferFault()));
    final native = _player.platform;
    if (source.scheme == 'https' && native is mpv.NativePlayer) {
      // CDN connections sometimes go quiet for longer than mpv's initial
      // network timeout. Keep the back buffer small on TV and mobile.
      await native.setProperty('network-timeout', timeoutSeconds.toString());
      if (_closed) return;
      if (!live) await native.setProperty('demuxer-max-back-bytes', '8388608');
      if (_closed) return;
    }
    var input = source;
    if (prefetch && source.scheme == 'https' && !live) {
      final cache = _buffer = VideoBuffer(source);
      input = await cache.open();
      if (_closed) return;
      if (input != source && native is mpv.NativePlayer) {
        // Drop pre-roll frames while seeking through a distant keyframe.
        await native.setProperty('hr-seek-framedrop', 'yes');
        if (_closed) return;
        await native.setProperty('cache-pause-wait', '0.5');
        if (_closed) return;
      }
    }
    await _player.open(mpv.Media(input.toString()), play: false);
    if (_closed) return;
    _publish();
    await _ready.future;
    if (!_closed && value.hasError) throw StateError('媒体无法播放');
  }

  void _deferFault() {
    if (_closed || _fault != null || _initialized && !_requestedPlay) return;
    final delivered = deliveredBytes;
    _fault = Timer(Duration(seconds: _initialized || live ? 3 : 6), () {
      _fault = null;
      if (_closed || _initialized && !_requestedPlay) return;
      if (deliveredBytes > delivered) {
        _deferFault();
        return;
      }
      _state.value = value.copyWith(
        errorDescription: '媒体加载失败',
        isPlaying: false,
        isBuffering: false,
      );
      if (!_ready.isCompleted) _ready.complete();
    });
  }

  void _publish() {
    if (_closed) return;
    final s = _player.state;
    final w = s.width ?? 0, h = s.height ?? 0;
    // A live playlist has no finite duration. A video-size event is enough.
    final readyNow = !_initialized && (live ? w > 0 && h > 0 : s.duration > Duration.zero);
    if (readyNow || s.position > _lastPosition || s.buffer > _lastBuffer || s.completed) {
      _fault?.cancel();
      _fault = null;
    } else if (value.hasError) {
      return;
    }
    _lastPosition = s.position;
    _lastBuffer = s.buffer;
    if (readyNow) {
      _initialized = true;
      if (!_ready.isCompleted) _ready.complete();
    }
    _state.value = VideoPlayerValue(
      duration: s.duration,
      position: s.position,
      size: Size(w.toDouble(), h.toDouble()),
      isInitialized: _initialized,
      isPlaying: s.playing && !s.completed,
      isCompleted: s.completed,
      isBuffering: s.buffering,
      volume: (s.volume / 100).clamp(0.0, 1.0),
      playbackSpeed: s.rate,
      buffered: [if (s.buffer > Duration.zero) DurationRange(Duration.zero, s.buffer)],
    );
  }

  @override
  Future<void> get firstFrame => _video?.waitUntilFirstFrameRendered ?? Future<void>.value();
  Future<Uint8List?> captureFrame() async {
    // MPV supplies the original pixels. Preserve the clockwise display
    // rotation in JPEG metadata without re-encoding the frame.
    final orientation = switch (_player.state.videoParams.rotate) {
      90 => 6,
      180 => 3,
      270 => 8,
      _ => 1,
    };
    final frame = await _player.screenshot(format: 'image/jpeg');
    if (frame == null || orientation == 1) return frame;
    final exif = img.ExifData()..imageIfd.orientation = orientation;
    return img.injectJpgExif(frame, exif);
  }

  @override
  Widget view() => _video == null
      ? const SizedBox.shrink()
      : mk.Video(
          key: ObjectKey(_video),
          controller: _video,
          controls: null,
          wakelock: false,
          pauseUponEnteringBackgroundMode:
              defaultTargetPlatform != TargetPlatform.android &&
              defaultTargetPlatform != TargetPlatform.windows,
        );
  @override
  Future<void> play() {
    _requestedPlay = true;
    return _player.play();
  }

  @override
  Future<void> pause() {
    _requestedPlay = false;
    _fault?.cancel();
    _fault = null;
    return _player.pause();
  }

  @override
  Future<void> seekTo(Duration position) => _player.seek(position);
  @override
  Future<void> setPlaybackSpeed(double rate) => _player.setRate(rate);
  @override
  Future<void> setVolume(double volume) => _player.setVolume(volume * 100);
  @override
  Future<void> dispose() async {
    if (_closed) return;
    _closed = true;
    _buffer?.close();
    _fault?.cancel();
    if (!_ready.isCompleted) _ready.complete();
    _state.dispose();
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    if (_started) await _player.dispose();
  }
}
