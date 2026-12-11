import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import 'back_navigation.dart';

class TopBlackBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final VoidCallback onNotificationsTap;
  final VoidCallback onBackTap;
  final int unreadNotifications;
  final int selectedBoard;
  final List<int> availableBoards;
  final ValueChanged<int> onBoardSelected;
  final SubscriberSortBy selectedSort;
  final ValueChanged<SubscriberSortBy> onSortSelected;
  final bool showSearchAndFilter;
  final bool showBackButton;

  const TopBlackBar({
    super.key,
    required this.title,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onNotificationsTap,
    required this.onBackTap,
    required this.unreadNotifications,
    required this.selectedBoard,
    required this.availableBoards,
    required this.onBoardSelected,
    required this.selectedSort,
    required this.onSortSelected,
    this.showSearchAndFilter = true,
    this.showBackButton = false,
  });

  @override
  Size get preferredSize =>
      Size.fromHeight(showSearchAndFilter ? 124 : 68);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.pureBlack,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            14,
            8,
            14,
            showSearchAndFilter ? 12 : 8,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Upper header row: App Icon (or Back arrow on sub-pages) + Title (Right in RTL) + Red-badged Bell & Three-lines Board Dropdown (Left in RTL)
              SizedBox(
                height: 46,
                child: Row(
                  children: [
                    if (showBackButton) ...[
                      AppBackButton(
                        onTap: onBackTap,
                        size: 38,
                        iconSize: 22,
                      ),
                      const SizedBox(width: 4),
                    ] else ...[
                      const AppHeaderIcon(),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      title,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const Spacer(),
                    _ToolbarActionIcon(
                      icon: Icons.notifications_active_rounded,
                      tooltip: 'الإشعارات',
                      badgeCount: unreadNotifications,
                      badgeColor: AppColors.dangerRed,
                      isFramed: false,
                      onTap: onNotificationsTap,
                    ),
                    const SizedBox(width: 4),
                    _ThreeLinesBoardDropdown(
                      selectedBoard: selectedBoard,
                      availableBoards: availableBoards,
                      onBoardSelected: onBoardSelected,
                    ),
                  ],
                ),
              ),
              if (showSearchAndFilter) ...[
                const SizedBox(height: 10),
                // Lower toolbar row: Search Box (Right in RTL) + Sliders Sort Filter icon (Left in RTL)
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFF07090D),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: AppColors.searchBorder
                                  .withValues(alpha: 0.75),
                              width: 1.15,
                            ),
                          ),
                          child: TextField(
                            controller: searchController,
                            onChanged: onSearchChanged,
                            scrollPadding: EdgeInsets.zero,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 14.5,
                            ),
                            cursorColor: AppColors.primaryBlue,
                            decoration: InputDecoration(
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: InputBorder.none,
                              hintText: 'ابحث عن مشترك، هاتف، بورد، قاطع...',
                              hintStyle: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13.5,
                              ),
                              prefixIcon: const Icon(
                                Icons.search_rounded,
                                color: AppColors.textPrimary,
                                size: 21,
                              ),
                              suffixIcon: searchController.text.isNotEmpty
                                  ? IconButton(
                                      onPressed: onClearSearch,
                                      icon: const Icon(
                                        Icons.close_rounded,
                                        color: AppColors.textSecondary,
                                        size: 18,
                                      ),
                                      splashRadius: 18,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _SortFilterDropdown(
                        selectedSort: selectedSort,
                        onSortSelected: onSortSelected,
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Displays the app's launcher icon beside the page title in the top black bar.
class AppHeaderIcon extends StatelessWidget {
  final double size;

  const AppHeaderIcon({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Transform.scale(
          scale: 1.48,
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: AppColors.pureBlack,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.dangerRed, width: 2),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: AppColors.dangerRed,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Three-lines icon in the upper toolbar that opens the registered Boards dropdown.
class _ThreeLinesBoardDropdown extends StatelessWidget {
  final int selectedBoard;
  final List<int> availableBoards;
  final ValueChanged<int> onBoardSelected;

  const _ThreeLinesBoardDropdown({
    required this.selectedBoard,
    required this.availableBoards,
    required this.onBoardSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isFiltered = selectedBoard != 0;
    final options = <(int, String)>[
      (0, 'الكل'),
      ...availableBoards.map((b) => (b, 'بورد $b')),
    ];

    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: AppColors.primaryBlue.withValues(alpha: 0.15),
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<int>(
        tooltip: 'اختيار البورد',
        onSelected: onBoardSelected,
        offset: const Offset(0, 46),
        elevation: 10,
        color: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(minWidth: 145, maxWidth: 200),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1.1),
        ),
        itemBuilder: (context) {
          return options.map((entry) {
            final (value, label) = entry;
            final isSelected = selectedBoard == value;
            return PopupMenuItem<int>(
              value: value,
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected
                            ? AppColors.primaryBlue
                            : AppColors.textPrimary,
                        fontSize: 13.5,
                        fontWeight:
                            isSelected ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (isSelected) ...[
                    const SizedBox(width: 8),
                    const Icon(
                      Icons.check_rounded,
                      size: 17,
                      color: AppColors.primaryBlue,
                    ),
                  ],
                ],
              ),
            );
          }).toList();
        },
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.menu_rounded,
                color:
                    isFiltered ? AppColors.primaryBlue : AppColors.textPrimary,
                size: 27,
              ),
              if (isFiltered)
                Positioned(
                  top: 8,
                  left: 8,
                  child: Container(
                    width: 7.5,
                    height: 7.5,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.pureBlack,
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Sliders filter button next to the search bar that opens the Sort Filters menu.
class _SortFilterDropdown extends StatelessWidget {
  final SubscriberSortBy selectedSort;
  final ValueChanged<SubscriberSortBy> onSortSelected;

  const _SortFilterDropdown({
    required this.selectedSort,
    required this.onSortSelected,
  });

  static const List<(SubscriberSortBy, IconData)> _sortOptions = [
    (SubscriberSortBy.none, Icons.list_alt_rounded),
    (SubscriberSortBy.dueAmount, Icons.payments_rounded),
    (SubscriberSortBy.amps, Icons.bolt_rounded),
    (SubscriberSortBy.subscriptionDate, Icons.calendar_today_rounded),
    (SubscriberSortBy.alphabetical, Icons.sort_by_alpha_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final isSorted = selectedSort != SubscriberSortBy.none;

    return Theme(
      data: Theme.of(context).copyWith(
        splashColor: AppColors.primaryBlue.withValues(alpha: 0.15),
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<SubscriberSortBy>(
        tooltip: 'فلاتر الترتيب',
        onSelected: onSortSelected,
        offset: const Offset(0, 48),
        elevation: 10,
        color: AppColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(minWidth: 185, maxWidth: 230),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.borderSubtle, width: 1.1),
        ),
        itemBuilder: (context) {
          return _sortOptions.map((entry) {
              final (sortType, icon) = entry;
              final isSelected = selectedSort == sortType;
              return PopupMenuItem<SubscriberSortBy>(
                value: sortType,
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      icon,
                      size: 18,
                      color: isSelected
                          ? AppColors.primaryBlue
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        sortType.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isSelected
                              ? AppColors.primaryBlue
                              : AppColors.textPrimary,
                          fontSize: 13.5,
                          fontWeight:
                              isSelected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                    if (isSelected)
                      const Icon(
                        Icons.check_rounded,
                        size: 17,
                        color: AppColors.primaryBlue,
                      ),
                  ],
                ),
              );
            }).toList();
        },
        child: SizedBox(
          width: 42,
          height: 44,
          child: Center(
            child: SlidersFilterIcon(
              color: isSorted ? AppColors.primaryBlue : AppColors.textPrimary,
              size: 27,
            ),
          ),
        ),
      ),
    );
  }
}

/// Custom vector icon matching the uploaded 2-horizontal-sliders-with-hollow-ring-knobs image.
class SlidersFilterIcon extends StatelessWidget {
  final Color color;
  final double size;

  const SlidersFilterIcon({
    super.key,
    this.color = Colors.white,
    this.size = 27,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SlidersFilterIconPainter(color: color),
      ),
    );
  }
}

class _SlidersFilterIconPainter extends CustomPainter {
  final Color color;

  const _SlidersFilterIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * 0.088
      ..strokeCap = StrokeCap.round;

    final leftX = w * 0.08;
    final rightX = w * 0.92;
    final ringRadius = h * 0.105;

    // Top slider: hollow ring knob on the right (~65%)
    final y1 = h * 0.33;
    final cx1 = w * 0.65;
    canvas.drawLine(Offset(leftX, y1), Offset(cx1 - ringRadius, y1), strokePaint);
    canvas.drawCircle(Offset(cx1, y1), ringRadius, strokePaint);
    canvas.drawLine(Offset(cx1 + ringRadius, y1), Offset(rightX, y1), strokePaint);

    // Bottom slider: hollow ring knob on the left (~35%)
    final y2 = h * 0.67;
    final cx2 = w * 0.35;
    canvas.drawLine(Offset(leftX, y2), Offset(cx2 - ringRadius, y2), strokePaint);
    canvas.drawCircle(Offset(cx2, y2), ringRadius, strokePaint);
    canvas.drawLine(Offset(cx2 + ringRadius, y2), Offset(rightX, y2), strokePaint);
  }

  @override
  bool shouldRepaint(covariant _SlidersFilterIconPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ToolbarActionIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final int badgeCount;
  final Color badgeColor;
  final bool isFramed;
  final VoidCallback onTap;

  const _ToolbarActionIcon({
    required this.icon,
    required this.tooltip,
    required this.badgeCount,
    required this.badgeColor,
    required this.isFramed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isFramed ? const Color(0xFF0B0E14) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: isFramed
                  ? Border.all(
                      color: AppColors.borderSubtle.withValues(alpha: 0.95),
                      width: 1.2,
                    )
                  : null,
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  icon,
                  color: AppColors.textPrimary,
                  size: 25,
                ),
                if (badgeCount > 0)
                  Positioned(
                    top: 7,
                    left: 7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4.5,
                        vertical: 1,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.pureBlack,
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          badgeCount > 9 ? '9+' : '$badgeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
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
