import 'package:material_ui/material_ui.dart';

import 'motion.dart';

/// Compact filters scroll horizontally. Search categories wrap in equal rows.
class FilterBar<T> extends StatelessWidget {
  const FilterBar({
    required this.options,
    required this.value,
    required this.onChanged,
    this.trailing,
    this.inset = 16,
    this.wrap = false,
    super.key,
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  final Widget? trailing;
  final double inset;
  final bool wrap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final chips = [
      for (final option in options.entries)
        ChoiceChip(
          label: Text(option.value),
          showCheckmark: false,
          shape: const StadiumBorder(),
          side: BorderSide.none,
          selectedColor: colors.secondaryContainer,
          backgroundColor: colors.surfaceContainer,
          labelStyle: TextStyle(
            color: value == option.key ? colors.onSecondaryContainer : colors.onSurfaceVariant,
            fontWeight: value == option.key ? FontWeight.w600 : FontWeight.w400,
          ),
          selected: value == option.key,
          onSelected: (_) {
            if (value != option.key) {
              context.touch();
              onChanged(option.key);
            }
          },
        ),
    ];
    if (wrap && chips.isNotEmpty) {
      return LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context);
          final labelStyle = Theme.of(context).textTheme.labelLarge
              ?.copyWith(fontWeight: FontWeight.w600);
          final widest = options.values.fold<double>(scale.scale(32), (width, label) {
            final measured = TextPainter.computeMaxIntrinsicWidth(
              text: TextSpan(text: label, style: labelStyle),
              textDirection: Directionality.of(context),
              textScaler: scale,
            );
            return measured > width ? measured : width;
          });
          final space = 40 + widest;
          final capacity = ((box.maxWidth + 8) / (space + 8)).floor().clamp(1, chips.length);
          final columns = (chips.length / (chips.length / capacity).ceil()).ceil();
          final width = ((box.maxWidth + 8) / columns - 8).clamp(0.0, space > 148 ? space : 148.0);
          return Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final chip in chips) SizedBox(width: width, child: chip),
              ?trailing,
            ],
          );
        },
      );
    }
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            primary: false,
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: inset, vertical: 3),
            child: Row(spacing: 8, children: chips),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

bool matchesEntry(
  String query, {
  required String title,
  String author = '',
  String id = '',
  String uid = '',
}) {
  final needle = query.trim().toLowerCase();
  return needle.isEmpty ||
      title.toLowerCase().contains(needle) ||
      author.toLowerCase().contains(needle) ||
      id == needle ||
      id.isNotEmpty && 'ov$id' == needle ||
      uid.isNotEmpty && 'uid$uid' == needle.replaceAll(' ', '');
}
