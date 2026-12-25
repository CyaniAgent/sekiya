import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../data/preferences.dart';
import '../l10n/strings.dart';
import 'account_switcher.dart';
import 'core.dart';
import 'insert_image.dart';
import 'motion.dart';
import 'saved_images.dart';

enum _Panel { stickers, accounts }

/// The panel takes over the IME's space, rather than stacking above it.
mixin InputPanels<T extends StatefulWidget> on State<T> {
  final panelFocus = FocusNode();
  _Panel? _panel;
  double _height = 0;
  Timer? _handoff;
  TextEditingValue? _selection;
  LocalHistoryEntry? _history;

  bool get panelOpen => _panel != null;
  bool get reservingInputSpace => panelOpen || _handoff != null;
  double? get accountPanelHeight => _panel == _Panel.accounts || _handoff != null ? _height : null;

  // Explicit dismissals go back to typing. Losing the route, picking a file,
  // or signing out must not reopen the IME.
  void resumeTyping() {
    if (!mounted || !panelOpen) return;
    closePanel();
    restoreKeyboard(_height);
  }

  void restoreKeyboard(double height) {
    if (context.read<Preferences>().tv) return;
    _height = height;
    _handoff?.cancel();
    // Hardware and floating keyboards may never send a nonzero inset.
    _handoff = Timer(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _handoff = null);
    });
    final handoff = _handoff;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // A route handling local history is transiently non-current during pop.
      if (mounted &&
          _handoff == handoff &&
          ModalRoute.isCurrentOf(context) != false &&
          TickerMode.valuesOf(context).enabled) {
        panelFocus.requestFocus();
      }
    });
  }

  void focusInput() {
    if (panelOpen) {
      resumeTyping();
    } else {
      panelFocus.requestFocus();
    }
  }

  void closePanel() {
    if (!mounted || !reservingInputSpace) return;
    _handoff?.cancel();
    setState(() {
      _handoff = null;
      _panel = null;
      _selection = null;
    });
    final entry = _history;
    _history = null;
    entry?.remove();
  }

  @override
  void dispose() {
    _panel = null;
    _handoff?.cancel();
    _handoff = null;
    _history?.remove();
    panelFocus.dispose();
    super.dispose();
  }

  double get _keyboard {
    final view = View.of(context);
    return view.viewInsets.bottom / view.devicePixelRatio;
  }

  void _toggle(_Panel next, TextEditingController field) {
    if (_panel == next) return resumeTyping();
    if (!panelOpen) {
      _selection = field.value;
      if (_handoff == null) _height = _keyboard > 0 ? _keyboard : 258;
      _handoff?.cancel();
      _handoff = null;
      // A page can have a parent back action (e.g. Discover → Home). Consume
      // back locally first. A modal composer still needs to pop its send result.
      final route = ModalRoute.of(context);
      if (route is PageRoute) {
        _history = LocalHistoryEntry(
          impliesAppBarDismissal: false,
          onRemove: () {
            _history = null;
            resumeTyping();
          },
        );
        route.addLocalHistoryEntry(_history!);
      }
    }
    setState(() => _panel = next);
    // Commit the panel first. While Android slides the IME away, the panel
    // fills just the space it releases, without moving the composer twice.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _panel == next) FocusScope.of(context).unfocus();
    });
  }

  Widget panelButtons(
    TextEditingController field, {
    required bool enabled,
    required String owner,
    required ValueChanged<bool>? onBusy,
    VoidCallback? onInserted,
    int? limit,
    int? maxCodeUnits,
    bool expanded = false,
    bool accounts = false,
  }) {
    Widget button(_Panel panel, String label, IconData icon) => IconButton(
      tooltip: label,
      isSelected: _panel == panel,
      onPressed: context.touchAction(enabled ? () => _toggle(panel, field) : null),
      icon: Icon(icon),
    );
    return TextFieldTapRegion(
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (onBusy != null) ...[
            InsertImage(
              field: field,
              owner: owner,
              enabled: enabled,
              expanded: expanded,
              limit: limit,
              maxCodeUnits: maxCodeUnits,
              onInserted: onInserted,
              onBusy: (busy) {
                if (busy) closePanel();
                onBusy(busy);
              },
            ),
            button(_Panel.stickers, context.l10n.stickers, Icons.emoji_emotions_outlined),
          ],
          if (accounts)
            button(_Panel.accounts, context.l10n.switchAccount, Icons.switch_account_outlined),
        ],
      ),
    );
  }

  Widget inputPanel(
    TextEditingController field, {
    required String owner,
    int? limit,
    int? maxCodeUnits,
    VoidCallback? onInserted,
    bool enabled = true,
    double? maxHeight,
  }) {
    if (!reservingInputSpace) return const SizedBox.shrink();
    final media = MediaQuery.of(context);
    final body = !panelOpen
        ? const SizedBox.shrink()
        : _panel == _Panel.accounts
        ? AccountSwitcher(onSelected: resumeTyping)
        : StickerPicker(
            onSelected: (url) {
              if (context.read<Accounts>().owner != owner) return;
              if (!insertImageLink(
                field,
                url,
                before: _selection,
                limit: limit,
                maxCodeUnits: maxCodeUnits,
              )) {
                toast(context, context.l10n.imageTooLong);
                return;
              }
              _selection = field.value;
              onInserted?.call();
            },
          );
    return PopScope(
      canPop: !panelOpen || _history != null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _history == null) resumeTyping();
      },
      child: IgnorePointer(
        ignoring: !enabled,
        // Scaffold removes the IME inset from its body's MediaQuery. Listen to
        // the original window metrics during the hand-off, including SafeArea.
        child: MediaQuery.fromView(
          view: View.of(context),
          child: Builder(
            builder: (ctx) {
              final padding = MediaQuery.paddingOf(ctx).bottom;
              final inset = MediaQuery.viewInsetsOf(ctx).bottom;
              // Some parents (e.g. live chat) already shrink maxHeight with
              // the IME. Never deduct that inset twice.
              final available = math.min(
                _height,
                maxHeight == null ? media.size.height * .6 : maxHeight + inset,
              );
              final panelHeight = math.max(0.0, available - padding);
              return SizedBox(
                width: double.infinity,
                height: math.max(0.0, panelHeight - inset),
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: panelHeight,
                    maxHeight: panelHeight,
                    child: MediaQuery(
                      data: media,
                      child: Material(
                        color: Theme.of(context).colorScheme.surfaceContainerLow,
                        child: body,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
