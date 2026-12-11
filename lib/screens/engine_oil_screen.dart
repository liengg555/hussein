import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';

/// Connected single-color oil lifespan progress bar:
/// - 0% to 40%: Solid vibrant Green (`Color(0xFF22C55E)`)
/// - 40% to 70%: Solid vivid Yellow (`Color(0xFFFACC15)`)
/// - 70% to 100%: Solid vivid Red (`AppColors.dangerRed`)
class EngineOilProgressBar extends StatelessWidget {
  final double progress;
  final double height;

  const EngineOilProgressBar({
    super.key,
    required this.progress,
    this.height = 12,
  });

  static const Color greenZoneColor = Color(0xFF22C55E);
  static const Color yellowZoneColor = Color(0xFFFACC15);
  static const Color redZoneColor = AppColors.dangerRed;

  static Color activeZoneColor(double ratio) {
    final clamped = ratio.clamp(0.0, 1.0);
    if (clamped > 0.70) return redZoneColor;
    if (clamped > 0.40) return yellowZoneColor;
    return greenZoneColor;
  }

  @override
  Widget build(BuildContext context) {
    final p = progress.clamp(0.0, 1.0);
    final barColor = activeZoneColor(p);
    final isRtl = Directionality.of(context) == TextDirection.rtl;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _SolidOilBarPainter(
          progress: p,
          color: barColor,
          isRtl: isRtl,
        ),
      ),
    );
  }
}

class _SolidOilBarPainter extends CustomPainter {
  final double progress;
  final Color color;
  final bool isRtl;

