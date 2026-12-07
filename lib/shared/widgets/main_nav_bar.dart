import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

class NavItem {
  const NavItem({required this.icon, required this.label, this.badge = 0});

  final MeltIcons icon;
  final String label;

  /// Unread count shown as a dot with a number (0 hides it).
  final int badge;
}

/// Bottom navigation: outline icons only (labels are for screen readers). The selected item sits
/// on an organic squircle that morphs in, and its icon is drawn bolder (not colour alone).
class MainNavBar extends StatelessWidget {
  const MainNavBar({
    required this.items,
    required this.currentIndex,
    required this.onTap,
    super.key,
  });

  final List<NavItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.navigationBackground,
        border: Border(top: BorderSide(color: colors.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MeltSize.navBar,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: _NavButton(
                    key: ValueKey('nav-${items[i].label}'),
                    item: items[i],
                    selected: i == currentIndex,
                    onTap: () => onTap(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: item.badge > 0
          ? '${item.label}, ${item.badge} unread'
          : item.label,
      child: ExcludeSemantics(
        child: MeltPressable(
          onTap: onTap,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedContainer(
                      duration: MeltMotion.of(context, MeltMotion.morph),
                      curve: MeltMotion.melt,
                      width: 56,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: selected
                            ? colors.primary
                            : colors.primary.withValues(alpha: 0),
                        shape: MeltShapeBorder(
                          MeltShape.asymmetricSquircle,
                          phase: selected ? 0 : 1,
                        ),
                      ),
                      child: MeltIcon(
                        item.icon,
                        size: MeltSize.icon,
                        strokeWidth: selected ? 2.1 : 1.6,
                        color: selected
                            ? colors.primaryForeground
                            : colors.textSecondary,
                      ),
                    ),
                    if (item.badge > 0)
                      Positioned(
                        right: 4,
                        top: -2,
                        child: Container(
                          constraints: const BoxConstraints(
                            minWidth: 17,
                            minHeight: 17,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          decoration: BoxDecoration(
                            color: colors.wine,
                            borderRadius: MeltRadius.fullAll,
                            border: Border.all(
                              color: colors.navigationBackground,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${item.badge}',
                            style: MeltTypography.of(MeltTextVariant.badgeSmall)
                                .copyWith(color: colors.onWine),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
