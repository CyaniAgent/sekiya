import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';
import 'core.dart';

/// A recycled element never shares a flight with a different piece of content.
/// The tag retains a token, not the source element or its route.
final _origins = Expando<Object>();
Object origin(BuildContext context, String key) => (_origins[context] ??= Object(), key);

enum TouchStrength { selection, light, medium }

extension Motion on Preferences {
  Duration timing(BuildContext context, int milliseconds) {
    if (MediaQuery.disableAnimationsOf(context) || value(Choice.motionStyle) == 2) {
      return Duration.zero;
    }
    return Duration(milliseconds: (milliseconds * 100 / value(Choice.motionSpeed)).round());
  }

  bool flies(BuildContext context, Option option) =>
      on(option) && value(Choice.motionStyle) == 0 && !MediaQuery.disableAnimationsOf(context);

  void feedback([TouchStrength strength = TouchStrength.selection]) {
    if (!on(Option.haptics) || tv) return;
    switch (strength) {
      case TouchStrength.selection:
        HapticFeedback.selectionClick();
      case TouchStrength.light:
        HapticFeedback.lightImpact();
      case TouchStrength.medium:
        HapticFeedback.mediumImpact();
    }
  }
}

extension TouchFeedback on BuildContext {
  void touch([TouchStrength strength = TouchStrength.selection]) =>
      read<Preferences?>()?.feedback(strength);

  VoidCallback? touchAction(VoidCallback? action, [TouchStrength strength = TouchStrength.light]) =>
      action == null
      ? null
      : () {
          touch(strength);
          action();
        };

  ValueChanged<T> touchChange<T>(
    ValueChanged<T> action, [
    TouchStrength strength = TouchStrength.selection,
  ]) => (value) {
    touch(strength);
    action(value);
  };
}

/// Tab taps give feedback in the tab bar; only a completed drag gives it here.
class TouchTabPages extends StatefulWidget {
  const TouchTabPages({required this.children, this.controller, this.physics, super.key});

  /// Kept-alive pages can remain mounted and ticking while off screen.
  static bool activeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_ActiveTab>()?.active ?? true;

  final List<Widget> children;
  final TabController? controller;
  final ScrollPhysics? physics;

  @override
  State<TouchTabPages> createState() => _TouchTabPagesState();
}

class _ActiveTab extends InheritedWidget {
  const _ActiveTab(this.active, {required super.child});
  final bool active;

  @override
  bool updateShouldNotify(_ActiveTab oldWidget) => active != oldWidget.active;
}

class _TouchTabPagesState extends State<TouchTabPages> {
  int? _dragOrigin;

  bool _scroll(ScrollNotification notification) {
    if (notification.depth != 0 ||
        notification.metrics is! PageMetrics ||
        notification.metrics.axis != Axis.horizontal) {
      return false;
    }
    final page = (notification.metrics as PageMetrics).page?.round();
    if (notification is ScrollStartNotification) {
      _dragOrigin = notification.dragDetails == null ? null : page;
    } else if (notification is ScrollEndNotification) {
      final origin = _dragOrigin;
      _dragOrigin = null;
      if (origin != null && page != null && origin != page) context.touch();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final tabs = widget.controller ?? DefaultTabController.of(context);
    final active = TouchTabPages.activeOf(context);
    return NotificationListener<ScrollNotification>(
      onNotification: _scroll,
      child: TabBarView(
        controller: tabs,
        physics: widget.physics,
        children: [
          for (final (index, child) in widget.children.indexed)
            ListenableBuilder(
              // The page may own a GlobalKey for transitions between layouts.
              key: child.key == null ? null : ValueKey(child.key),
              listenable: tabs,
              builder: (_, page) => _ActiveTab(active && tabs.index == index, child: page!),
              child: child,
            ),
        ],
      ),
    );
  }
}

// Navigator.popUntil can pop several ContentRoutes for a single press.
final _pendingPop = Expando<bool>();

/// Leave gesture recognition and the system's back preview to the Material route.
class ContentRoute<T> extends MaterialPageRoute<T> {
  ContentRoute(
    BuildContext context, {
    required super.builder,
    super.settings,
    this.onCovered,
    bool media = false,
  }) : _prefs = context.read<Preferences>(),
       _reduced = MediaQuery.disableAnimationsOf(context),
       super(
         allowSnapshotting: !media && context.read<Preferences>().value(Choice.motionStyle) != 0,
       );
  final Preferences _prefs;
  final bool _reduced;
  final VoidCallback? onCovered;

  @override
  void didChangeNext(Route<dynamic>? nextRoute) {
    super.didChangeNext(nextRoute);
    if (nextRoute is PageRoute && nextRoute.opaque) onCovered?.call();
  }

  @override
  bool didPop(T? result) {
    final interactive = popGestureInProgress;
    final popped = super.didPop(result);
    if (popped && !interactive && _pendingPop[_prefs] != true) {
      _pendingPop[_prefs] = true;
      _prefs.feedback();
      scheduleMicrotask(() => _pendingPop[_prefs] = null);
    }
    return popped;
  }

