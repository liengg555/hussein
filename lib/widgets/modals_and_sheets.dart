import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import 'back_navigation.dart';

class AppModals {
  static void showNotificationsSheet(
    BuildContext context,
    GeneratorController controller,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.62,
                minChildSize: 0.4,
                maxChildSize: 0.88,
                builder: (_, scrollController) {
                  return Column(
                    children: [
                      const _SheetHandle(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Row(
                          children: [
                            AppBackButton(
                              onTap: () => Navigator.of(ctx).maybePop(),
                              size: 34,
                              iconSize: 19,
                              showBorder: true,
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.notifications_active_rounded,
                                color: AppColors.primaryBlue,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Text(
                                'الإشعارات والتنبيهات',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (controller.unreadNotificationsCount > 0)
                              TextButton(
                                onPressed: controller.markAllNotificationsRead,
                                child: const Text('تحديد الكل كمقروء'),
                              ),
                          ],
                        ),
                      ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    Expanded(
                      child: controller.notifications.isEmpty
                          ? const Center(
                              child: Text(
                                'لا توجد إشعارات حالياً',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 15,
                                ),
                              ),
                            )
                          : ListView.separated(
                        controller: scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: controller.notifications.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, index) {
                          final item = controller.notifications[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: item.isUnread
                                  ? AppColors.surfaceElevated
                                  : AppColors.scaffoldBg,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: item.isUnread
                                    ? item.accentColor.withValues(alpha: 0.45)
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: item.accentColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  child: Icon(
                                    item.icon,
                                    color: item.accentColor,
                                    size: 21,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          Text(
                                            item.timeLabel,
                                            style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        item.message,
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12.5,
                                          height: 1.4,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
          ),
        );
      },
    );
  }

  static Future<void> showAppRatingDialog(
    BuildContext context,
    GeneratorController controller,
  ) async {
    int selectedStars = 5;
    final rated = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              backgroundColor: AppColors.surfaceCard,
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 26),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(
                  color: AppColors.borderSubtle,
                  width: 1.2,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: AppColors.warningAmber.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        color: AppColors.warningAmber,
                        size: 32,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'تقييم التطبيق',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'هل أعجبك تطبيق إدارة المولدة؟ يسعدنا تقييمك للتطبيق على المتجر لدعمنا في الاستمرار والتطوير.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (idx) {
                        final starNumber = idx + 1;
                        final filled = starNumber <= selectedStars;
                        return InkWell(
                          onTap: () =>
                              setDialogState(() => selectedStars = starNumber),
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(
                              filled
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: filled
                                  ? AppColors.warningAmber
                                  : AppColors.textMuted,
                              size: 34,
                            ),
                          ),
                        );
                      }),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'تقييم الآن',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      height: 40,
                      child: TextButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        child: const Text(
                          'لاحقاً',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (rated == true) {
      await controller.submitAppRating(stars: selectedStars, openStore: true);
    } else {
      controller.postponeAppRating();
    }
  }

  static void showHistorySheet(
    BuildContext context,
    GeneratorController controller,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return DraggableScrollableSheet(
                expand: false,
                initialChildSize: 0.68,
                minChildSize: 0.45,
                maxChildSize: 0.9,
                builder: (_, scrollController) {
                  return Column(
                    children: [
                      const _SheetHandle(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                        child: Row(
                          children: [
                            AppBackButton(
                              onTap: () => Navigator.of(ctx).maybePop(),
                              size: 34,
                              iconSize: 19,
                              showBorder: true,
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: AppColors.accentCyan
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: const Icon(
                                Icons.history_rounded,
                                color: AppColors.accentCyan,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 9),
                            const Expanded(
                              child: Text(
                                'سجل العمليات والحركات',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (controller.logs.isNotEmpty)
                              TextButton(
                                onPressed: controller.clearHistoryLogs,
                                child: const Text(
                                  'مسح السجل',
                                  style: TextStyle(color: AppColors.dangerRed),
                                ),
                              ),
                          ],
                        ),
                      ),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    Expanded(
                      child: controller.logs.isEmpty
                          ? const Center(
                              child: Text(
                                'السجل فارغ حالياً',
                                style: TextStyle(
                                  color: AppColors.textMuted,
                                  fontSize: 15,
                                ),
                              ),
                            )
                          : ListView.separated(
                              controller: scrollController,
                              padding: const EdgeInsets.all(16),
                              itemCount: controller.logs.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (_, index) {
                                final log = controller.logs[index];
                                final (icon, color) = _logVisuals(log.type);
                                return Container(
                                  padding: const EdgeInsets.all(13),
                                  decoration: BoxDecoration(
                                    color: AppColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: AppColors.borderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.14),
                                          borderRadius:
                                              BorderRadius.circular(11),
                                        ),
                                        child: Icon(
                                          icon,
                                          color: color,
                                          size: 20,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              log.title,
                                              style: const TextStyle(
                                                color: AppColors.textPrimary,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              log.subtitle,
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        log.timeLabel,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                );
              },
            );
          },
          ),
        );
      },
    );
  }

  static void showAddSubscriberSheet(
    BuildContext context,
    GeneratorController controller,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: _AddSubscriberSheetContent(controller: controller),
        );
      },
    );
  }

  static void showAddResourceSheet(
    BuildContext context,
    GeneratorController controller,
  ) {
    final titleCtrl = TextEditingController();
    final qtyCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    ResourceCategory category = ResourceCategory.diesel;
    bool submitAttempted = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (context, setModalState) {
              final rawCost = GeneratorController.toEnglishDigits(
                costCtrl.text.trim(),
              ).replaceAll(',', '');
              final parsedCost = int.tryParse(rawCost);
              final costError =
                  submitAttempted && (parsedCost == null || parsedCost <= 0);

              return Padding(
                padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Center(child: _SheetHandle()),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          AppBackButton(
                            onTap: () => Navigator.of(ctx).maybePop(),
                            size: 34,
                            iconSize: 19,
                            showBorder: true,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'إضافة مورد جديد (ديزل / زيوت / صيانة)',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _CatOption(
                            label: 'ديزل (كاز)',
                            selected: category == ResourceCategory.diesel,
                            onTap: () => setModalState(() {
                              category = ResourceCategory.diesel;
                            }),
                          ),
                          const SizedBox(width: 8),
                          _CatOption(
                            label: 'زيوت وفلاتر',
                            selected: category == ResourceCategory.oil,
                            onTap: () => setModalState(() {
                              category = ResourceCategory.oil;
                            }),
                          ),
                          const SizedBox(width: 8),
                          _CatOption(
                            label: 'صيانة ومواد',
                            selected: category == ResourceCategory.maintenance,
                            onTap: () => setModalState(() {
                              category = ResourceCategory.maintenance;
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _DarkInputField(
                        controller: titleCtrl,
                        label: 'البيان / الوصف',
                        hint: '',
                        icon: Icons.description_outlined,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _DarkInputField(
                              controller: qtyCtrl,
                              label: category == ResourceCategory.diesel
                                  ? 'الكمية باللتر'
                                  : 'الكمية / العدد',
                              hint: '',
                              icon: Icons.scale_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _DarkInputField(
                              controller: costCtrl,
                              hasError: costError,
                              showErrorWhenFocused: costError,
                              label: 'التكلفة (د.ع)',
                              hint: '',
                              icon: Icons.payments_outlined,
                              keyboardType: TextInputType.number,
                              onChanged: (_) {
                                if (submitAttempted) {
                                  setModalState(() {});
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton(
                          onPressed: () {
                            final cost = int.tryParse(
                              GeneratorController.toEnglishDigits(
                                costCtrl.text.trim(),
                              ).replaceAll(',', ''),
                            );
                            if (cost == null || cost <= 0) {
                              setModalState(() => submitAttempted = true);
                              return;
                            }
                            final qtyVal = double.tryParse(
                                  GeneratorController.toEnglishDigits(
                                    qtyCtrl.text.trim(),
                                  ).replaceAll(',', ''),
                                ) ??
                                0;
                            final defaultTitle = switch (category) {
                              ResourceCategory.diesel => 'تعبئة ديزل للخزان',
                              ResourceCategory.oil => 'تبديل زيت وفلاتر',
                              ResourceCategory.maintenance => 'صيانة ومواد',
                            };
                            controller.addResourceExpense(
                              title: titleCtrl.text.trim().isEmpty
                                  ? defaultTitle
                                  : titleCtrl.text.trim(),
                              category: category,
                              quantityLabel: category == ResourceCategory.diesel
                                  ? (qtyVal > 0
                                      ? '${GeneratorController.formatAmps(qtyVal)} لتر'
                                      : '')
                                  : qtyCtrl.text.trim(),
                              cost: cost,
                              addedDieselLiters:
                                  category == ResourceCategory.diesel
                                      ? qtyVal
                                      : 0,
                            );
                            Navigator.pop(context);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'حفظ المورد',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  static void showEditTariffDialog(
    BuildContext context,
    GeneratorController controller,
  ) {
    final planCtrls = <String, TextEditingController>{
      for (final plan in controller.subscriptionPlans)
        plan.id: TextEditingController(text: plan.ampPrice.toString()),
    };
    final newPlanNameCtrl = TextEditingController();
    final newPlanPriceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Row(
                  children: [
                    AppBackButton(
                      onTap: () => Navigator.of(ctx).maybePop(),
                      size: 32,
                      iconSize: 18,
                      showBorder: true,
                    ),
                    const SizedBox(width: 10),
                    const Expanded(
                      child: Text(
                        'تعديل تسعيرة الأمبير',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ...controller.subscriptionPlans.map(
                        (plan) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _DarkInputField(
                            controller: planCtrls.putIfAbsent(
                              plan.id,
                              () => TextEditingController(
                                text: plan.ampPrice.toString(),
                              ),
                            ),
                            label: 'سعر الأمبير - ${plan.name} (د.ع)',
                            hint: '',
                            icon: Icons.bolt_rounded,
                            keyboardType: TextInputType.number,
                          ),
                        ),
                      ),
                      const Divider(color: AppColors.borderSubtle, height: 18),
                      const Text(
                        'إضافة نوع اشتراك جديد (اختياري)',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _DarkInputField(
                        controller: newPlanNameCtrl,
                        label: 'اسم الاشتراك الجديد',
                        hint: '',
                        icon: Icons.layers_rounded,
                      ),
                      const SizedBox(height: 10),
                      _DarkInputField(
                        controller: newPlanPriceCtrl,
                        label: 'سعر الأمبير (د.ع)',
                        hint: '',
                        icon: Icons.payments_outlined,
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('إلغاء'),
                  ),
                  FilledButton(
                    onPressed: () {
                      final updated = <String, int>{};
                      for (final plan in controller.subscriptionPlans) {
                        final raw = GeneratorController.toEnglishDigits(
                          planCtrls[plan.id]?.text.trim() ?? '',
                        ).replaceAll(',', '');
                        updated[plan.id] =
                            int.tryParse(raw) ?? plan.ampPrice;
                      }
                      controller.updateTariffs(
                        golden: updated['golden'] ?? controller.goldenAmpPrice,
                        standard:
                            updated['standard'] ?? controller.standardAmpPrice,
                        commercial: updated['commercial'],
                        allPlanPrices: updated,
                      );
                      final customName = newPlanNameCtrl.text.trim();
                      final customPrice = int.tryParse(
                        GeneratorController.toEnglishDigits(
                          newPlanPriceCtrl.text.trim(),
                        ).replaceAll(',', ''),
                      );
                      if (customName.isNotEmpty &&
                          customPrice != null &&
                          customPrice > 0) {
                        controller.addSubscriptionPlan(
                          name: customName,
                          ampPrice: customPrice,
                        );
                      }
                      Navigator.pop(ctx);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      shape: const StadiumBorder(),
                    ),
                    child: const Text('حفظ التسعيرة'),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  static (IconData, Color) _logVisuals(LogType type) {
    switch (type) {
      case LogType.payment:
        return (Icons.payments_rounded, AppColors.successGreen);
      case LogType.subscriber:
        return (Icons.person_add_alt_1_rounded, AppColors.primaryBlue);
      case LogType.fuel:
        return (Icons.local_gas_station_rounded, AppColors.warningAmber);
      case LogType.generator:
        return (Icons.power_settings_new_rounded, AppColors.accentCyan);
      case LogType.account:
        return (Icons.receipt_long_rounded, AppColors.primaryBlue);
    }
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.borderSubtle,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _AddSubscriberSheetContent extends StatefulWidget {
  final GeneratorController controller;

  const _AddSubscriberSheetContent({required this.controller});

  @override
  State<_AddSubscriberSheetContent> createState() =>
      _AddSubscriberSheetContentState();
}

class _AddSubscriberSheetContentState
    extends State<_AddSubscriberSheetContent> {
  static const MethodChannel _contactsChannel =
      MethodChannel('diesel_generator_app/contacts');

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _ampsCtrl;
  late final TextEditingController _breakerCtrl;
  late final FocusNode _phoneFocusNode;

  late int _selectedBoard;
  late int _selectedPhase;
  late String _selectedPlanId;
  bool _phoneExited = false;
  bool _submitAttempted = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _ampsCtrl = TextEditingController(text: widget.controller.lastEnteredAmps);
    _breakerCtrl = TextEditingController();
    _phoneFocusNode = FocusNode();

    final boards = widget.controller.availableBoards;
    final savedBoard = widget.controller.lastSelectedBoard;
    final savedPhase = widget.controller.lastSelectedPhase;
    _selectedBoard = (savedBoard != null && boards.contains(savedBoard))
        ? savedBoard
        : (boards.isNotEmpty ? boards.first : 1);
    final phases = widget.controller.phasesForBoard(_selectedBoard);
    _selectedPhase = (savedPhase != null && phases.contains(savedPhase))
        ? savedPhase
        : (phases.isNotEmpty ? phases.first : 1);
    _selectedPlanId = widget.controller.subscriptionPlans.first.id;

    _phoneFocusNode.addListener(_onPhoneFocusChange);
  }

  void _onPhoneFocusChange() {
    if (!mounted) return;
    setState(() {
      if (!_phoneFocusNode.hasFocus) {
        _phoneExited = _phoneCtrl.text.trim().isNotEmpty;
      }
    });
  }

  Future<void> _pickContactFromPhone() async {
    try {
      final result = await _contactsChannel
          .invokeMapMethod<String, dynamic>('pickContact');
      if (!mounted || result == null) return;
      final pickedName = (result['name']?.toString() ?? '').trim();
      final rawPhone = (result['phone']?.toString() ?? '').trim();
      final normalizedPhone =
          GeneratorController.normalizeContactPhone(rawPhone);

      setState(() {
        if (pickedName.isNotEmpty) {
          _nameCtrl.text = GeneratorController.toEnglishDigits(pickedName);
        }
        if (normalizedPhone.isNotEmpty || rawPhone.isNotEmpty) {
          _phoneCtrl.text = normalizedPhone.isNotEmpty
              ? normalizedPhone
              : GeneratorController.toEnglishDigits(rawPhone);
          _phoneExited = _phoneCtrl.text.trim().isNotEmpty;
        }
      });
    } on MissingPluginException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ميزة جهات الاتصال متاحة على أجهزة الهاتف (أندرويد وآيفون)'),
          duration: Duration(seconds: 2),
        ),
      );
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تعذر فتح جهات الاتصال'),
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  bool _isValidElevenDigitPhone(String input) {
    final normalized =
        GeneratorController.toEnglishDigits(input.trim()).replaceAll(' ', '');
    return RegExp(r'^\d{11}$').hasMatch(normalized);
  }

  @override
  void dispose() {
    _phoneFocusNode.removeListener(_onPhoneFocusChange);
    _phoneFocusNode.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _ampsCtrl.dispose();
    _breakerCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boards = widget.controller.availableBoards;
    final phases = widget.controller.phasesForBoard(_selectedBoard);
    if (!phases.contains(_selectedPhase)) {
      _selectedPhase = phases.first;
    }
    final parsedAmps = double.tryParse(
          GeneratorController.toEnglishDigits(_ampsCtrl.text.trim()),
        ) ??
        0;
    final parsedBreaker = int.tryParse(
      GeneratorController.toEnglishDigits(_breakerCtrl.text.trim()),
    );
    final activePlan = widget.controller.planById(_selectedPlanId);
    final monthlyPrice =
        parsedAmps > 0 ? (parsedAmps * activePlan.ampPrice).round() : 0;

    final nameEmptyError = _submitAttempted && _nameCtrl.text.trim().isEmpty;
    final phoneRaw = _phoneCtrl.text.trim();
    final phoneEmptyError = _submitAttempted && phoneRaw.isEmpty;
    final phoneLengthBlurError = _phoneExited &&
        !_phoneFocusNode.hasFocus &&
        phoneRaw.isNotEmpty &&
        !_isValidElevenDigitPhone(phoneRaw);
    final phoneSubmitInvalidError =
        _submitAttempted && phoneRaw.isNotEmpty && !_isValidElevenDigitPhone(phoneRaw);
    final phoneHasError =
        phoneEmptyError || phoneLengthBlurError || phoneSubmitInvalidError;

    final breakerEmptyError =
        _submitAttempted && (parsedBreaker == null || parsedBreaker <= 0);
    final ampsEmptyError = _submitAttempted && parsedAmps <= 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: _SheetHandle()),
            const SizedBox(height: 6),
            Row(
              children: [
                AppBackButton(
                  onTap: () => Navigator.of(context).maybePop(),
                  size: 36,
                  iconSize: 19,
                  showBorder: true,
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Material(
                    color: AppColors.primaryBlue.withValues(alpha: 0.14),
                    shape: StadiumBorder(
                      side: BorderSide(
                        color: AppColors.primaryBlue.withValues(alpha: 0.65),
                        width: 1.2,
                      ),
                    ),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: _pickContactFromPhone,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8.5,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.contacts_rounded,
                              color: AppColors.primaryBlue,
                              size: 18,
                            ),
                            SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                'اضافة من جهات الاتصال',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 1. اسم المشترك (compact 72% width, matching رقم الهاتف below it)
            FractionallySizedBox(
              widthFactor: 0.72,
              alignment: AlignmentDirectional.centerStart,
              child: _DarkInputField(
                controller: _nameCtrl,
                hasError: nameEmptyError,
                showErrorWhenFocused: nameEmptyError,
                label: 'اسم المشترك',
                hint: '',
                icon: Icons.person_outline_rounded,
                onChanged: (_) {
                  if (_submitAttempted) {
                    setState(() {});
                  }
                },
              ),
            ),
            const SizedBox(height: 12),

            // 2. رقم الهاتف (واتساب) (compact 72% width)
            FractionallySizedBox(
              widthFactor: 0.72,
              alignment: AlignmentDirectional.centerStart,
              child: _DarkInputField(
                controller: _phoneCtrl,
                focusNode: _phoneFocusNode,
                hasError: phoneHasError,
                showErrorWhenFocused: phoneEmptyError,
                label: 'رقم الهاتف (واتساب)',
                hint: '0770xxxxxxx',
                icon: Icons.phone_iphone_rounded,
                keyboardType: TextInputType.phone,
                onChanged: (_) {
                  if (_phoneExited || _submitAttempted) {
                    setState(() {});
                  }
                },
              ),
            ),
            const SizedBox(height: 12),

            // 3. رقم القاطع (under رقم الهاتف) + عدد الامبيرات (opposite رقم القاطع)
            Row(
              children: [
                Expanded(
                  child: _DarkInputField(
                    controller: _breakerCtrl,
                    hasError: breakerEmptyError,
                    showErrorWhenFocused: breakerEmptyError,
                    label: 'رقم القاطع',
                    hint: '',
                    icon: Icons.tag_rounded,
                    keyboardType: TextInputType.number,
                    onChanged: (_) {
                      if (_submitAttempted) {
                        setState(() {});
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DarkInputField(
                    controller: _ampsCtrl,
                    hasError: ampsEmptyError,
                    showErrorWhenFocused: ampsEmptyError,
                    label: 'عدد الامبيرات',
                    hint: '',
                    icon: Icons.bolt_rounded,
                    keyboardType: TextInputType.number,
                    onChanged: (val) {
                      final cleaned = GeneratorController.toEnglishDigits(
                        val.trim(),
                      );
                      if (cleaned.isNotEmpty) {
                        widget.controller.lastEnteredAmps = cleaned;
                      }
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 4. رقم البورد + الفيز (dropdowns side-by-side, persisting last selected state)
            Row(
              children: [
                Expanded(
                  child: _DarkDropdownField<int>(
                    label: 'رقم البورد',
                    icon: Icons.dashboard_customize_rounded,
                    value: _selectedBoard,
                    items: boards
                        .map(
                          (b) => DropdownMenuItem<int>(
                            value: b,
                            child: Text('بورد $b'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        widget.controller.lastSelectedBoard = val;
                        setState(() {
                          _selectedBoard = val;
                          final allowed =
                              widget.controller.phasesForBoard(val);
                          if (!allowed.contains(_selectedPhase)) {
                            _selectedPhase = allowed.first;
                            widget.controller.lastSelectedPhase =
                                _selectedPhase;
                          }
                        });
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DarkDropdownField<int>(
                    label: 'الفيز',
                    icon: Icons.electrical_services_rounded,
                    value: _selectedPhase,
                    items: phases
                        .map(
                          (p) => DropdownMenuItem<int>(
                            value: p,
                            child: Text('فيز $p'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        widget.controller.lastSelectedPhase = val;
                        setState(() => _selectedPhase = val);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 5. نوع الاشتراك (same size as رقم البورد & رقم القاطع)
            Row(
              children: [
                Expanded(
                  child: _DarkDropdownField<String>(
                    label: 'نوع الاشتراك',
                    icon: Icons.layers_rounded,
                    value: _selectedPlanId,
                    items: widget.controller.subscriptionPlans
                        .map(
                          (plan) => DropdownMenuItem<String>(
                            value: plan.id,
                            child: Text(
                              plan.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedPlanId = val);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 10),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 14),

            // 6. سعر الاشتراك الشهري
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.primaryBlue.withValues(alpha: 0.4),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.payments_rounded,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'سعر الاشتراك الشهري',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${activePlan.name} (${GeneratorController.formatCurrency(activePlan.ampPrice)} د.ع / أمبير)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${GeneratorController.formatCurrency(monthlyPrice)} د.ع',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () {
                  final name = _nameCtrl.text.trim();
                  final phone = _phoneCtrl.text.trim();
                  final amps = double.tryParse(
                    GeneratorController.toEnglishDigits(_ampsCtrl.text.trim()),
                  );
                  final breakerNum = int.tryParse(
                    GeneratorController.toEnglishDigits(
                      _breakerCtrl.text.trim(),
                    ),
                  );

                  final hasInvalidFields = name.isEmpty ||
                      phone.isEmpty ||
                      !_isValidElevenDigitPhone(phone) ||
                      breakerNum == null ||
                      breakerNum <= 0 ||
                      amps == null ||
                      amps <= 0;

                  if (hasInvalidFields) {
                    if (phone.isNotEmpty && !_isValidElevenDigitPhone(phone)) {
                      _phoneFocusNode.unfocus();
                      _phoneExited = true;
                    }
                    setState(() => _submitAttempted = true);
                    return;
                  }

                  widget.controller.addSubscriber(
                    name: name,
                    phone: phone,
                    boardNumber: _selectedBoard,
                    phase: _selectedPhase,
                    breakerNumber: breakerNum,
                    amps: amps,
                    planId: _selectedPlanId,
                  );
                  Navigator.pop(context);
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'حفظ المشترك',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DarkDropdownField<T> extends StatelessWidget {
  final String label;
  final IconData icon;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  const _DarkDropdownField({
    required this.label,
    required this.icon,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 48,
          child: DropdownButtonFormField<T>(
            initialValue: value,
            isExpanded: true,
            dropdownColor: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(18),
            icon: const Icon(
              Icons.keyboard_arrow_down_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: Icon(icon, color: AppColors.textSecondary, size: 18),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 48,
              ),
              filled: true,
              fillColor: AppColors.scaffoldBg,
              contentPadding: const EdgeInsetsDirectional.fromSTEB(
                14,
                12,
                12,
                12,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(
                  color: Color(0xFF253044),
                  width: 1.15,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: const BorderSide(
                  color: AppColors.primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
            items: items,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _DarkInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;
  final bool hasError;
  final bool showErrorWhenFocused;

  const _DarkInputField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.focusNode,
    this.hasError = false,
    this.showErrorWhenFocused = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: hasError ? AppColors.dangerRed : AppColors.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            scrollPadding: EdgeInsets.zero,
            onChanged: onChanged,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
              prefixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: Icon(
                  icon,
                  color:
                      hasError ? AppColors.dangerRed : AppColors.textSecondary,
                  size: 18,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 40,
                minHeight: 48,
              ),
              suffixIcon: hasError
                  ? const Padding(
                      padding: EdgeInsetsDirectional.only(end: 6),
                      child: Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.dangerRed,
                        size: 18,
                      ),
                    )
                  : null,
              suffixIconConstraints: const BoxConstraints(
                minWidth: 38,
                minHeight: 48,
              ),
              filled: true,
              fillColor: AppColors.scaffoldBg,
              contentPadding: const EdgeInsetsDirectional.fromSTEB(
                14,
                13,
                14,
                13,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: hasError
                      ? AppColors.dangerRed
                      : const Color(0xFF253044),
                  width: hasError ? 1.6 : 1.15,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(999),
                borderSide: BorderSide(
                  color: showErrorWhenFocused
                      ? AppColors.dangerRed
                      : AppColors.primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CatOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CatOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryBlue.withValues(alpha: 0.18)
                : AppColors.scaffoldBg,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: selected ? AppColors.primaryBlue : AppColors.borderSubtle,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color:
                    selected ? AppColors.primaryBlue : AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