  const _SolidOilBarPainter({
    required this.progress,
    required this.color,
    required this.isRtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final radius = Radius.circular(size.height / 2);
    final fullRect = Offset.zero & size;
    final trackRRect = RRect.fromRectAndRadius(fullRect, radius);

    // Connected dark background track
    final trackPaint = Paint()
      ..color = const Color(0xFF182232)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(trackRRect, trackPaint);

    if (progress <= 0) return;

    canvas.save();
    canvas.clipRRect(trackRRect);

    final fillWidth = (size.width * progress).clamp(0.0, size.width);
    final fillRect = isRtl
        ? Rect.fromLTWH(size.width - fillWidth, 0, fillWidth, size.height)
        : Rect.fromLTWH(0, 0, fillWidth, size.height);

    // Entire filled bar uses one uniform solid color (all Green, all Yellow, or all Red)
    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(fillRect, radius),
      fillPaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SolidOilBarPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.isRtl != isRtl;
}

class EngineOilScreen extends StatefulWidget {
  final GeneratorController controller;

  const EngineOilScreen({super.key, required this.controller});

  @override
  State<EngineOilScreen> createState() => _EngineOilScreenState();
}

class _EngineOilScreenState extends State<EngineOilScreen>
    with WidgetsBindingObserver {
  final GlobalKey _infoCardKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  late final TextEditingController _litersCtrl;
  late final TextEditingController _lifespanDaysCtrl;
  late final TextEditingController _elapsedDaysCtrl;

  final FocusNode _litersFocus = FocusNode();
  final FocusNode _lifespanFocus = FocusNode();
  final FocusNode _elapsedFocus = FocusNode();

  late int _selectedLiterPrice;
  bool _hasChanges = false;
  double _lastKeyboardInset = 0;

  bool get _isAnyInputFocused =>
      _litersFocus.hasFocus ||
      _lifespanFocus.hasFocus ||
      _elapsedFocus.hasFocus;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _litersCtrl = TextEditingController(
      text: widget.controller.engineOilLiters > 0
          ? GeneratorController.formatAmps(widget.controller.engineOilLiters)
          : '',
    );
    _lifespanDaysCtrl = TextEditingController(
      text: widget.controller.oilLifespanDays > 0
          ? '${widget.controller.oilLifespanDays}'
          : '',
    );
    _elapsedDaysCtrl = TextEditingController(
      text: widget.controller.oilLifespanDays > 0
          ? '${widget.controller.oilElapsedDays}'
          : '0',
    );
    _selectedLiterPrice = widget.controller.engineOilLiterPrice;

    _litersFocus.addListener(_onInputFocusChanged);
    _lifespanFocus.addListener(_onInputFocusChanged);
    _elapsedFocus.addListener(_onInputFocusChanged);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _litersFocus.removeListener(_onInputFocusChanged);
    _lifespanFocus.removeListener(_onInputFocusChanged);
    _elapsedFocus.removeListener(_onInputFocusChanged);
    _litersFocus.dispose();
    _lifespanFocus.dispose();
    _elapsedFocus.dispose();
    _scrollController.dispose();
    _litersCtrl.dispose();
    _lifespanDaysCtrl.dispose();
    _elapsedDaysCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final view = View.of(context);
    final kb = view.viewInsets.bottom / view.devicePixelRatio;
    if ((kb - _lastKeyboardInset).abs() > 1) {
      final opened = kb > _lastKeyboardInset && kb > 0;
      _lastKeyboardInset = kb;
      setState(() {});
      if (opened || (_isAnyInputFocused && kb > 0)) {
        _scrollInfoCardToTop();
      }
    }
  }

  void _onInputFocusChanged() {
    if (!mounted) return;
    setState(() {});
    if (_isAnyInputFocused) {
      _scrollInfoCardToTop();
    }
  }

  void _scrollInfoCardToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _infoCardKey.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  double? get _parsedLiters => double.tryParse(
        GeneratorController.toEnglishDigits(_litersCtrl.text.trim()),
      );

  int? get _parsedLifespanDays => int.tryParse(
        GeneratorController.toEnglishDigits(_lifespanDaysCtrl.text.trim()),
      );

  int get _parsedElapsedDays {
    final raw = _elapsedDaysCtrl.text.trim();
    if (raw.isEmpty) return 0;
    final val = int.tryParse(GeneratorController.toEnglishDigits(raw));
    return (val == null || val < 0) ? 0 : val;
  }

  bool get _canSave =>
      (_parsedLiters != null && _parsedLiters! > 0) &&
      (_parsedLifespanDays != null && _parsedLifespanDays! > 0);

  void _onFieldEdited() {
    final wasEdited = _hasChanges;
    setState(() => _hasChanges = true);
    if (!wasEdited && _isAnyInputFocused) {
      _scrollInfoCardToTop();
    }
  }

  Future<void> _showCustomLiterPriceDialog() async {
    final priceCtrl = TextEditingController();
    final customPrice = await showDialog<int>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              final parsed = int.tryParse(
                GeneratorController.toEnglishDigits(priceCtrl.text.trim())
                    .replaceAll(',', ''),
              );
              final isReady = parsed != null && parsed > 0;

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
                              'تخصيص سعر لتر الزيت',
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
                      SizedBox(
                        height: 48,
                        child: TextField(
                          controller: priceCtrl,
                          autofocus: true,
                          keyboardType: TextInputType.number,
                          scrollPadding: EdgeInsets.zero,
                          onChanged: (_) => setDialogState(() {}),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                          cursorColor: AppColors.primaryBlue,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: 'أدخل سعر اللتر (د.ع)',
                            hintStyle: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                            suffixText: 'د.ع',
                            suffixStyle: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                            prefixIcon: const Icon(
                              Icons.payments_outlined,
                              color: AppColors.primaryBlue,
                              size: 19,
                            ),
                            filled: true,
                            fillColor: AppColors.scaffoldBg,
                            contentPadding:
                                const EdgeInsetsDirectional.fromSTEB(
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
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 46,
                        child: FilledButton(
                          onPressed: isReady
                              ? () => Navigator.of(ctx).pop(parsed)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            disabledBackgroundColor: const Color(0xFF1E293B),
                            foregroundColor: Colors.white,
                            disabledForegroundColor: AppColors.textMuted,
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

    if (customPrice != null && customPrice > 0) {
      widget.controller.registerOilLiterPrice(customPrice);
      setState(() {
        _selectedLiterPrice = customPrice;
        _hasChanges = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final view = View.of(context);
    final keyboardBottom = view.viewInsets.bottom / view.devicePixelRatio;
    final viewportHeight = MediaQuery.sizeOf(context).height - 62;
    final elevateForKeyboard = keyboardBottom > 0 || _isAnyInputFocused;
    final minElevatePad = (viewportHeight - 320.0).clamp(380.0, 700.0);
    final bottomListPadding = elevateForKeyboard
        ? (keyboardBottom + 120.0 > minElevatePad
            ? keyboardBottom + 120.0
            : minElevatePad)
        : 30.0;

    final previewLiters = _parsedLiters ?? widget.controller.engineOilLiters;
    final previewLifespan =
        (_parsedLifespanDays != null && _parsedLifespanDays! > 0)
            ? _parsedLifespanDays!
            : widget.controller.oilLifespanDays;
    final previewElapsed = previewLifespan > 0 ? _parsedElapsedDays : 0;
    final previewRatio = previewLifespan <= 0
        ? 0.0
        : (previewElapsed / previewLifespan).clamp(0.0, 1.0);
    final previewPercent = (previewRatio * 100).round();
    final activeColor = EngineOilProgressBar.activeZoneColor(previewRatio);

    final effectiveLiters = previewLiters < 0 ? 0.0 : previewLiters;
    final oilChangeAmount = (effectiveLiters * _selectedLiterPrice).round();
    final hasConfiguredOil = widget.controller.oilLifespanDays > 0 ||
        widget.controller.engineOilLiters > 0;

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
                    const Expanded(
                      child: Text(
                        'زيت المحرك',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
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
          controller: _scrollController,
          padding: EdgeInsets.fromLTRB(14, 16, 14, bottomListPadding),
          children: [
            // Live Progress Bar & Oil Replacement Card
            Container(
              padding: const EdgeInsets.all(16),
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
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: activeColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.oil_barrel_rounded,
                          color: activeColor,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'عداد استهلاك زيت المحرك',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              effectiveLiters > 0
                                  ? 'سعة المحرك: ${GeneratorController.formatAmps(effectiveLiters)} لتر زيت'
                                  : 'أدخل كمية اللترات وعدد الأيام أدناه',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$previewPercent%',
                        style: TextStyle(
                          color: activeColor,
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  EngineOilProgressBar(
                    progress: previewRatio,
                    height: 14,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$previewElapsed / $previewLifespan يوم',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          previewLifespan <= 0
                              ? '0%'
                              : previewElapsed >= previewLifespan
                                  ? 'حان موعد تبديل الزيت!'
                                  : 'متبقي ${(previewLifespan - previewElapsed).clamp(0, previewLifespan)} يوم',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: previewLifespan > 0 &&
                                    previewElapsed >= previewLifespan
                                ? AppColors.dangerRed
                                : AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (hasConfiguredOil) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 44,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          widget.controller.resetEngineOilCycle();
                          setState(() => _elapsedDaysCtrl.text = '0');
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'تم تبديل الزيت وإضافته إلى قسم زيت المحرك في الموارد',
                              ),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: EngineOilProgressBar.greenZoneColor,
                          side: BorderSide(
                            color: EngineOilProgressBar.greenZoneColor
                                .withValues(alpha: 0.55),
                          ),
                          shape: const StadiumBorder(),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: const Text(
                          'تم تبديل الزيت',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Information Card: No pencil icon, directly editable, rises to top of page on keyboard open, Save button appears on edit
            Container(
              key: _infoCardKey,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _hasChanges
                      ? AppColors.primaryBlue.withValues(alpha: 0.45)
                      : AppColors.borderSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'معلومات زيت المحرك',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 14),

                  _OilRoundedInput(
                    controller: _litersCtrl,
                    focusNode: _litersFocus,
                    label: 'كم لتر زيت يأخذ المحرك',
                    hint: '0',
                    suffixText: 'لتر',
                    icon: Icons.water_drop_rounded,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onTap: _scrollInfoCardToTop,
                    onChanged: (_) => _onFieldEdited(),
                  ),
                  const SizedBox(height: 14),

                  // Side-by-side Row: Oil Liter Price Dropdown | Oil Change Amount
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _OilLiterPriceDropdownField(
                          selectedPrice: _selectedLiterPrice,
                          registeredPrices:
                              widget.controller.registeredOilLiterPrices,
                          onPriceSelected: (price) {
                            widget.controller.registerOilLiterPrice(price);
                            setState(() {
                              _selectedLiterPrice = price;
                              _hasChanges = true;
                            });
                          },
                          onCustomRequested: _showCustomLiterPriceDialog,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _OilChangeCostReadoutField(
                          amount: oilChangeAmount,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  _OilRoundedInput(
                    controller: _lifespanDaysCtrl,
                    focusNode: _lifespanFocus,
                    label: 'كم يوم يبقى زيت المحرك ويبدل',
                    hint: '0',
                    suffixText: 'يوم',
                    icon: Icons.calendar_month_rounded,
                    keyboardType: TextInputType.number,
                    onTap: _scrollInfoCardToTop,
                    onChanged: (_) => _onFieldEdited(),
                  ),
                  const SizedBox(height: 14),

                  _OilRoundedInput(
                    controller: _elapsedDaysCtrl,
                    focusNode: _elapsedFocus,
                    label: 'الأيام المنقضية حالياً',
                    hint: '0',
                    suffixText: 'يوم',
                    icon: Icons.timelapse_rounded,
                    keyboardType: TextInputType.number,
                    onTap: _scrollInfoCardToTop,
                    onChanged: (_) => _onFieldEdited(),
                  ),

                  if (_hasChanges) ...[
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: _canSave
                            ? () {
                                widget.controller.configureEngineOil(
                                  liters: _parsedLiters!,
                                  lifespanDays: _parsedLifespanDays!,
                                  elapsedDays: _parsedElapsedDays,
                                  literPrice: _selectedLiterPrice,
                                );
                                FocusScope.of(context).unfocus();
                                setState(() => _hasChanges = false);
                              }
                            : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                          disabledBackgroundColor: const Color(0xFF1E293B),
                          foregroundColor: Colors.white,
                          disabledForegroundColor: AppColors.textMuted,
                          shape: const StadiumBorder(),
                        ),
                        child: const Text(
                          'حفظ',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OilLiterPriceDropdownField extends StatelessWidget {
  static const int _customOptionValue = -1;

  final int selectedPrice;
  final List<int> registeredPrices;
  final ValueChanged<int> onPriceSelected;
  final VoidCallback onCustomRequested;

  const _OilLiterPriceDropdownField({
    required this.selectedPrice,
    required this.registeredPrices,
    required this.onPriceSelected,
    required this.onCustomRequested,
  });

  @override
  Widget build(BuildContext context) {
    final displayPrice =
        '${GeneratorController.formatCurrency(selectedPrice)} د.ع';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'سعر لتر الزيت',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        PopupMenuButton<int>(
          tooltip: 'اختيار سعر لتر الزيت',
          offset: const Offset(0, 50),
          elevation: 10,
          color: AppColors.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          constraints: const BoxConstraints(minWidth: 165, maxWidth: 230),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.borderSubtle, width: 1.1),
          ),
          onSelected: (val) {
            if (val == _customOptionValue) {
              onCustomRequested();
            } else {
              onPriceSelected(val);
            }
          },
          itemBuilder: (_) {
            return [
              ...registeredPrices.map((price) {
                final isSelected = price == selectedPrice;
                return PopupMenuItem<int>(
                  value: price,
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '${GeneratorController.formatCurrency(price)} د.ع',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: isSelected
                                ? AppColors.primaryBlue
                                : AppColors.textPrimary,
                            fontSize: 13.5,
                            fontWeight: isSelected
                                ? FontWeight.w800
                                : FontWeight.w600,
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
              }),
              const PopupMenuItem<int>(
                value: _customOptionValue,
                height: 42,
                padding: EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Icon(
                      Icons.add_circle_outline_rounded,
                      size: 18,
                      color: AppColors.primaryBlue,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'مخصص',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ];
          },
          child: Container(
            key: const ValueKey('oil_liter_price_dropdown'),
            height: 48,
            padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 10, 0),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: const Color(0xFF253044),
                width: 1.15,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.sell_outlined,
                  color: AppColors.primaryBlue,
                  size: 18,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      displayPrice,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _OilChangeCostReadoutField extends StatelessWidget {
  final int amount;

  const _OilChangeCostReadoutField({required this.amount});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'مبلغ تبديل الزيت',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        Container(
          key: const ValueKey('oil_change_total_cost_box'),
          height: 48,
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 0),
          decoration: BoxDecoration(
            color: AppColors.scaffoldBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: const Color(0xFF253044),
              width: 1.15,
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                color: EngineOilProgressBar.greenZoneColor,
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    '${GeneratorController.formatCurrency(amount)} د.ع',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OilRoundedInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final String label;
  final String hint;
  final String suffixText;
  final IconData icon;
  final TextInputType keyboardType;
  final VoidCallback onTap;
  final ValueChanged<String> onChanged;

  const _OilRoundedInput({
    required this.controller,
    required this.focusNode,
    required this.label,
    required this.hint,
    required this.suffixText,
    required this.icon,
    required this.keyboardType,
    required this.onTap,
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
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 7),
        SizedBox(
          height: 48,
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            keyboardType: keyboardType,
            onTap: onTap,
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
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
              prefixIcon: Icon(
                icon,
                color: AppColors.primaryBlue,
                size: 19,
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
