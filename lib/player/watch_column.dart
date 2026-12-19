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
  bool _collapsed = false;
  double _distance = 0;

  void _fold(bool value) {
    _distance = 0;
    if (_collapsed != value) setState(() => _collapsed = value);
  }

  bool _scroll(ScrollNotification event) {
    if (event.metrics.axis != Axis.vertical || event.depth > 1) return false;
    if (event is ScrollStartNotification) _distance = 0;
    final delta = switch (event) {
      ScrollUpdateNotification(:final scrollDelta) => scrollDelta ?? 0.0,
      OverscrollNotification(:final overscroll, dragDetails: != null) => overscroll,
      _ => 0.0,
    };
    if (delta == 0) return false;
    if (_distance.sign != delta.sign) _distance = 0;
    _distance += delta;
    if (!_collapsed && _distance >= 36) {
      _fold(true);
    } else if (_collapsed && event.metrics.extentBefore <= 2 && _distance <= -18) {
      _fold(false);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final paused = context.select<Playback, bool>(
      (p) => !p.live && p.ready && !p.loading && !p.playing,
    );
    final canFold = paused && !prefs.tv && widget.height > kToolbarHeight + 20;
    final restoring = context.select<Playback, bool>((p) => p.suspended || p.loading);
    if (!canFold && !restoring) _collapsed = false;
    final player = widget.player(canFold ? () => _fold(true) : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: _collapsed ? 1 : 0),
          duration: prefs.timing(context, 210),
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
                  top: 0,
                  height: widget.height,
                  child: Visibility(
                    visible: t < 1,
                    maintainState: true,
                    child: IgnorePointer(ignoring: _collapsed, child: child),
                  ),
                ),
                if (t > 0)
                  Opacity(
                    opacity: t,
                    child: Material(
                      color: Theme.of(context).colorScheme.surface,
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: _FoldedBar(onBack: widget.onBack, onExpand: () => _fold(false)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: canFold && prefs.on(Option.foldPaused) ? _scroll : null,
            child: widget.details,
          ),
        ),
      ],
    );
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
