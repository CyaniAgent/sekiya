import 'dart:math' as math;

enum PageDemand { none, preload, next }

/// Estimate demand from actual vertical scroll updates, not changes in layout.
/// A jump (e.g. Page Down on a TV) can be the only update in a gesture.
class FeedPrediction {
  Duration? _last;
  double _speed = 0;

  void reset() {
    _last = null;
    _speed = 0;
  }

  PageDemand update({
    required Duration now,
    required double delta,
    required double remaining,
    required double viewport,
    required Duration leadTime,
  }) {
    if (delta <= 0 || viewport <= 0) {
      reset();
      return PageDemand.none;
    }
    final elapsed = _last == null ? null : (now - _last!).inMicroseconds;
    _last = now;
    if (elapsed == null || elapsed > 200000 || elapsed < 0) {
      _speed = 0;
    } else if (elapsed > 0) {
      // Bound single-frame spikes before smoothing; a pause starts a new sample.
      final sample = math.min(delta * Duration.microsecondsPerSecond / elapsed, viewport * 6);
      _speed = _speed * .6 + sample * .4;
    }

    // Keep demand paging independent of the optional look-ahead.
    if (remaining <= 450) return PageDemand.next;
    final lead = math.max(delta, _speed * leadTime.inMilliseconds / 1000);
    final window = math.max(450.0, viewport * .85) + math.min(lead, viewport * 2);
    return remaining <= window ? PageDemand.preload : PageDemand.none;
  }
}
