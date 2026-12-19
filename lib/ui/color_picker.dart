import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/strings.dart';
import '../data/preferences.dart';

String _hex(Color color) =>
    (color.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase();

class CustomColorTile extends StatelessWidget {
  const CustomColorTile({super.key});
  @override
  Widget build(BuildContext context) {
    final prefs = context.watch<Preferences>();
    return ListTile(
      title: Text(context.l10n.customColor),
      subtitle: Text(
        '${prefs.on(Option.dynamicColor) ? context.l10n.fallbackColor : ""}#${_hex(prefs.seed)}',
      ),
      leading: CircleAvatar(backgroundColor: prefs.seed, radius: 15),
      trailing: const Icon(Icons.colorize_rounded),
      onTap: () async {
        final color = await showDialog<Color>(
          context: context,
          builder: (_) => _Picker(prefs.seed),
        );
        if (color != null && context.mounted) prefs.setSeed(color);
      },
    );
  }
}

class _Picker extends StatefulWidget {
  const _Picker(this.initial);
  final Color initial;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late HSVColor hsv = HSVColor.fromColor(widget.initial);
  late final _controller = TextEditingController(text: _hex(widget.initial));
  bool _invalid = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onHex(String text) {
    final value = text.trim().replaceFirst(RegExp(r'^#'), '');
    setState(() {
      _invalid = !RegExp(r'^[a-fA-F0-9]{6}$').hasMatch(value);
      if (!_invalid) hsv = HSVColor.fromColor(Color(0xff000000 | int.parse(value, radix: 16)));
    });
  }

  Widget slider(String label, double value, HSVColor Function(double) next) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label),
        Slider(
          value: value.clamp(0, 1),
          divisions: 360,
          semanticFormatterCallback: (v) => '$label ${(v * 100).round()}%',
          onChanged: (v) => setState(() {
            hsv = next(v);
            _controller.text = _hex(hsv.toColor());
            _invalid = false;
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final preview = ColorScheme.fromSeed(
      seedColor: hsv.toColor(),
      brightness: Theme.of(context).brightness,
    );
    return AlertDialog(
      title: Text(context.l10n.customColor),
      scrollable: true,
      content: SizedBox(
        width: 340,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                CircleAvatar(backgroundColor: hsv.toColor(), radius: 20),
                const SizedBox(width: 14),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      labelText: context.l10n.colorValue,
                      prefixText: '#',
                      errorText: _invalid ? context.l10n.invalidHex : null,
                    ),
                    onChanged: _onHex,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            slider(context.l10n.hue, hsv.hue / 360, (v) => hsv.withHue(v * 360)),
            slider(context.l10n.saturation, hsv.saturation, hsv.withSaturation),
            slider(context.l10n.brightness, hsv.value, hsv.withValue),
            Material(
              color: preview.primaryContainer,
              borderRadius: BorderRadius.circular(22),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.palette_rounded, color: preview.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.l10n.colorPreview,
                        style: TextStyle(color: preview.onPrimaryContainer),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.l10n.cancel)),
        FilledButton(
          onPressed: _invalid ? null : () => Navigator.pop(context, hsv.toColor()),
          child: Text(context.l10n.apply),
        ),
      ],
    );
  }
}
