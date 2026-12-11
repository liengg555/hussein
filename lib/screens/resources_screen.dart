import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';

class ResourcesScreen extends StatelessWidget {
  final GeneratorController controller;

  const ResourcesScreen({
    super.key,
    required this.controller,
  });

  /// Centered dialog in the middle of the screen to add a new Resource category.
  /// The 'اضافة' button lights up in blue as soon as the user types a resource name.
  static void showAddNewResourceSectionDialog(
    BuildContext context,
    GeneratorController controller,
  ) {
    final nameCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              final isReady = nameCtrl.text.trim().isNotEmpty;

              return Dialog(
                backgroundColor: AppColors.surfaceCard,
                surfaceTintColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppColors.borderSubtle),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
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
                                'إضافة مورد جديد',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _CapsuleField(
                          controller: nameCtrl,
                          autofocus: true,
                          label: 'اسم المورد',
                          icon: Icons.inventory_2_outlined,
                          onChanged: (_) => setDialogState(() {}),
                        ),
                        const SizedBox(height: 18),
                        _ReactiveActionButton(
                          label: 'اضافة',
                          isActive: isReady,
                          onTap: () {
                            final text = nameCtrl.text.trim();
                            if (text.isEmpty) return;
                            controller.addResourceSection(name: text);
                            Navigator.pop(ctx);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// Centered dialog in the middle of the screen to add an entry inside a resource (e.g. الرواتب, الكاز).
  /// The 'حفظ' button lights up in blue as soon as the required amount (and liters for الكاز) is entered.
  static void showAddEntryDialog(
    BuildContext context,
    GeneratorController controller,
    ResourceSection section,
  ) {
    final amountCtrl = TextEditingController();
    final litersCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog<void>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (context, setDialogState) {
              final parsedCost = int.tryParse(
                GeneratorController.toEnglishDigits(amountCtrl.text.trim())
                    .replaceAll(',', ''),
              );
              final parsedLiters = double.tryParse(
                GeneratorController.toEnglishDigits(litersCtrl.text.trim())
                    .replaceAll(',', ''),
              );

              final isReady = (parsedCost != null && parsedCost > 0) &&
                  (!section.hasLiters ||
                      (parsedLiters != null && parsedLiters > 0));

              return Dialog(
                backgroundColor: AppColors.surfaceCard,
                surfaceTintColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 24,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppColors.borderSubtle),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            AppBackButton(
                              onTap: () => Navigator.of(ctx).maybePop(),
                              size: 34,
                              iconSize: 19,
                              showBorder: true,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'اضافة - ${section.name}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        _CapsuleField(
                          controller: amountCtrl,
                          autofocus: true,
                          label: 'المبلغ (د.ع)',
                          icon: Icons.payments_outlined,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setDialogState(() {}),
                        ),
                        if (section.hasLiters) ...[
                          const SizedBox(height: 12),
                          _CapsuleField(
                            controller: litersCtrl,
                            label: 'عدد اللترات',
                            icon: Icons.local_gas_station_rounded,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setDialogState(() {}),
                          ),
                        ],
                        const SizedBox(height: 12),
                        _CapsuleField(
                          controller: noteCtrl,
                          label: 'ملاحظة (اختياري)',
                          icon: Icons.notes_rounded,
                        ),
                        const SizedBox(height: 18),
                        _ReactiveActionButton(
                          label: 'حفظ',
                          isActive: isReady,
                          onTap: () {
                            if (!isReady) return;
                            controller.addResourceSectionEntry(
                              sectionId: section.id,
                              cost: parsedCost,
                              liters:
                                  section.hasLiters ? (parsedLiters ?? 0) : 0,
                              note: noteCtrl.text,
                            );
                            Navigator.pop(ctx);
                          },
                        ),
                      ],
                    ),
                  ),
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
    final activeId = controller.activeResourceSectionId;
    if (activeId != null) {
      final activeSection = controller.resourceSectionById(activeId);
      if (activeSection != null) {
        return _ResourceSectionEntriesView(
          section: activeSection,
          controller: controller,
        );
      }
    }

    final sections = controller.resourceSections;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
      itemCount: sections.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final section = sections[index];
        final totalCost = controller.totalCostForSection(section.id);

        return _ResourceSectionCard(
          section: section,
          totalCost: totalCost,
          onOpenDetails: () => controller.openResourceSection(section.id),
        );
      },
    );
  }
}

class _ResourceSectionCard extends StatelessWidget {
  static const Color _slateBlue = Color(0xFF263854);

  final ResourceSection section;
  final int totalCost;
  final VoidCallback onOpenDetails;

  const _ResourceSectionCard({
    required this.section,
    required this.totalCost,
    required this.onOpenDetails,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetails,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Upper Row: Circular icon + Title (Right in RTL) | 'التفاصيل' button (Left in RTL)
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: _slateBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      section.icon,
                      color: Colors.white,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      section.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Material(
                    color: _slateBlue,
                    borderRadius: BorderRadius.circular(15),
                    child: InkWell(
                      onTap: onOpenDetails,
                      borderRadius: BorderRadius.circular(15),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 12,
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'التفاصيل',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(
                  height: 1,
                  thickness: 0.9,
                  color: Color(0xFF2D384B),
                ),
              ),

              // Lower Row: 'هذا الشهر' (Right in RTL) | '0 د.ع.' (Left in RTL)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'هذا الشهر',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      '${GeneratorController.formatCurrency(totalCost)} د.ع.',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16.5,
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
    );
  }
}

class _ResourceSectionEntriesView extends StatelessWidget {
  final ResourceSection section;
  final GeneratorController controller;

  const _ResourceSectionEntriesView({
    required this.section,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final records = controller.recordsForSection(section.id);

    if (records.isEmpty) {
      return const SizedBox.expand();
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 96),
      itemCount: records.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = records[index];
        return Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 15,
            vertical: 13,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: Color(0xFF263854),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  section.icon,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${GeneratorController.formatCurrency(item.cost)} د.ع.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                        if (item.quantityLabel.isNotEmpty) item.quantityLabel,
                        if (item.title.isNotEmpty && item.title != section.name)
                          item.title,
                        item.dateLabel,
                      ].join(' • '),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'حذف',
                onPressed: () => controller.deleteResourceExpense(item.id),
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ReactiveActionButton extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _ReactiveActionButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      height: 50,
      decoration: BoxDecoration(
        color: isActive ? AppColors.primaryBlue : const Color(0xFF1A2230),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isActive ? AppColors.primaryBlue : AppColors.borderSubtle,
          width: 1.2,
        ),
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: AppColors.primaryBlue.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: isActive ? onTap : null,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: isActive ? Colors.white : AppColors.textMuted,
                fontSize: 17.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType keyboardType;
  final bool autofocus;
  final ValueChanged<String>? onChanged;

  const _CapsuleField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType = TextInputType.text,
    this.autofocus = false,
    this.onChanged,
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
          child: TextField(
            controller: controller,
            autofocus: autofocus,
            keyboardType: keyboardType,
            scrollPadding: EdgeInsets.zero,
            onChanged: onChanged,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              isDense: true,
              prefixIcon: Padding(
                padding: const EdgeInsetsDirectional.only(start: 4),
                child: Icon(
                  icon,
                  color: AppColors.textSecondary,
                  size: 18,
                ),
              ),
              prefixIconConstraints: const BoxConstraints(
                minWidth: 40,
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
          ),
        ),
      ],
    );
  }
}
