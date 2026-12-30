import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Destination metadata for the 5-tab Assetra bottom navigation bar.
class AssetraNavDestination {
  const AssetraNavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.isCenterAction = false,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool isCenterAction;
}

const List<AssetraNavDestination> kAssetraDestinations = [
  AssetraNavDestination(
    label: 'Home',
    icon: Icons.home_outlined,
    activeIcon: Icons.home_rounded,
  ),
  AssetraNavDestination(
    label: 'Explore',
    icon: Icons.explore_outlined,
    activeIcon: Icons.explore_rounded,
  ),
  AssetraNavDestination(
    label: 'Add',
    icon: Icons.add_rounded,
    activeIcon: Icons.add_rounded,
    isCenterAction: true,
  ),
  AssetraNavDestination(
    label: 'Community',
    icon: Icons.groups_outlined,
    activeIcon: Icons.groups_rounded,
  ),
  AssetraNavDestination(
    label: 'Profile',
    icon: Icons.person_outline_rounded,
    activeIcon: Icons.person_rounded,
  ),
];

/// Modern Forest Green, Gold & Warm Ivory 5-tab bottom navigation bar.
class AssetraBottomNavBar extends StatelessWidget {
  const AssetraBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('assetra-bottom-nav'),
      decoration: const BoxDecoration(
        color: AppColors.ivoryCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: AppColors.hairline, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x14173326),
            blurRadius: 20,
            offset: Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
          child: Row(
            children: [
              for (var i = 0; i < kAssetraDestinations.length; i++)
                Expanded(
                  child: _NavBarItem(
                    destination: kAssetraDestinations[i],
                    selected: selectedIndex == i,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarItem extends StatelessWidget {
  const _NavBarItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final AssetraNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (destination.isCenterAction) {
      return Semantics(
        button: true,
        selected: selected,
        label: destination.label,
        child: InkWell(
          key: Key('nav-tab-${destination.label.toLowerCase()}'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: 48,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: selected
                          ? const [AppColors.forestDeep, AppColors.forest]
                          : const [AppColors.forest, AppColors.forestSoft],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.goldBright
                          : AppColors.goldBorder,
                      width: selected ? 1.8 : 1.1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (selected ? AppColors.gold : AppColors.forestDeep)
                            .withValues(alpha: selected ? 0.30 : 0.18),
                        blurRadius: selected ? 12 : 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: AnimatedScale(
                    duration: const Duration(milliseconds: 200),
                    scale: selected ? 1.08 : 1.0,
                    child: Icon(
                      destination.activeIcon,
                      color: AppColors.goldBright,
                      size: 22,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  destination.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    color: selected ? AppColors.forestDeep : AppColors.inkMuted,
                    letterSpacing: 0.1,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      label: destination.label,
      child: InkWell(
        key: Key('nav-tab-${destination.label.toLowerCase()}'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: selected ? AppColors.sageTint : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadii.pill),
                  border: selected
                      ? Border.all(color: AppColors.goldBorder, width: 1)
                      : null,
                ),
                child: AnimatedScale(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  scale: selected ? 1.08 : 1.0,
                  child: Icon(
                    selected ? destination.activeIcon : destination.icon,
                    size: 22,
                    color: selected ? AppColors.forestDeep : AppColors.inkSubtle,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.forestDeep : AppColors.inkMuted,
                  letterSpacing: 0.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Preserves offstage tab state while smoothly cross-fading and sliding on tab switches.
class SmoothTabStack extends StatelessWidget {
  const SmoothTabStack({
    super.key,
    required this.index,
    required this.children,
  });

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          _AnimatedTabPane(
            active: i == index,
            child: children[i],
          ),
      ],
    );
  }
}

class _AnimatedTabPane extends StatelessWidget {
  const _AnimatedTabPane({
    required this.active,
    required this.child,
  });

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !active,
      child: Offstage(
        offstage: !active,
        child: TickerMode(
          enabled: active,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            opacity: active ? 1.0 : 0.0,
            child: child,
          ),
        ),
      ),
    );
  }
}