  Duration _scaled(Duration base) => _reduced || _prefs.value(Choice.motionStyle) == 2
      ? Duration.zero
      : Duration(
          milliseconds: (base.inMilliseconds * 100 / _prefs.value(Choice.motionSpeed)).round(),
        );

  @override
  Duration get transitionDuration => _scaled(super.transitionDuration);
  @override
  Duration get reverseTransitionDuration => _scaled(super.reverseTransitionDuration);
}

class SharedVisual extends StatelessWidget {
  const SharedVisual({
    required this.tag,
    required this.option,
    required this.child,
    this.shuttle,
    this.radius = 0,
    this.keep = false,
    this.uncrop = false,
    super.key,
  });
  final Object? tag;
  final Option option;
  final Widget child;
  final Widget? shuttle;
  final double radius;
  final bool keep, uncrop;

  @override
  Widget build(BuildContext context) {
    final enabled = context.select<Preferences, bool>(
      (p) => p.on(option) && p.value(Choice.motionStyle) == 0,
    );
    if (tag == null || !enabled || MediaQuery.disableAnimationsOf(context)) return child;
    return Hero(
      tag: tag!,
      transitionOnUserGestures: true,
      createRectTween: (begin, end) => RectTween(begin: begin, end: end),
      placeholderBuilder: keep
          ? (_, size, child) => SizedBox.fromSize(
              size: size,
              child: Visibility.maintain(visible: false, child: child),
            )
          : null,
      flightShuttleBuilder: shuttle == null
          ? null
          : (_, animation, direction, from, to) => AnimatedBuilder(
              animation: animation,
              child: uncrop ? Flow(delegate: _Uncrop(animation), children: [shuttle!]) : shuttle,
              builder: (context, child) => ClipRRect(
                key: const ValueKey('shared-flight'),
                borderRadius: BorderRadius.circular(radius * (1 - animation.value)),
                child: child,
              ),
            ),
      child: child,
    );
  }
}

class ExpandControl extends StatelessWidget {
  const ExpandControl({required this.expanded, required this.onPressed, super.key});
  final bool expanded;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    expanded: expanded,
    child: IconButton(
      tooltip: expanded ? context.l10n.collapse : context.l10n.expand,
      onPressed: context.touchAction(onPressed, TouchStrength.selection),
      icon: AnimatedRotation(
        duration: context.watch<Preferences>().timing(context, 200),
        curve: Curves.easeOutCubic,
        turns: expanded ? .5 : 0,
        child: const Icon(Icons.expand_more_rounded),
      ),
    ),
  );
}

/// Paint the same decoded thumbnail from 'cover' to 'contain' without stretching it.
class _Uncrop extends FlowDelegate {
  _Uncrop(this.progress) : super(repaint: progress);
  final Animation<double> progress;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      const BoxConstraints();

  @override
  void paintChildren(FlowPaintingContext context) {
    final image = context.getChildSize(0);
    final area = context.size;
    if (image == null || image.isEmpty || area.isEmpty) return;
    final sx = area.width / image.width, sy = area.height / image.height;
    final t = progress.value.clamp(0.0, 1.0);
    final scale = math.max(sx, sy) * (1 - t) + math.min(sx, sy) * t;
    final offset = (area.center(Offset.zero) - image.center(Offset.zero) * scale);
    context.paintChild(
      0,
      transform: Matrix4.identity()
        ..setEntry(0, 0, scale)
        ..setEntry(1, 1, scale)
        ..setEntry(0, 3, offset.dx)
        ..setEntry(1, 3, offset.dy),
    );
  }

  @override
  bool shouldRepaint(_Uncrop oldDelegate) => oldDelegate.progress != progress;
}

class CoverOrigin extends StatelessWidget {
  const CoverOrigin(
    this.url, {
    required this.tag,
    required this.child,
    required this.radius,
    this.option = Option.heroVideo,
    this.width,
    this.fit = BoxFit.cover,
    super.key,
  });
  final Object? tag;
  final String url;
  final double radius;
  final Option option;
  final double? width;
  final BoxFit fit;
  final Widget child;
  @override
  Widget build(BuildContext context) => SharedVisual(
    tag: tag,
    option: option,
    radius: radius,
    uncrop: fit == BoxFit.cover && url.isNotEmpty,
    shuttle: Photo(url, width: width, fit: fit),
    child: child,
  );
}

class SearchOrigin extends StatelessWidget {
  const SearchOrigin({required this.tag, required this.child, super.key});
  final Object tag;
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SharedVisual(
      tag: tag,
      option: Option.heroSearch,
      keep: true,
      shuttle: Material(
        color: c.surfaceContainerHigh,
        shape: const StadiumBorder(),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Icon(Icons.search_rounded, color: c.onSurfaceVariant),
          ),
        ),
      ),
      child: child,
    );
  }
}
