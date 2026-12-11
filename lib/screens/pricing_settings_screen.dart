import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';

enum PricingSectionMode { all, ampereOnly, fuelAndOilOnly }

class PricingSettingsScreen extends StatefulWidget {
  final GeneratorController controller;
  final PricingSectionMode mode;

  const PricingSettingsScreen({
    super.key,
    required this.controller,
    this.mode = PricingSectionMode.all,
  });

  @override
  State<PricingSettingsScreen> createState() => _PricingSettingsScreenState();
}

class _PricingSettingsScreenState extends State<PricingSettingsScreen>
    with WidgetsBindingObserver {
  final Map<String, TextEditingController> _planControllers = {};
  late final TextEditingController _gasLiterCtrl;
  late final TextEditingController _oilLiterCtrl;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    for (final plan in widget.controller.subscriptionPlans) {
      _planControllers[plan.id] = TextEditingController(
        text: '${plan.ampPrice}',
      );
    }
    _gasLiterCtrl = TextEditingController(
      text: widget.controller.dieselLiterPrice > 0
          ? '${widget.controller.dieselLiterPrice}'
          : '',
    );
    _oilLiterCtrl = TextEditingController(
      text: widget.controller.engineOilLiterPrice > 0
          ? '${widget.controller.engineOilLiterPrice}'
          : '',
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final c in _planControllers.values) {
      c.dispose();
    }
    _gasLiterCtrl.dispose();
    _oilLiterCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _showAddSubscriptionTypeDialog() async {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              final name = nameCtrl.text.trim();
              final price = int.tryParse(
                GeneratorController.toEnglishDigits(priceCtrl.text.trim()),
              );
              final isReady = name.isNotEmpty && price != null && price > 0;

              return Dialog(
                backgroundColor: AppColors.surfaceCard,
                surfaceTintColor: Colors.transparent,
                insetPadding: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                  side: const BorderSide(color: AppColors.borderSubtle),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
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
                              'إضافة نوع اشتراك جديد',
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
                      const SizedBox(height: 16),
                      _PricingInputField(
                        controller: nameCtrl,
                        label: 'اسم نوع الاشتراك',
                        hint: 'مثال: اشتراك VIP',
                        icon: Icons.layers_outlined,
                        keyboardType: TextInputType.text,
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 12),
                      _PricingInputField(
                        controller: priceCtrl,
                        label: 'سعر الأمبير (د.ع)',
                        hint: '0',
                        suffixText: 'د.ع',
                        icon: Icons.bolt_rounded,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setDialogState(() {}),
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: isReady
                              ? () {
                                  final newId =
                                      widget.controller.addSubscriptionPlan(
                                    name: name,
                                    ampPrice: price,
                                  );
                                  setState(() {
                                    _planControllers[newId] =
                                        TextEditingController(text: '$price');
                                  });
                                  Navigator.of(ctx).pop();
                                }
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            disabledBackgroundColor: const Color(0xFF1E293B),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: AppColors.textMuted,
                            elevation: 0,
                            shadowColor: Colors.transparent,
                            shape: const StadiumBorder(),
                          ),
                          child: const Text(
                            'اضافة',
                            style: TextStyle(
                              fontSize: 15.5,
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

  void _saveAllPrices() {
    final updatedPlans = <String, int>{};
    for (final plan in widget.controller.subscriptionPlans) {
      final ctrl = _planControllers[plan.id];
      final val = int.tryParse(
        GeneratorController.toEnglishDigits(ctrl?.text.trim() ?? ''),
      );
      updatedPlans[plan.id] =
          (val != null && val > 0) ? val : plan.ampPrice;
    }

    final gasPrice = int.tryParse(
          GeneratorController.toEnglishDigits(_gasLiterCtrl.text.trim()),
        ) ??
        0;
    final oilPrice = int.tryParse(
          GeneratorController.toEnglishDigits(_oilLiterCtrl.text.trim()),
        ) ??
        0;

    widget.controller.updateAllPrices(
      allPlanPrices: updatedPlans,
      gasLiterPrice: gasPrice < 0 ? 0 : gasPrice,
      oilLiterPrice: oilPrice < 0 ? 0 : oilPrice,
    );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final keyboardBottom = view.viewInsets.bottom / view.devicePixelRatio;
    final plans = widget.controller.subscriptionPlans;

    final showAmpere = widget.mode == PricingSectionMode.all ||
        widget.mode == PricingSectionMode.ampereOnly;
    final showFuelOil = widget.mode == PricingSectionMode.all ||
        widget.mode == PricingSectionMode.fuelAndOilOnly;
    final pageTitle = widget.mode == PricingSectionMode.ampereOnly
        ? 'سعر الأمبير'
        : widget.mode == PricingSectionMode.fuelAndOilOnly
            ? 'سعر الكاز وزيت المحرك'
            : 'التسعيرات';

    return EdgeSwipeBack(
      onBack: () => Navigator.of(context).maybePop(),
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: AppColors.scaffoldBg,
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(62),
          child: Container(
            decoration: const BoxDecoration(
              color: AppColors.pureBlack,
              border: Border(
                bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    AppBackButton(
                      onTap: () => Navigator.of(context).maybePop(),
                      size: 38,
                      iconSize: 22,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        pageTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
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
        body: ListView(
          padding: EdgeInsets.fromLTRB(
            14,
            16,
            14,
            keyboardBottom > 0 ? keyboardBottom + 32 : 32,
          ),
          children: [
            if (showAmpere) ...[
              // 1. Subscription Types & Ampere Prices Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.bolt_rounded,
                          color: AppColors.primaryBlue,
                          size: 21,
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'أنواع الاشتراكات وسعر الأمبير',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey('add_subscription_type_btn'),
                          onPressed: _showAddSubscriptionTypeDialog,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('إضافة نوع'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(plans.length, (index) {
                      final plan = plans[index];
                      final ctrl = _planControllers.putIfAbsent(
                        plan.id,
                        () => TextEditingController(text: '${plan.ampPrice}'),
                      );
                      return Padding(
                        padding: EdgeInsets.only(
                          bottom: index == plans.length - 1 ? 0 : 12,
                        ),
                        child: _PricingInputField(
                          controller: ctrl,
                          label: plan.name,
                          hint: '0',
                          suffixText: 'د.ع / أمبير',
                          icon: Icons.payments_outlined,
                          keyboardType: TextInputType.number,
                        ),
                      );
                    }),
                  ],
                ),
              ),
              if (showFuelOil) const SizedBox(height: 14),
            ],

            if (showFuelOil)
              // 2. Fuel & Engine Oil Liter Prices Card
              Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.local_gas_station_rounded,
                        color: AppColors.warningAmber,
                        size: 21,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'أسعار اللتر (الغاز وزيت المحرك)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _PricingInputField(
                    controller: _gasLiterCtrl,
                    label: 'سعر لتر الكاز',
                    hint: '0',
                    suffixText: 'د.ع',
                    icon: Icons.local_gas_station_rounded,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 14),
                  _PricingInputField(
                    controller: _oilLiterCtrl,
                    label: 'سعر لتر زيت المحرك',
                    hint: '0',
                    suffixText: 'د.ع',
                    icon: Icons.oil_barrel_rounded,
                    keyboardType: TextInputType.number,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                key: const ValueKey('save_all_prices_btn'),
                onPressed: _saveAllPrices,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shadowColor: Colors.transparent,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'حفظ',
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.w800,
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

class _PricingInputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final String? suffixText;
  final IconData icon;
  final TextInputType keyboardType;
  final ValueChanged<String>? onChanged;

  const _PricingInputField({
    required this.controller,
    required this.label,
    required this.hint,
    this.suffixText,
    required this.icon,
    required this.keyboardType,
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
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            onChanged: onChanged,
            scrollPadding: EdgeInsets.zero,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
            cursorColor: AppColors.primaryBlue,
            decoration: InputDecoration(
              isDense: true,
              hintText: hint,
              hintStyle: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 13,
              ),
              suffixText: suffixText,
              suffixStyle: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              prefixIcon: Icon(icon, color: AppColors.primaryBlue, size: 19),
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
