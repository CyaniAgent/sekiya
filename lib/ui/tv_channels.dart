import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Keep the focus history of each channel separate, including on empty pages.
/// Hidden channels must never participate in directional traversal.
class TvChannels extends StatefulWidget {
  const TvChannels({
    required this.header,
    required this.pages,
    this.controller,
    this.channelKeys = true,
    this.onChanged,
    super.key,
  });

  final Widget header;
  final List<Widget> pages;
  final TabController? controller;
  final bool channelKeys;
  final ValueChanged<int>? onChanged;

  static bool focusHeader(BuildContext context) =>
      context.findAncestorStateOfType<_TvChannelsState>()?._focusHeader() ?? false;

  @override
  State<TvChannels> createState() => _TvChannelsState();
}

class _TvChannelsState extends State<TvChannels> {
  final _header = FocusNode(debugLabel: '频道栏', canRequestFocus: false);
  late final _panels = List.generate(
    widget.pages.length,
    (i) => FocusScopeNode(
      debugLabel: '频道内容 $i',
      directionalTraversalEdgeBehavior: TraversalEdgeBehavior.parentScope,
    ),
  );
  final _seen = <int>{};
  TabController? _tabs;
  int _index = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bind();
  }

  @override
  void didUpdateWidget(TvChannels oldWidget) {
    super.didUpdateWidget(oldWidget);
    _bind();
  }

  void _bind() {
    final controller = widget.controller ?? DefaultTabController.of(context);
    if (_tabs == controller) return;
    _tabs?.removeListener(_changed);
    _tabs = controller..addListener(_changed);
    _index = controller.index;
    _seen.add(_index);
  }

  void _changed() {
    final next = _tabs!.index;
    if (_index == next) return;
    final move = _panels[_index].hasFocus || _header.hasFocus;
    setState(() {
      _index = next;
      _seen.add(next);
    });
    widget.onChanged?.call(next);
    if (move) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _index == next && ModalRoute.isCurrentOf(context) == true) _enter();
      });
    }
  }

  void _enter() {
    final scope = _panels[_index];
    if (!scope.canRequestFocus) return;
    final previous = scope.focusedChild;
    if (previous != null && previous.canRequestFocus) {
      scope.requestFocus();
    } else {
      final descendants = scope.traversalDescendants;
      final content = descendants
          .where((node) => node.context?.findAncestorWidgetOfExactType<TabBar>() == null)
          .firstOrNull;
      (content ?? descendants.firstOrNull ?? scope).requestFocus();
    }
  }

  List<FocusNode> _tabsInOrder() =>
      _header.traversalDescendants
          .where((node) => node.context?.findAncestorWidgetOfExactType<TabBar>() != null)
          .toList()
        ..sort((a, b) => a.rect.left.compareTo(b.rect.left));

  bool _focusHeader() {
    final tabs = _tabsInOrder();
    if (_index >= tabs.length) return false;
    final tab = tabs[_index];
    tab.requestFocus();
    Scrollable.ensureVisible(tab.context!, alignment: .5);
    return true;
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (_header.hasFocus && (key == LogicalKeyboardKey.select || key == LogicalKeyboardKey.enter)) {
      final focused = FocusManager.instance.primaryFocus;
      if (focused?.context?.findAncestorWidgetOfExactType<TabBar>() != null) {
        if (event is KeyDownEvent) {
          final tab = _tabsInOrder().indexOf(focused!);
          if (tab == _index) {
            _enter();
          } else if (tab >= 0 && tab < widget.pages.length) {
            _tabs!.index = tab;
          }
        }
        return KeyEventResult.handled;
      }
    }
    if (key == LogicalKeyboardKey.arrowUp && _panels[_index].hasPrimaryFocus && _focusHeader()) {
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown && _header.hasFocus) {
      _enter();
      return KeyEventResult.handled;
    }
    if (widget.channelKeys &&
        (key == LogicalKeyboardKey.channelUp || key == LogicalKeyboardKey.channelDown)) {
      final next = _index + (key == LogicalKeyboardKey.channelUp ? 1 : -1);
      if (event is KeyDownEvent && next >= 0 && next < widget.pages.length) {
        _tabs!.animateTo(next, duration: const Duration(milliseconds: 160));
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  void dispose() {
    _tabs?.removeListener(_changed);
    _header.dispose();
    for (final scope in _panels) {
      scope.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    onKeyEvent: _key,
    child: Column(
      children: [
        Focus(focusNode: _header, canRequestFocus: false, child: widget.header),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (final i in _seen)
                Offstage(
                  key: ValueKey(i),
                  offstage: i != _index,
                  child: TickerMode(
                    enabled: i == _index,
                    child: FocusScope(
                      node: _panels[i],
                      skipTraversal: i != _index,
                      descendantsAreTraversable: i == _index,
                      autofocus: _seen.length == 1 && i == _index,
                      child: widget.pages[i],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
