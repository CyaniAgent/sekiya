import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:media_kit_video/media_kit_video.dart' as mk;

import '../data/preferences.dart';
import 'playback.dart';

/// Scope the system UI and orientation requests to the active player route.
class PlayerFullscreen {
  PlayerFullscreen(this._player);

  final Playback _player;
  bool _active = false;
  bool? _landscape;
  String? _item;

  void setActive(bool full) {
    if (_active == full || kIsWeb) return;
    _active = full;
    if (!_player.prefs.tv &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      if (full) {
        _player.addListener(_syncOrientation);
        _player.prefs.addListener(_syncOrientation);
        _syncOrientation();
      } else {
        _player.removeListener(_syncOrientation);
        _player.prefs.removeListener(_syncOrientation);
        _item = null;
        _orient(null);
      }
    }
    unawaited(_system(full));
  }

  void _syncOrientation() {
    if (!_active) return;
    final preference = _player.prefs.value(Choice.fullscreenDirection);
    if (preference != 0) {
      _orient(switch (preference) {
        2 => true,
        3 => false,
        _ => null,
      });
      return;
    }
    final key = _player.item?.key;
    final size = _player.controller?.value.size;
    if (_player.line == '仅音频' || _player.error != null) {
      _orient(null);
    } else if (_player.ready && size != null && size.isFinite && !size.isEmpty) {
      _orient(size.width == size.height ? null : size.width > size.height);
    } else if (key != _item) {
      // Keep the current orientation while reconnecting to the same video.
      _orient(null);
    }
    _item = key;
  }

  void _orient(bool? landscape) {
    if (landscape == _landscape) return;
    _landscape = landscape;
    unawaited(
      SystemChrome.setPreferredOrientations(switch (landscape) {
        true => const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight],
        false => const [DeviceOrientation.portraitUp],
        null => const [],
      }),
    );
  }

  Future<void> _system(bool full) async {
    if (kIsWeb) return;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        // Recent Android versions enforce edge-to-edge. Hide transient bars
        // through the activity; older builds still use the Flutter fallback.
        try {
          await const MethodChannel('dev.skono.sekiya/player')
              .invokeMethod<void>('fullscreen', full);
          return;
        } on MissingPluginException {
          break;
        } on PlatformException catch (error) {
          debugPrint('无法切换系统栏，使用 Flutter 全屏模式：$error');
        }
      case TargetPlatform.iOS:
        break;
      case TargetPlatform.windows || TargetPlatform.macOS || TargetPlatform.linux:
        await (full ? mk.defaultEnterNativeFullscreen() : mk.defaultExitNativeFullscreen());
        return;
      case TargetPlatform.fuchsia:
        return;
    }
    await SystemChrome.setEnabledSystemUIMode(
      full ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
  }
}
