import 'package:material_ui/material_ui.dart';
import '../theme/app_theme.dart';

class BottomBlackNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomBlackNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
  });

  static const List<_NavItemSpec> _items = [
    _NavItemSpec(
      label: 'المشتركين',
      activeIcon: Icons.people_alt_rounded,
      inactiveIcon: Icons.people_outline_rounded,
    ),
    _NavItemSpec(
      label: 'احصائيات',
      activeIcon: Icons.insert_chart_rounded,
      inactiveIcon: Icons.insert_chart_outlined_rounded,
    ),
    _NavItemSpec(
      label: 'الموارد',
      activeIcon: Icons.inventory_2_rounded,
      inactiveIcon: Icons.inventory_2_outlined,
    ),
    _NavItemSpec(
      label: 'الحساب',
      activeIcon: Icons.account_circle_rounded,
      inactiveIcon: Icons.account_circle_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.pureBlack,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        child: SafeArea(
        top: false,
        child: SizedBox(
          height: 68,
          child: Row(
            children: List.generate(_items.length, (index) {
              final item = _items[index];
              final isSelected = index == currentIndex;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(index),
                  splashColor: Colors.white.withValues(alpha: 0.12),
                  highlightColor: Colors.transparent,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          isSelected ? item.activeIcon : item.inactiveIcon,
                          size: 25,
                          color: isSelected
                              ? Colors.white
                              : const Color(0xFF8A95A5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF8A95A5),
                            fontSize: 12.5,
                            fontWeight:
                                isSelected ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
          ),
        ),
      ),
    );
  }
}

class _NavItemSpec {
  final String label;
  final IconData activeIcon;
  final IconData inactiveIcon;

  const _NavItemSpec({
    required this.label,
    required this.activeIcon,
    required this.inactiveIcon,
  });
}
