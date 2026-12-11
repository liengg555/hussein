import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';
import 'subscriber_details_screen.dart';

class SubscribersScreen extends StatelessWidget {
  final GeneratorController controller;
  final VoidCallback onAddSubscriberTap;

  const SubscribersScreen({
    super.key,
    required this.controller,
    required this.onAddSubscriberTap,
  });

  void _showAddOptionSheet(BuildContext context) {
    final labelCtrl = TextEditingController();
    final customCount =
        controller.statusOptions.where((o) => !o.isBuiltIn).length;
    int selectedColorIdx =
        customCount % GeneratorController.extraOptionColors.length;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 8,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 22,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 42,
                        height: 4,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: AppColors.borderSubtle,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        AppBackButton(
                          onTap: () => Navigator.of(ctx).maybePop(),
                          size: 34,
                          iconSize: 19,
                          showBorder: true,
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'إضافة خيار تصنيف جديد',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: labelCtrl,
                      autofocus: true,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'اسم الخيار (مثال: مؤجل، معفى، مفصول...)',
                        hintStyle: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                        filled: true,
                        fillColor: AppColors.scaffoldBg,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide:
                              const BorderSide(color: AppColors.borderSubtle),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide(
                            color: GeneratorController
                                .extraOptionColors[selectedColorIdx],
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'اختر لون الدائرة',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(
                        GeneratorController.extraOptionColors.length,
                        (index) {
                          final color =
                              GeneratorController.extraOptionColors[index];
                          final isSelected = selectedColorIdx == index;
                          return GestureDetector(
                            onTap: () =>
                                setModalState(() => selectedColorIdx = index),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.transparent,
                                  width: 2.6,
                                ),
                                boxShadow: isSelected
                                    ? [
                                        BoxShadow(
                                          color: color.withValues(alpha: 0.5),
                                          blurRadius: 10,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: isSelected
                                  ? const Icon(
                                      Icons.check_rounded,
                                      color: Colors.white,
                                      size: 20,
                                    )
                                  : null,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () {
                          final text = labelCtrl.text.trim();
                          if (text.isEmpty) return;
                          final chosenColor = GeneratorController
                              .extraOptionColors[selectedColorIdx];
                          final newId = controller.addCustomStatusOption(
                            label: text,
                            color: chosenColor,
                          );
                          Navigator.pop(ctx);
                          controller.setStatusFilter(newId);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: GeneratorController
                              .extraOptionColors[selectedColorIdx],
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'إضافة الخيار',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedFilter = controller.selectedStatusFilter;
    final items = controller.filteredSubscribers(selectedFilter);
    final boardSubs = controller.boardFilteredSubscribers;

    return Column(
      children: [
        // Slim dark capsule pills: 'الكل' without blue dot, status pills with colored circles
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SlimDarkDotPill(
                  label: 'الكل',
                  dotColor: AppColors.primaryBlue,
                  showDot: false,
                  isSelected: selectedFilter == 'all',
                  onTap: () => controller.setStatusFilter('all'),
                ),
                ...controller.statusOptions.map((option) {
                  final count =
                      boardSubs.where((s) => s.statusId == option.id).length;
                  return Padding(
                    padding: const EdgeInsets.only(right: 7),
                    child: _SlimDarkDotPill(
                      label: '${option.label} $count',
                      dotColor: option.color,
                      showDot: true,
                      isSelected: selectedFilter == option.id,
                      onTap: () => controller.setStatusFilter(option.id),
                    ),
                  );
                }),
                const SizedBox(width: 7),
                _AddFilterOptionButton(
                  onTap: () => _showAddOptionSheet(context),
                ),
              ],
            ),
          ),
        ),
        if (controller.selectedSort != SubscriberSortBy.none)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Row(
              children: [
                Flexible(
                  child: Material(
                    color: const Color(0xFF131A24),
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: AppColors.primaryBlue.withValues(alpha: 0.6),
                        width: 1.15,
                      ),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: controller.toggleSortDirection,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.swap_vert_rounded,
                              size: 18,
                              color: AppColors.primaryBlue,
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              controller.sortDescending
                                  ? Icons.arrow_downward_rounded
                                  : Icons.arrow_upward_rounded,
                              size: 15,
                              color: Colors.white,
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                controller.selectedSort.directionLabel(
                                  descending: controller.sortDescending,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Tooltip(
                  message: 'إلغاء الترتيب',
                  child: Material(
                    color: const Color(0xFF131A24),
                    shape: const CircleBorder(
                      side: BorderSide(color: Color(0xFF232A35)),
                    ),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => controller.setSortBy(SubscriberSortBy.none),
                      child: const SizedBox(
                        width: 32,
                        height: 32,
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: items.isEmpty
              ? _EmptySubscribersView(
                  isSearching: controller.searchQuery.trim().isNotEmpty ||
                      controller.selectedBoard != 0 ||
                      selectedFilter != 'all',
                  onAddTap: onAddSubscriberTap,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final sub = items[index];
                    return _SubscriberCard(
                      subscriber: sub,
                      controller: controller,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => SubscriberDetailsScreen(
                              subscriberId: sub.id,
                              controller: controller,
                            ),
                          ),
                        );
                      },
                      onStatusSelected: (newStatusId) {
                        controller.updateSubscriberStatus(sub.id, newStatusId);
                        final opt = controller.statusById(newStatusId);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تم تحديث حالة ${sub.name} إلى ${opt.label}',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      onDelete: () {
                        controller.deleteSubscriber(sub.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تم حذف المشترك ${sub.name}'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

class _SlimDarkDotPill extends StatelessWidget {
  final String label;
  final Color dotColor;
  final bool showDot;
  final bool isSelected;
  final VoidCallback onTap;

  const _SlimDarkDotPill({
    required this.label,
    required this.dotColor,
    this.showDot = true,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutCubic,
          height: 31,
          padding: EdgeInsets.symmetric(horizontal: showDot ? 11.5 : 14),
          decoration: BoxDecoration(
            color: isSelected
                ? const Color(0xFF171E28)
                : const Color(0xFF0E1217),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: isSelected
                  ? (showDot
                      ? dotColor.withValues(alpha: 0.7)
                      : const Color(0xFF475569))
                  : const Color(0xFF232A35),
              width: 1.05,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showDot) ...[
                Container(
                  width: 11.5,
                  height: 11.5,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  color: isSelected
                      ? AppColors.textPrimary
                      : const Color(0xFFA0ABB8),
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  height: 1.1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddFilterOptionButton extends StatelessWidget {
  final VoidCallback onTap;

  const _AddFilterOptionButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'إضافة خيار جديد',
      child: Material(
        color: const Color(0xFF0E1217),
        shape: const StadiumBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Container(
            height: 31,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF232A35),
                width: 1.05,
              ),
            ),
            child: const Center(
              child: Icon(
                Icons.add_rounded,
                size: 17,
                color: Color(0xFFA0ABB8),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SubscriberCard extends StatelessWidget {
  static const String _deleteAction = '__delete__';

  final Subscriber subscriber;
  final GeneratorController controller;
  final VoidCallback onTap;
  final ValueChanged<String> onStatusSelected;
  final VoidCallback onDelete;

  const _SubscriberCard({
    required this.subscriber,
    required this.controller,
    required this.onTap,
    required this.onStatusSelected,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final statusOpt = controller.statusById(subscriber.statusId);
    final statusColor = statusOpt.color;
    final ampsStr = GeneratorController.formatAmps(subscriber.amps);
    final dueAmount = subscriber.dueAmount;

    return Material(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 118),
          padding: const EdgeInsets.fromLTRB(15, 14, 15, 15),
          child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Right column: Board / Phase / Breaker with numbers brought closer to words
            SizedBox(
              width: 46,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _BoardSpecRow(
                    label: 'بورد',
                    number: '${subscriber.boardNumber}',
                  ),
                  const SizedBox(height: 5),
                  _BoardSpecRow(
                    label: 'فيز',
                    number: '${subscriber.phase}',
                  ),
                  const SizedBox(height: 5),
                  _BoardSpecRow(
                    label: 'قاطع',
                    number: '${subscriber.breakerNumber}',
                  ),
                ],
              ),
            ),
            Container(
              width: 0.8,
              margin: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
              color: AppColors.borderSubtle.withValues(alpha: 0.65),
            ),

            // 2. Center column: Name -> Phone number -> Ampere count & word
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    subscriber.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.phone_iphone_rounded,
                        size: 14.5,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          subscriber.phone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$ampsStr ',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const TextSpan(
                          text: 'أمبير',
                          style: TextStyle(
                            color: Color(0xFFE2E8F0),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),

            // 3. Left column: Status pill at top + Due amount below it (without the word 'المستحقات')
            Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                PopupMenuButton<String>(
                  tooltip: 'تغيير حالة الدفع',
                  onSelected: (val) {
                    if (val == _deleteAction) {
                      onDelete();
                    } else {
                      onStatusSelected(val);
                    }
                  },
                  offset: const Offset(0, 38),
                  color: AppColors.surfaceElevated,
                  surfaceTintColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: const BorderSide(color: AppColors.borderSubtle),
                  ),
                  itemBuilder: (context) {
                    return [
                      ...controller.statusOptions.map((opt) {
                        final active = subscriber.statusId == opt.id;
                        return PopupMenuItem<String>(
                          value: opt.id,
                          height: 38,
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: opt.color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  opt.label,
                                  style: TextStyle(
                                    color: active
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary,
                                    fontSize: 13,
                                    fontWeight: active
                                        ? FontWeight.w800
                                        : FontWeight.w600,
                                  ),
                                ),
                              ),
                              if (active)
                                Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: opt.color,
                                ),
                            ],
                          ),
                        );
                      }),
                      const PopupMenuDivider(height: 8),
                      const PopupMenuItem<String>(
                        value: _deleteAction,
                        height: 36,
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                              color: AppColors.dangerRed,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'حذف المشترك',
                              style: TextStyle(
                                color: AppColors.dangerRed,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ];
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5.5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: statusColor.withValues(alpha: 0.55),
                      ),
                    ),
                    child: Text(
                      statusOpt.label,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Text(
                    '${GeneratorController.formatCurrency(dueAmount)} د.ع',
                    style: TextStyle(
                      color: dueAmount > 0
                          ? Colors.white
                          : AppColors.textMuted,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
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

/// Single compact row for 'بورد' / 'فيز' / 'قاطع' with numbers close to the words,
/// aligned vertically, and a smaller semi-transparent separator line.
class _BoardSpecRow extends StatelessWidget {
  final String label;
  final String number;

  const _BoardSpecRow({
    required this.label,
    required this.number,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 32,
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                overflow: TextOverflow.visible,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  height: 1.15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            SizedBox(
              width: 14,
              child: Text(
                number,
                textAlign: TextAlign.right,
                maxLines: 1,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14.5,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Container(
          width: 38,
          height: 0.75,
          color: Colors.white.withValues(alpha: 0.13),
        ),
      ],
    );
  }
}

class _EmptySubscribersView extends StatelessWidget {
  final bool isSearching;
  final VoidCallback onAddTap;

  const _EmptySubscribersView({
    required this.isSearching,
    required this.onAddTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 74,
              height: 74,
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Icon(
                isSearching
                    ? Icons.search_off_rounded
                    : Icons.people_outline_rounded,
                size: 34,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isSearching ? 'لا توجد نتائج مطابقة للتصفية' : 'لا يوجد مشتركين',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSearching
                  ? 'جرب تغيير البورد أو حالة الدفع أو البحث بكلمة أخرى'
                  : 'اضغط على زر الإضافة الأزرق بالأسفل لإضافة مشترك جديد للمولد',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
