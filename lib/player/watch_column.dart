import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import '../ui/motion.dart';
import 'playback.dart';

/// Give paused video space back to the reading pane without replacing its
/// scroll controller or tearing down the renderer.
class WatchColumn extends StatefulWidget {
  const WatchColumn({
    required this.height,
    required this.player,
    required this.details,
    required this.onBack,
    super.key,
  });

  final double height;
  final Widget Function(VoidCallback? collapse) player;
  final Widget details;
  final VoidCallback onBack;

  /// Zero when the player and details are side by side.
  static double stackedHeight(Size available) {
    final Size(:width, :height) = available;
    if (width >= 880 || height < 430 && width >= 590) return 0;
    return (width * 9 / 16).clamp(0, (height - 210).clamp(height * .32, height * .60));
  }

  @override
  State<WatchColumn> createState() => _WatchColumnState();
}

class _WatchColumnState extends State<WatchColumn> {
  double _foldedBy = 0;
  bool _animate = false;

  @override
  void didUpdateWidget(WatchColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.height == oldWidget.height || _foldedBy == 0) return;
    final oldRange = oldWidget.height - kToolbarHeight;
    final newRange = widget.height - kToolbarHeight;
    _foldedBy = oldRange > 0 && newRange > 0 ? (_foldedBy / oldRange) * newRange : 0;
  }

  void _fold(bool value) {
    setState(() {
      _animate = true;
      _foldedBy = value ? widget.height - kToolbarHeight : 0;
    });
  }

  bool _dragEnabled = false;

  // ScrollPosition subtracts finger motion from the list offset. Consume the
  // header's share here, before the list (and any pull-to-refresh) sees it.
  double _consume(ScrollMetrics metrics, double offset) {
    if (!mounted || !_dragEnabled || metrics.axisDirection != AxisDirection.down) return offset;
    final remaining = offset > 0 ? (offset - metrics.extentBefore).clamp(0.0, offset) : offset;
    final next = (_foldedBy - remaining).clamp(0.0, widget.height - kToolbarHeight);
    final consumed = _foldedBy - next;
    if (consumed != 0) {
      setState(() {
        _animate = false;
        _foldedBy = next;
      });
    }
    return offset - consumed;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final paused = context.select<Playback, bool>(
      (p) => !p.live && p.ready && !p.loading && !p.playing,
    );
    final canFold = paused && !prefs.tv && widget.height > kToolbarHeight + 20;
    final restoring = context.select<Playback, bool>((p) => p.suspended || p.loading);
    final auto = prefs.on(Option.foldPaused);
    if ((!canFold && !restoring || _dragEnabled && !auto) && _foldedBy > 0) {
      _foldedBy = 0;
      _animate = true;
    }
    final range = widget.height - kToolbarHeight;
    _dragEnabled = canFold && auto;
    if (range > 0 && _foldedBy > range) _foldedBy = range;
    final behavior = ScrollConfiguration.of(context);
    final fraction = range <= 0 ? 0.0 : (_foldedBy / range).clamp(0.0, 1.0);
    final player = widget.player(canFold ? () => _fold(true) : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: fraction),
          duration: _animate ? prefs.timing(context, 210) : Duration.zero,
          curve: Curves.easeOutCubic,
          child: player,
          builder: (context, t, child) => SizedBox(
            height: widget.height + (kToolbarHeight - widget.height) * t,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: widget.height,
                  child: Visibility(
                    visible: t < 1,
                    maintainState: true,
                    child: IgnorePointer(ignoring: t > .8, child: child),
                  ),
                ),
                if (t > 0)
                  IgnorePointer(
                    ignoring: t <= .8,
                    child: ExcludeSemantics(
                      excluding: t <= .8,
                      child: Opacity(
                        opacity: t,
                        child: Material(
                          color: Theme.of(context).colorScheme.surface,
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: _FoldedBar(onBack: widget.onBack, onExpand: () => _fold(false)),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: ScrollConfiguration(
            behavior: behavior.copyWith(
              physics: _FoldPhysics(this, parent: behavior.getScrollPhysics(context)),
            ),
            child: widget.details,
          ),
        ),
      ],
    );
  }
}

class _FoldPhysics extends ScrollPhysics {
  const _FoldPhysics(this.column, {super.parent});

  final _WatchColumnState column;

  @override
  _FoldPhysics applyTo(ScrollPhysics? ancestor) =>
      _FoldPhysics(column, parent: buildParent(ancestor));

  bool _active(ScrollMetrics metrics) =>
      column.mounted && column._dragEnabled && metrics.axisDirection == AxisDirection.down;

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      _active(position) || super.shouldAcceptUserOffset(position);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) =>
      super.applyPhysicsToUserOffset(position, column._consume(position, offset));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    // A fling that ends midway through the header must not start moving the list.
    if (_active(position) &&
        velocity > 0 &&
        !position.outOfRange &&
        column._foldedBy < column.widget.height - kToolbarHeight) {
      return null;
    }
    return super.createBallisticSimulation(position, velocity);
  }
}

class _FoldedBar extends StatelessWidget {
  const _FoldedBar({required this.onBack, required this.onExpand});
  final VoidCallback onBack, onExpand;

  @override
  Widget build(BuildContext context) {
    final p = context.read<Playback>();
    final ended = p.controller?.value.isCompleted == true;
    return SizedBox(
      height: kToolbarHeight,
      child: Row(
        children: [
          BackButton(onPressed: onBack),
          Expanded(
            child: Center(
              child: TextButton.icon(
                onPressed: p.toggle,
                icon: Icon(ended ? Icons.replay_rounded : Icons.play_arrow_rounded),
                label: Text(
                  ended ? context.l10n.playAgain : context.l10n.resume,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.expandVideo,
            onPressed: onExpand,
            icon: const Icon(Icons.keyboard_arrow_down_rounded),
          ),
        ],
      ),
    );
  }
}
