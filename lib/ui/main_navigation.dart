import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';

String destinationTitle(BuildContext context, int id) => switch (id) {
  0 => context.l10n.home,
  1 => context.l10n.posts,
  2 => context.l10n.discover,
  3 => context.l10n.profile,
  _ => throw RangeError.index(id, mainDestinations),
};

const mainDestinations = [
  ('首页', Icons.home_outlined, Icons.home_rounded),
  ('动态', Icons.forum_outlined, Icons.forum_rounded),
  ('发现', Icons.explore_outlined, Icons.explore_rounded),
  ('我的', Icons.person_outline_rounded, Icons.person_rounded),
];

/// Both the home screen and the interactive settings preview use page IDs.
/// Reordering destinations does not change the selected page.
class MainBottomBar extends StatelessWidget {
  const MainBottomBar({
    required this.selected,
    required this.onSelect,
    required this.order,
    required this.labels,
    required this.floating,
    super.key,
  });

  final List<int> order;
  final NavigationDestinationLabelBehavior labels;
  final bool floating;

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final iconsOnly = labels == NavigationDestinationLabelBehavior.alwaysHide;
    final nav = NavigationBar(
      selectedIndex: order.indexOf(selected),
      height: iconsOnly
          ? 58
          : floating
          ? 66
          : null,
      maintainBottomViewPadding: true,
      labelBehavior: labels,
      onDestinationSelected: (index) => onSelect(order[index]),
      destinations: [
        for (final i in order)
          NavigationDestination(
            icon: Icon(mainDestinations[i].$2),
            selectedIcon: Icon(mainDestinations[i].$3),
            label: destinationTitle(context, i),
            tooltip:
                iconsOnly ||
                    labels == NavigationDestinationLabelBehavior.onlyShowSelected && selected != i
                ? destinationTitle(context, i)
                : '',
          ),
      ],
    );
    if (!floating) return nav;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(14, 4, 14, 10),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(32),
        clipBehavior: Clip.antiAlias,
        child: MediaQuery.removeViewPadding(context: context, removeBottom: true, child: nav),
      ),
    );
  }
}
