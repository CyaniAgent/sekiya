import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import '../domain/content.dart';

List<Bullet> filterBullets(List<Bullet> input, {required String filter, required bool merge}) {
  final skip = filter.toLowerCase().split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty);
  final last = <String, int>{};
  return input
      .where((bullet) {
        final key = bullet.text.toLowerCase();
        if (skip.any(key.contains)) return false;
        final seen = last[key];
        if (merge && seen != null && bullet.at - seen < 6000) return false;
        last[key] = bullet.at;
        return true;
      })
      .toList(growable: false);
}

class BulletOverlay extends StatefulWidget {
  const BulletOverlay(this.bullets, this.position, this.playing, this.speed, {super.key});
  final List<Bullet> bullets;
  final Duration position;
  final bool playing;
  final double speed;
  @override
  State<BulletOverlay> createState() => _BulletOverlayState();
}

/// Only enqueue new events. The canvas renderer owns layout, tracks and motion.
class _BulletOverlayState extends State<BulletOverlay> {
  DanmakuController<void>? _screen;
  Record? _filterKey, _style;
  List<Bullet> _items = const [];
  int? _last;
  int _index = 0;
  bool _queued = false;
  late DanmakuOption _options;
  bool _color = true, _update = false;

  int _lowerBound(int ms) {
    int lo = 0, hi = _items.length;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (_items[mid].at < ms) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void _sync(Duration _) {
    _queued = false;
    final screen = _screen;
    if (!mounted || screen == null) return;
    if (_update) {
      _update = false;
      screen.updateOption(_options);
    }
    final now = widget.position.inMilliseconds;
    final previous = _last;
    if (previous == null || now < previous || now - previous > 1200 * widget.speed.clamp(1, 3)) {
      screen.clear();
      _index = _lowerBound(now - 150);
    }
    _last = now;
    if (!widget.playing) {
      if (screen.running) screen.pause();
      return;
    }
    if (!screen.running) screen.resume();
    // Bound work for bursts at a single timestamp; skip stale items after seeking.
    var emitted = 0;
    while (_index < _items.length && _items[_index].at <= now) {
      final b = _items[_index++];
      if (emitted++ >= 40) {
        _index = _lowerBound(now + 1);
        break;
      }
      screen.addDanmaku(
        DanmakuContentItem<void>(
          b.text,
          color: _color ? Color(b.color) : Colors.white,
          type: switch (b.mode) {
            'top' => DanmakuItemType.top,
            'bottom' => DanmakuItemType.bottom,
            _ => DanmakuItemType.scroll,
          },
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<Preferences>();
    final filter = (widget.bullets, p.filter, p.on(Option.merge), p.on(Option.colorBullets));
    if (_filterKey != filter) {
      _filterKey = filter;
      _color = filter.$4;
      _items = filterBullets(widget.bullets, filter: filter.$2, merge: filter.$3);
      _last = null;
    }
    final style = (
      p.value(Choice.bulletSize),
      p.value(Choice.bulletArea),
      p.value(Choice.bulletOpacity),
      p.value(Choice.bulletFont),
      widget.speed.clamp(.25, 4.0),
    );
    if (_style != style) {
      _update = _style != null;
      _style = style;
      _options = DanmakuOption(
        fontSize: style.$1.toDouble(),
        fontFamily: Preferences.fonts[style.$4],
        fontWeight: 5,
        area: style.$2 / 100,
        opacity: style.$3 / 100,
        duration: 7.5 / style.$5,
        staticDuration: 4 / style.$5,
        lineHeight: 1.25,
      );
    }
    if (!_queued) {
      _queued = true;
      WidgetsBinding.instance.addPostFrameCallback(_sync);
    }
    return IgnorePointer(
      child: RepaintBoundary(
        child: ClipRect(
          child: DanmakuScreen<void>(
            option: _options,
            createdController: (controller) => _screen = controller,
          ),
        ),
      ),
    );
  }
}
