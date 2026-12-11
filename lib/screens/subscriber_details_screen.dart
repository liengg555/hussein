import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';

class SubscriberDetailsScreen extends StatelessWidget {
  final String subscriberId;
  final GeneratorController controller;

  const SubscriberDetailsScreen({
    super.key,
    required this.subscriberId,
    required this.controller,
  });

  static const Color _whatsAppGreen = Color(0xFF1FAF5B);
  static const Color _labelWhiteTranslucent = Color(0x9EFFFFFF); // ~62% white

  /// Parses '6/12/2026' or '2026/12/6' into (day, month, year).
  static (String, String, String)? _parseDayMonthYear(String raw) {
    final cleaned = raw.trim();
    final parts = cleaned.split(RegExp(r'[/-]'));
    if (parts.length != 3) return null;
    final p0 = parts[0].trim();
    final p1 = parts[1].trim();
    final p2 = parts[2].trim();
    if (p0.isEmpty || p1.isEmpty || p2.isEmpty) return null;
    if (p0.length == 4) {
      return (p2, p1, p0);
    }
    return (p0, p1, p2);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final subscriber = controller.subscriberById(subscriberId);
        if (subscriber == null) {
          return Scaffold(
            backgroundColor: AppColors.scaffoldBg,
            appBar: AppBar(
              backgroundColor: AppColors.pureBlack,
              title: const Text('معلومات المشترك'),
            ),
            body: const Center(
              child: Text(
                'لم يتم العثور على المشترك',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
            ),
          );
        }

        final unpaidDebts =
            subscriber.debts.where((d) => !d.isPaid).toList();
        final paidDebts =
            subscriber.debts.where((d) => d.isPaid).toList();
        final orderedDebts = [...unpaidDebts, ...paidDebts];
        final parsedDate = _parseDayMonthYear(subscriber.subscriptionDate);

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
                    bottom: BorderSide(
                      color: AppColors.borderSubtle,
                      width: 1,
                    ),
                  ),
                ),
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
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
                            'معلومات المشترك',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                        _HeaderActionButton(
                          icon: Icons.qr_code_rounded,
                          tooltip: 'رمز QR للمشترك',
                          onTap: () => _showQrDialog(context, subscriber),
                        ),
                        const SizedBox(width: 6),
                        _HeaderActionButton(
                          icon: Icons.edit_rounded,
                          tooltip: 'تعديل معلومات المشترك',
                          onTap: () =>
                              _showEditSubscriberSheet(context, subscriber),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            body: ListView(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
              children: [
                // 1. Main Subscriber Details Card (matching app surfaceCard + borderSubtle)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceCard,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _SubscriberInfoRow(
                        icon: Icons.person_rounded,
                        label: 'اسم المشترك',
                        value: subscriber.name,
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.dashboard_customize_rounded,
                        label: 'رقم البورد',
                        value: '${subscriber.boardNumber}',
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.electrical_services_rounded,
                        label: 'الفيز',
                        value: '${subscriber.phase}',
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.tag_rounded,
                        label: 'رقم الجوزة',
                        value: '${subscriber.breakerNumber}',
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.bolt_rounded,
                        label: 'عدد الامبيرات',
                        value: GeneratorController.formatAmps(subscriber.amps),
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.layers_rounded,
                        label: 'الاشتراك',
                        value: subscriber.subscriptionLabel,
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.verified_rounded,
                        label: 'حالة الاشتراك',
                        value: subscriber.isActive ? 'مفعل' : 'متوقف',
                        valueColor: subscriber.isActive
                            ? AppColors.successGreen
                            : AppColors.dangerRed,
                      ),
                      const _SubtleRowDivider(),
                      _SubscriberInfoRow(
                        icon: Icons.calendar_today_rounded,
                        label: 'تاريخ الاشتراك',
                        customValueWidget: parsedDate != null
                            ? _RtlDateDisplay(
                                day: parsedDate.$1,
                                month: parsedDate.$2,
                                year: parsedDate.$3,
                              )
                            : null,
                        value: subscriber.subscriptionDate,
                      ),
                      const SizedBox(height: 18),

                      // WhatsApp Action Button
                      Material(
                        color: _whatsAppGreen,
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () =>
                              _showWhatsAppSheet(context, subscriber),
                          child: Container(
                            height: 50,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 18),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _WhatsAppBadgeIcon(),
                                SizedBox(width: 12),
                                Flexible(
                                  child: Text(
                                    'ارسال رسالة على الوتساب',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 2. Dues Header Row (سجل المستحقات + اضافة دين)
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.receipt_long_rounded,
                        color: AppColors.primaryBlue,
                        size: 19,
                      ),
                    ),
                    const SizedBox(width: 9),
                    const Expanded(
                      child: Text(
                        'سجل المستحقات',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: AppColors.surfaceCard,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: AppColors.primaryBlue.withValues(alpha: 0.7),
                          width: 1.3,
                        ),
                      ),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => _showAddDebtSheet(context, subscriber),
                        child: const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.add_rounded,
                                color: AppColors.primaryBlue,
                                size: 18,
                              ),
                              SizedBox(width: 4),
                              Text(
                                'اضافة دين',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 13),

                // 3. Dues / Debts Records
                if (orderedDebts.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 26,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: const Center(
                      child: Text(
                        'لا توجد مستحقات مسجلة حالياً',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                else
                  ...orderedDebts.map(
                    (debt) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _DebtRecordCard(
                        debt: debt,
                        onSettleTap: () =>
                            _showSettleDebtDialog(context, subscriber, debt),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAddDebtSheet(BuildContext context, Subscriber subscriber) {
    final now = DateTime.now();
    final amountCtrl = TextEditingController(
      text: '${subscriber.monthlyAmount}',
    );
    final dateCtrl = TextEditingController(
      text: '${now.month}/${now.year}',
    );
    final noteCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 10,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
            ),
            child: SingleChildScrollView(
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
                        'اضافة دين جديد للمشترك',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _SheetField(
                    controller: amountCtrl,
                    label: 'المبلغ المستحق (د.ع)',
                    hint: '50000',
                    icon: Icons.payments_outlined,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 12),
                  _SheetField(
                    controller: dateCtrl,
                    label: 'الشهر / التاريخ',
                    hint: '12/2026',
                    icon: Icons.calendar_today_rounded,
                  ),
                  const SizedBox(height: 12),
                  _SheetField(
                    controller: noteCtrl,
                    label: 'ملاحظة (اختياري)',
                    hint: 'مثال: مستحقات شهر 12',
                    icon: Icons.notes_rounded,
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: () {
                        final rawAmount = GeneratorController.toEnglishDigits(
                          amountCtrl.text.trim(),
                        ).replaceAll(',', '');
                        final amount = int.tryParse(rawAmount) ?? 0;
                        if (amount <= 0) return;
                        final dateLabel = dateCtrl.text.trim().isEmpty
                            ? '${now.month}/${now.year}'
                            : dateCtrl.text.trim();
                        controller.addSubscriberDebt(
                          subscriberId: subscriber.id,
                          amount: amount,
                          dateLabel: dateLabel,
                          note: noteCtrl.text.trim(),
                        );
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'تمت إضافة دين بقيمة ${GeneratorController.formatCurrency(amount)} د.ع.',
                            ),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: const StadiumBorder(),
                      ),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'حفظ الدين',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showSettleDebtDialog(
    BuildContext context,
    Subscriber subscriber,
    SubscriberDebt debt,
  ) {
    final amountCtrl = TextEditingController(text: '${debt.amount}');

    showDialog(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: AlertDialog(
            backgroundColor: AppColors.surfaceCard,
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
                    'تسديد المستحق',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'المستحق الكلي لشهر ${debt.dateLabel}: ${GeneratorController.formatCurrency(debt.amount)} د.ع.',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 14),
                _SheetField(
                  controller: amountCtrl,
                  label: 'المبلغ المسدد (د.ع)',
                  hint: '${debt.amount}',
                  icon: Icons.payments_rounded,
                  keyboardType: TextInputType.number,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () {
                  final raw = GeneratorController.toEnglishDigits(
                    amountCtrl.text.trim(),
                  ).replaceAll(',', '');
                  final paid = int.tryParse(raw) ?? debt.amount;
                  if (paid <= 0) return;
                  controller.settleSubscriberDebt(
                    subscriberId: subscriber.id,
                    debtId: debt.id,
                    paidAmount: paid,
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم تسديد ${GeneratorController.formatCurrency(paid)} د.ع. بنجاح',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.successGreen,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'تأكيد التسديد',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showWhatsAppSheet(BuildContext context, Subscriber subscriber) {
    final due = subscriber.dueAmount;
    final defaultMsg = due > 0
        ? 'مرحباً ${subscriber.name}، نود تذكيركم بمستحقات اشتراك المولدة (رقم البورد ${subscriber.boardNumber} - فيز ${subscriber.phase} - جوزة ${subscriber.breakerNumber}) البالغة ${GeneratorController.formatCurrency(due)} د.ع. مع التقدير.'
        : 'مرحباً ${subscriber.name}، شكراً لتسديدكم اشتراك المولدة (رقم البورد ${subscriber.boardNumber} - فيز ${subscriber.phase} - جوزة ${subscriber.breakerNumber} • ${GeneratorController.formatAmps(subscriber.amps)} أمبير).';
    final msgCtrl = TextEditingController(text: defaultMsg);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 10,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'إرسال رسالة واتساب',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${subscriber.name} • ${subscriber.phone}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: msgCtrl,
                  maxLines: 4,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.45,
                  ),
                  decoration: InputDecoration(
                    filled: true,
                    fillColor: AppColors.scaffoldBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.borderSubtle),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide:
                          const BorderSide(color: AppColors.borderSubtle),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(
                        color: _whatsAppGreen,
                        width: 1.4,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: msgCtrl.text));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'تم تجهيز ونسخ رسالة الوتساب إلى الرقم ${subscriber.phone}',
                          ),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _whatsAppGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.send_rounded, size: 19),
                    label: const Text(
                      'إرسال عبر الوتساب',
                      style: TextStyle(
                        fontSize: 15,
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
    );
  }

  void _showQrDialog(BuildContext context, Subscriber subscriber) {
    showDialog(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: AlertDialog(
            backgroundColor: AppColors.surfaceCard,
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
                    'بطاقة رمز المشترك',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.qr_code_2_rounded,
                    color: Colors.black,
                    size: 150,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  subscriber.name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الكود: ${subscriber.meterCode} • رقم البورد ${subscriber.boardNumber} • فيز ${subscriber.phase} • جوزة ${subscriber.breakerNumber}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('إغلاق'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showEditSubscriberSheet(BuildContext context, Subscriber subscriber) {
    final parsed = _parseDayMonthYear(subscriber.subscriptionDate);
    final nameCtrl = TextEditingController(text: subscriber.name);
    final phoneCtrl = TextEditingController(text: subscriber.phone);
    final boardCtrl = TextEditingController(text: '${subscriber.boardNumber}');
    final breakerCtrl =
        TextEditingController(text: '${subscriber.breakerNumber}');
    final ampsCtrl = TextEditingController(
      text: GeneratorController.formatAmps(subscriber.amps),
    );
    final dayCtrl = TextEditingController(text: parsed?.$1 ?? '6');
    final monthCtrl = TextEditingController(text: parsed?.$2 ?? '12');
    final yearCtrl = TextEditingController(text: parsed?.$3 ?? '2026');
    String selectedPlanId = controller.planById(subscriber.planId).id;
    int selectedPhase = subscriber.phase;
    bool isActive = subscriber.isActive;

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
                  left: 18,
                  right: 18,
                  top: 8,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
                ),
                child: SingleChildScrollView(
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
                      Row(
                        children: [
                          AppBackButton(
                            onTap: () => Navigator.of(ctx).maybePop(),
                            size: 34,
                            iconSize: 19,
                            showBorder: true,
                          ),
                          const SizedBox(width: 10),
                          const Icon(
                            Icons.edit_rounded,
                            color: AppColors.primaryBlue,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text(
                              'تعديل معلومات المشترك',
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
                      _SheetField(
                        controller: nameCtrl,
                        label: 'اسم المشترك',
                        hint: 'مشترك تجريبي',
                        icon: Icons.person_outline_rounded,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: _SheetField(
                              controller: phoneCtrl,
                              label: 'رقم الهاتف',
                              hint: '0770xxxxxxx',
                              icon: Icons.phone_iphone_rounded,
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: _SheetField(
                              controller: ampsCtrl,
                              label: 'عدد الامبيرات',
                              hint: '5',
                              icon: Icons.bolt_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _SheetField(
                              controller: boardCtrl,
                              label: 'رقم البورد',
                              hint: '1',
                              icon: Icons.dashboard_customize_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _SheetField(
                              controller: breakerCtrl,
                              label: 'رقم الجوزة',
                              hint: '1',
                              icon: Icons.tag_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'الفيز',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [1, 2, 3].map((phaseNum) {
                          final active = selectedPhase == phaseNum;
                          return Expanded(
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: InkWell(
                                onTap: () => setModalState(
                                  () => selectedPhase = phaseNum,
                                ),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? AppColors.primaryBlue
                                            .withValues(alpha: 0.2)
                                        : AppColors.scaffoldBg,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: active
                                          ? AppColors.primaryBlue
                                          : AppColors.borderSubtle,
                                    ),
                                  ),
                                  child: Center(
                                    child: Text(
                                      'فيز $phaseNum',
                                      style: TextStyle(
                                        color: active
                                            ? AppColors.primaryBlue
                                            : AppColors.textSecondary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'تاريخ الاشتراك (اليوم / الشهر / السنة)',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _SheetField(
                              controller: dayCtrl,
                              label: 'اليوم',
                              hint: '6',
                              icon: Icons.today_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SheetField(
                              controller: monthCtrl,
                              label: 'الشهر',
                              hint: '12',
                              icon: Icons.date_range_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            flex: 2,
                            child: _SheetField(
                              controller: yearCtrl,
                              label: 'السنة',
                              hint: '2026',
                              icon: Icons.calendar_today_rounded,
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'نوع الاشتراك',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      DropdownButtonFormField<String>(
                        initialValue: selectedPlanId,
                        isExpanded: true,
                        dropdownColor: AppColors.surfaceElevated,
                        borderRadius: BorderRadius.circular(18),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: AppColors.textSecondary,
                        ),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.layers_rounded,
                            color: AppColors.textSecondary,
                            size: 19,
                          ),
                          filled: true,
                          fillColor: AppColors.scaffoldBg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide:
                                const BorderSide(color: AppColors.borderSubtle),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: const BorderSide(
                              color: AppColors.primaryBlue,
                              width: 1.4,
                            ),
                          ),
                        ),
                        items: controller.subscriptionPlans
                            .map(
                              (plan) => DropdownMenuItem<String>(
                                value: plan.id,
                                child: Text(plan.name),
                              ),
                            )
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => selectedPlanId = val);
                          }
                        },
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'حالة الاشتراك',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          ChoiceChip(
                            label: const Text('مفعل'),
                            selected: isActive,
                            selectedColor: AppColors.successGreen
                                .withValues(alpha: 0.22),
                            onSelected: (_) =>
                                setModalState(() => isActive = true),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('متوقف'),
                            selected: !isActive,
                            selectedColor:
                                AppColors.dangerRed.withValues(alpha: 0.22),
                            onSelected: (_) =>
                                setModalState(() => isActive = false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () {
                            final name = nameCtrl.text.trim();
                            if (name.isEmpty) return;
                            final amps = double.tryParse(
                                  GeneratorController.toEnglishDigits(
                                    ampsCtrl.text.trim(),
                                  ),
                                ) ??
                                subscriber.amps;
                            final boardNum = int.tryParse(
                                  GeneratorController.toEnglishDigits(
                                    boardCtrl.text.trim(),
                                  ),
                                ) ??
                                subscriber.boardNumber;
                            final breakerNum = int.tryParse(
                                  GeneratorController.toEnglishDigits(
                                    breakerCtrl.text.trim(),
                                  ),
                                ) ??
                                subscriber.breakerNumber;
                            final d = GeneratorController.toEnglishDigits(
                              dayCtrl.text.trim(),
                            );
                            final m = GeneratorController.toEnglishDigits(
                              monthCtrl.text.trim(),
                            );
                            final y = GeneratorController.toEnglishDigits(
                              yearCtrl.text.trim(),
                            );
                            final formattedDate =
                                (d.isNotEmpty && m.isNotEmpty && y.isNotEmpty)
                                    ? '$d/$m/$y'
                                    : subscriber.subscriptionDate;
                            final chosenPlan =
                                controller.planById(selectedPlanId);
                            controller.updateSubscriberInfo(
                              id: subscriber.id,
                              name: name,
                              phone: phoneCtrl.text.trim().isEmpty
                                  ? subscriber.phone
                                  : phoneCtrl.text.trim(),
                              boardNumber: boardNum,
                              phase: selectedPhase,
                              breakerNumber: breakerNum,
                              amps: amps,
                              type: chosenPlan.type,
                              planId: chosenPlan.id,
                              isActive: isActive,
                              subscriptionDate: formattedDate,
                            );
                            Navigator.pop(ctx);
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.primaryBlue,
                            foregroundColor: Colors.white,
                            shape: const StadiumBorder(),
                          ),
                          icon: const Icon(Icons.check_rounded),
                          label: const Text(
                            'حفظ التعديلات',
                            style: TextStyle(
                              fontSize: 15,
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
}

class _HeaderActionButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderActionButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0xFF0D1117),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.borderSubtle,
                width: 1.1,
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 21,
            ),
          ),
        ),
      ),
    );
  }
}

class _SubtleRowDivider extends StatelessWidget {
  const _SubtleRowDivider();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9.5),
      child: Divider(
        height: 1,
        thickness: 0.8,
        color: AppColors.borderSubtle.withValues(alpha: 0.7),
      ),
    );
  }
}

class _SubscriberInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;
  final Widget? customValueWidget;

  const _SubscriberInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
    this.customValueWidget,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: AppColors.primaryBlue.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.25),
              width: 1,
            ),
          ),
          child: Icon(
            icon,
            color: AppColors.primaryBlue,
            size: 19,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$label:',
          style: const TextStyle(
            color: SubscriberDetailsScreen._labelWhiteTranslucent,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: customValueWidget != null
                ? FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: customValueWidget,
                  )
                : Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: valueColor ?? Colors.white,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

/// Renders Day -> Month -> Year strictly in RTL reading order (Right to Left: Day / Month / Year)
/// in pure bright white so Arabic readers read Day first, then Month, then Year.
class _RtlDateDisplay extends StatelessWidget {
  final String day;
  final String month;
  final String year;

  const _RtlDateDisplay({
    required this.day,
    required this.month,
    required this.year,
  });

  @override
  Widget build(BuildContext context) {
    const numStyle = TextStyle(
      color: Colors.white,
      fontSize: 15.5,
      fontWeight: FontWeight.w800,
      fontFeatures: [FontFeature.tabularFigures()],
    );
    const sepStyle = TextStyle(
      color: SubscriberDetailsScreen._labelWhiteTranslucent,
      fontSize: 14.5,
      fontWeight: FontWeight.w700,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(day, style: numStyle),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.5),
            child: Text('/', style: sepStyle),
          ),
          Text(month, style: numStyle),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2.5),
            child: Text('/', style: sepStyle),
          ),
          Text(year, style: numStyle),
        ],
      ),
    );
  }
}

class _DebtRecordCard extends StatelessWidget {
  final SubscriberDebt debt;
  final VoidCallback onSettleTap;

  const _DebtRecordCard({
    required this.debt,
    required this.onSettleTap,
  });

  @override
  Widget build(BuildContext context) {
    final isPaid = debt.isPaid;
    final accentColor = isPaid ? AppColors.successGreen : AppColors.dangerRed;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.3),
              ),
            ),
            child: Icon(
              isPaid
                  ? Icons.check_circle_outline_rounded
                  : Icons.access_time_rounded,
              color: accentColor,
              size: 27,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${GeneratorController.formatCurrency(debt.amount)} د.ع.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  debt.note.isNotEmpty
                      ? '${debt.dateLabel} • ${debt.note}'
                      : debt.dateLabel,
                  style: const TextStyle(
                    color: SubscriberDetailsScreen._labelWhiteTranslucent,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (!isPaid)
            Material(
              color: AppColors.primaryBlue,
              borderRadius: BorderRadius.circular(13),
              child: InkWell(
                borderRadius: BorderRadius.circular(13),
                onTap: onSettleTap,
                child: Container(
                  constraints: const BoxConstraints(
                    minWidth: 84,
                    minHeight: 42,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  alignment: Alignment.center,
                  child: const Text(
                    'تسديد',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            )
          else
            Container(
              constraints: const BoxConstraints(minWidth: 84, minHeight: 42),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
              decoration: BoxDecoration(
                color: AppColors.successGreen.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: AppColors.successGreen.withValues(alpha: 0.4),
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'مسدد',
                style: TextStyle(
                  color: AppColors.successGreen,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _WhatsAppBadgeIcon extends StatelessWidget {
  const _WhatsAppBadgeIcon();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      height: 30,
      child: CustomPaint(
        painter: _WhatsAppBubblePainter(),
        child: const Center(
          child: Icon(
            Icons.phone_in_talk_rounded,
            color: Colors.white,
            size: 15,
          ),
        ),
      ),
    );
  }
}

class _WhatsAppBubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 2.2;
    canvas.drawCircle(center, radius, paint);

    final tailPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final tailPath = Path()
      ..moveTo(size.width * 0.22, size.height * 0.75)
      ..lineTo(size.width * 0.10, size.height * 0.92)
      ..lineTo(size.width * 0.34, size.height * 0.85)
      ..close();
    canvas.drawPath(tailPath, tailPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _SheetField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData icon;
  final TextInputType keyboardType;

  const _SheetField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.icon,
    this.keyboardType = TextInputType.text,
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
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(
              color: AppColors.textMuted,
              fontSize: 13,
            ),
            prefixIcon: Icon(icon, color: AppColors.textSecondary, size: 19),
            filled: true,
            fillColor: AppColors.scaffoldBg,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(color: AppColors.borderSubtle),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18),
              borderSide: const BorderSide(
                color: AppColors.primaryBlue,
                width: 1.4,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
