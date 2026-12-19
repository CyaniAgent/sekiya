import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Displacement is measured from touch-down, not the most recent drag event.
/// Discard the dead zone so crossing it never causes a sudden volume jump.
class VolumeSlide {
  VolumeSlide(this._y, this._height, this._initial);
  final double _y, _height, _initial;
  static const deadZone = 28.0;
  static const _channel = MethodChannel('dev.skono.sekiya/media_volume');
  bool _started = false;
  int _revision = 0;

  Future<void> update(
    double y, {
    required Future<void> Function(double) local,
    required ValueChanged<String> show,
    String mediaVolume = '媒体音量',
    String volume = '音量',
    String useKeys = '请使用设备音量键',
  }) async {
    final dy = _y - y;
    if (!_started && dy.abs() <= deadZone) return;
    final delta = dy.sign * ((dy.abs() - deadZone) / _height).clamp(0.0, 1.0);
    final start = !_started;
    _started = true;
    final revision = ++_revision;
    final system = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
    double level;
    if (system) {
      try {
        final actual = await _channel.invokeMethod<double>('slide', {
          'start': start,
          'delta': delta,
        });
        if (actual == null) throw const FormatException();
        level = actual;
      } on Exception {
        if (revision == _revision) show(useKeys);
        return;
      }
    } else {
      level = (_initial + delta).clamp(0.0, 1.0);
      await local(level);
    }
    if (revision == _revision) {
      show('${system ? mediaVolume : volume} ${(level * 100).round()}%');
    }
  }
}
