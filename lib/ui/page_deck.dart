import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/preferences.dart';
import 'motion.dart';

/// Preserve all visited pages. Only the incoming page can own focus or a Hero.
class PageDeck extends StatefulWidget {
  const PageDeck({
    required this.index,
    required this.order,
    this.axis = Axis.horizontal,
    required this.children,
    super.key,
  });
  final Axis axis;
  final int index;
  final List<int> order;
  final List<Widget> children;
  @override
  State<PageDeck> createState() => _PageDeckState();
}

class _PageDeckState extends State<PageDeck> with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(vsync: this, value: 1)
    ..addStatusListener((status) {
      if (status == AnimationStatus.completed && _starts.isNotEmpty) {
        setState(_starts.clear);
      }
    });

  // Page positions in viewport units. Keep the visible pair in place if a
  // second tap reverses the slide or selects a third destination mid-flight.
  final _starts = <int, double>{};
  double get _fraction => Curves.easeInOutCubicEmphasized.transform(_progress.value);

  @override
  void didUpdateWidget(PageDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.index == oldWidget.index) return;
    final prefs = context.read<Preferences>();
    final mode = prefs.value(Choice.pageMotion);
    final duration = mode == 2 ? Duration.zero : prefs.timing(context, 320);
    if (duration == Duration.zero) {
      _starts.clear();
      _progress.value = 1;
      return;
    }
    final old = oldWidget.index;
    final next = widget.index;
    if (mode == 1 || oldWidget.axis != widget.axis) _starts.clear();
    final travelled = (_starts[old] ?? 0) * _fraction;
    _starts.updateAll((_, start) => start - travelled);
    _starts.removeWhere((_, start) => start.abs() >= 1);
    if (_starts.isEmpty) _starts[old] = 0;
    if (!_starts.containsKey(next)) {
      final forward = widget.order.indexOf(next) > widget.order.indexOf(old);
      final edge = _starts.values.reduce((a, b) => (a > b) == forward ? a : b);
      _starts[next] = edge + (forward ? 1 : -1);
    }
    _progress.duration = duration;
    _progress.forward(from: 0);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final mode = prefs.value(Choice.pageMotion);
    final horizontal = widget.axis == Axis.horizontal;
    final sign = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    final index = widget.index;
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final i in [...widget.order.where((i) => i != index), index])
            Offstage(
              key: ValueKey(i),
              offstage: i != index && !_starts.containsKey(i),
              child: IgnorePointer(
                ignoring: i != index,
                child: ExcludeSemantics(
                  excluding: i != index,
                  child: ExcludeFocus(
                    excluding: i != index,
                    child: TickerMode(
                      enabled: i == index,
                      child: HeroMode(
                        enabled: i == index,
                        child: AnimatedBuilder(
                          animation: _progress,
                          child: RepaintBoundary(child: widget.children[i]),
                          builder: (context, child) {
                            final start = _starts[i];
                            final position = start == null || mode != 0
                                ? 0.0
                                : start - (_starts[index] ?? 0) * _fraction;
                            final opacity = mode != 1 || start == null
                                ? 1.0
                                : i == index
                                ? _fraction
                                : 1 - _fraction;
                            return FractionalTranslation(
                              translation: horizontal
                                  ? Offset(position * sign, 0)
                                  : Offset(0, position),
                              child: Opacity(opacity: opacity, child: child),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
