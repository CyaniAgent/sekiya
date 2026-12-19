import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';

/// Keep resizing local to the split; commit one preference when the drag ends.
class SplitView extends StatefulWidget {
  const SplitView({
    required this.ratio,
    required this.left,
    required this.right,
    required this.minLeft,
    required this.minRight,
    super.key,
  });
  final Choice ratio;
  final Widget left, right;
  final double minLeft, minRight;
  @override
  State<SplitView> createState() => _SplitViewState();
}

class _SplitViewState extends State<SplitView> {
  double? _drag;
  bool _focus = false, _hover = false;

  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    final c = Theme.of(context).colorScheme;
    final key = widget.ratio;
    final active = _focus || _hover || _drag != null;
    final direction = Directionality.of(context) == TextDirection.ltr ? 1 : -1;
    return LayoutBuilder(
      builder: (context, box) {
        const divider = 1.0;
        final width = math.max(1.0, box.maxWidth - divider);
        final lo = math.max(widget.minLeft, width * key.min / 100);
        final hi = math.min(width - widget.minRight, width * key.max / 100);
        double limit(double x) => lo <= hi
            ? x.clamp(lo, hi)
            : width * widget.minLeft / (widget.minLeft + widget.minRight);
        final left = limit(_drag ?? width * prefs.value(key) / 100);
        final percent = left / width * 100;
        void commit(double x) {
          final ratio = (limit(x) * 100 / width).round();
          if (ratio != prefs.value(key)) prefs.select(key, ratio);
        }

        void reset() => prefs.select(key, key.initial);

        final handle = Semantics(
          label: context.l10n.splitRatio,
          hint: context.l10n.resizeHelp,
          value: context.l10n.leftWidth(percent.round()),
          increasedValue: context.l10n.leftWidth((limit(left + width * .03) * 100 / width).round()),
          decreasedValue: context.l10n.leftWidth((limit(left - width * .03) * 100 / width).round()),
          onIncrease: () => commit(left + width * .03),
          onDecrease: () => commit(left - width * .03),
          onTap: reset,
          child: Focus(
            // A remote must be able to cross the divider with a single press.
            canRequestFocus: !prefs.tv,
            onFocusChange: (v) => setState(() => _focus = v),
            onKeyEvent: (_, event) {
              if (event is KeyUpEvent) return KeyEventResult.ignored;
              switch (event.logicalKey) {
                case LogicalKeyboardKey.arrowLeft:
                  commit(left - direction * width * .03);
                case LogicalKeyboardKey.arrowRight:
                  commit(left + direction * width * .03);
                case LogicalKeyboardKey.enter ||
                    LogicalKeyboardKey.select ||
                    LogicalKeyboardKey.home:
                  reset();
                default:
                  return KeyEventResult.ignored;
              }
              return KeyEventResult.handled;
            },
            child: MouseRegion(
              cursor: SystemMouseCursors.resizeColumn,
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: GestureDetector(
                key: ValueKey(key),
                behavior: HitTestBehavior.opaque,
                onDoubleTap: reset,
                dragStartBehavior: DragStartBehavior.down,
                onHorizontalDragStart: (_) => setState(() => _drag = left),
                onHorizontalDragUpdate: (d) =>
                    setState(() => _drag = limit((_drag ?? left) + d.delta.dx * direction)),
                onHorizontalDragCancel: () => setState(() => _drag = null),
                onHorizontalDragEnd: (_) {
                  commit(_drag ?? left);
                  setState(() => _drag = null);
                },
                child: Container(
                  width: active ? 8 : 6,
                  height: 42,
                  decoration: BoxDecoration(
                    color: active ? c.primary : c.outline,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
            ),
          ),
        );
        // Both panels touch the divider. Only the visible grip owns gestures.
        return Stack(
          children: [
            Row(
              crossAxisAlignment: box.hasBoundedHeight
                  ? CrossAxisAlignment.stretch
                  : CrossAxisAlignment.start,
              children: [
                SizedBox(width: left, child: widget.left),
                const SizedBox(width: divider),
                Expanded(child: widget.right),
              ],
            ),
            if (prefs.on(Option.splitLine))
              PositionedDirectional(
                key: ValueKey((key, 'line')),
                start: left,
                top: 0,
                bottom: 0,
                width: divider,
                child: IgnorePointer(child: ColoredBox(color: c.outlineVariant)),
              ),
            PositionedDirectional(
              start: left + divider / 2 - 4,
              width: 8,
              top: 0,
              bottom: 0,
              child: Center(child: handle),
            ),
          ],
        );
      },
    );
  }
}
