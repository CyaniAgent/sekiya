import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

String? remoteDigit(LogicalKeyboardKey key) {
  for (final first in [LogicalKeyboardKey.digit0, LogicalKeyboardKey.numpad0]) {
    final value = key.keyId - first.keyId;
    if (value >= 0 && value <= 9) return value.toString();
  }
  return null;
}

/// A remote-friendly keypad. Callers own validation and the resulting action.
class TvNumberPad extends StatefulWidget {
  const TvNumberPad({
    required this.title,
    required this.prefix,
    required this.isValid,
    required this.onSubmit,
    this.initial = '',
    this.maxLength = 18,
    super.key,
  });
  final String title, prefix, initial;
  final int maxLength;
  final bool Function(String value) isValid;
  final ValueChanged<String> onSubmit;

  @override
  State<TvNumberPad> createState() => _TvNumberPadState();
}

class _TvNumberPadState extends State<TvNumberPad> {
  late String _digits = widget.initial;
  final _open = FocusNode(debugLabel: '打开视频号');

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  void _append(String digit) {
    if (_digits.length < widget.maxLength) setState(() => _digits += digit);
  }

  void _delete() {
    if (_digits.isNotEmpty) setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final valid = widget.isValid(_digits);
    return Focus(
      canRequestFocus: false,
      onKeyEvent: (_, event) {
        if (event is KeyUpEvent) return KeyEventResult.ignored;
        if (event.logicalKey == LogicalKeyboardKey.backspace) {
          _delete();
          return KeyEventResult.handled;
        }
        final digit = remoteDigit(event.logicalKey);
        if (digit == null) return KeyEventResult.ignored;
        if (event is KeyDownEvent) {
          _append(digit);
          if (widget.isValid(_digits)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _open.requestFocus();
            });
          }
        }
        return KeyEventResult.handled;
      },
      child: AlertDialog(
        insetPadding: const EdgeInsets.all(16),
        title: Text(widget.title),
        content: SizedBox(
          width: 360,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${widget.prefix}${_digits.isEmpty ? ' …' : _digits}',
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                for (final row in ['123', '456', '789', '×0✓'])
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      spacing: 10,
                      children: [
                        for (final key in row.split(''))
                          Expanded(
                            child: FilledButton.tonal(
                              focusNode: key == '✓' ? _open : null,
                              autofocus: key == (widget.isValid(widget.initial) ? '✓' : '1'),
                              style:
                                  FilledButton.styleFrom(
                                    minimumSize: const Size(0, 50),
                                    textStyle: theme.textTheme.titleLarge,
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                  ).copyWith(
                                    backgroundColor: WidgetStateProperty.resolveWith(
                                      (states) => states.contains(WidgetState.focused)
                                          ? theme.colorScheme.onSurface
                                          : null,
                                    ),
                                    foregroundColor: WidgetStateProperty.resolveWith(
                                      (states) => states.contains(WidgetState.focused)
                                          ? theme.colorScheme.surface
                                          : null,
                                    ),
                                  ),
                              onPressed: switch (key) {
                                '×' => _digits.isEmpty ? null : _delete,
                                '✓' => !valid ? null : () => widget.onSubmit(_digits),
                                _ => () => _append(key),
                              },
                              child: switch (key) {
                                '×' => Icon(
                                  Icons.backspace_outlined,
                                  semanticLabel: context.l10n.backspace,
                                ),
                                '✓' => FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(context.l10n.open),
                                ),
                                _ => Text(key),
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
