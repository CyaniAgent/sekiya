import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/accounts.dart';
import '../l10n/strings.dart';
import 'account_switcher.dart';
import 'core.dart';
import 'insert_image.dart';
import 'motion.dart';
import 'saved_images.dart';

enum _Panel { stickers, accounts }

/// The panel takes over the IME's space, rather than stacking above it.
mixin InputPanels<T extends StatefulWidget> on State<T> {
  _Panel? _panel;
  double _height = 0;
  TextEditingValue? _selection;
  LocalHistoryEntry? _history;

  bool get panelOpen => _panel != null;

  void closePanel() {
    if (!mounted || !panelOpen) return;
    setState(() {
      _panel = null;
      _selection = null;
    });
    _history?.remove();
  }

  @override
  void dispose() {
    _panel = null;
    _history?.remove();
    super.dispose();
  }

  double get _keyboard {
    final view = View.of(context);
    return view.viewInsets.bottom / view.devicePixelRatio;
  }

  void _toggle(_Panel next, TextEditingController field) {
    if (_panel == next) return closePanel();
    if (!panelOpen) {
      _selection = field.value;
      _height = _keyboard > 0 ? _keyboard : 258;
      // A page can have a parent back action (e.g. Discover → Home). Consume
      // back locally first. A modal composer still needs to pop its send result.
      final route = ModalRoute.of(context);
      if (route is PageRoute) {
        _history = LocalHistoryEntry(
          impliesAppBarDismissal: false,
          onRemove: () {
            _history = null;
            closePanel();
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
    bool resizeForKeyboard = true,
    bool enabled = true,
    double? maxHeight,
  }) {
    if (!panelOpen) return const SizedBox.shrink();
    final media = MediaQuery.of(context);
    final height = math.min(_height, maxHeight ?? media.size.height * .6);
    final body = _panel == _Panel.accounts
        ? AccountSwitcher(onSelected: closePanel)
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
      canPop: _history != null,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && _history == null) closePanel();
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
              final inset = resizeForKeyboard ? MediaQuery.viewInsetsOf(ctx).bottom : 0.0;
              final panelHeight = math.max(0.0, height - padding);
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
