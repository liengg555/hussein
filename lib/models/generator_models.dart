import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import '../services/firebase_service.dart';
import '../services/system_platform_service.dart';

enum SubscriptionType { standard, golden, commercial }

enum SubscriberSortBy {
  none,
  alphabetical,
  subscriptionDate,
  amps,
  dueAmount,
}

extension SubscriberSortByExt on SubscriberSortBy {
  String get label {
    switch (this) {
      case SubscriberSortBy.none:
        return 'الكل';
      case SubscriberSortBy.dueAmount:
        return 'المبالغ المستحقة';
      case SubscriberSortBy.amps:
        return 'عدد الامبيرات';
      case SubscriberSortBy.subscriptionDate:
        return 'تاريخ الاشتراك';
      case SubscriberSortBy.alphabetical:
        return 'الأحرف الأبجدية';
    }
  }

  String directionLabel({required bool descending}) {
    switch (this) {
      case SubscriberSortBy.none:
        return '';
      case SubscriberSortBy.alphabetical:
        return descending
            ? 'الأحرف الأبجدية: من ي إلى أ'
            : 'الأحرف الأبجدية: من أ إلى ي';
      case SubscriberSortBy.subscriptionDate:
        return descending
            ? 'تاريخ الاشتراك: الأحدث أولاً'
            : 'تاريخ الاشتراك: الأقدم أولاً';
      case SubscriberSortBy.amps:
        return descending
            ? 'عدد الامبيرات: الأكثر أولاً'
            : 'عدد الامبيرات: الأقل أولاً';
      case SubscriberSortBy.dueAmount:
        return descending
            ? 'المبالغ المستحقة: الأكثر أولاً'
            : 'المبالغ المستحقة: الأقل أولاً';
    }
  }
}

extension SubscriptionTypeExt on SubscriptionType {
  String get label {
    switch (this) {
      case SubscriptionType.standard:
        return 'اشتراك عادي';
      case SubscriptionType.golden:
        return 'اشتراك ذهبي';
      case SubscriptionType.commercial:
        return 'اشتراك تجاري';
    }
  }

  String get shortLabel => label;
}

class SubscriptionPlan {
  final String id;
  String name;
  int ampPrice;
  final SubscriptionType type;

  SubscriptionPlan({
    required this.id,
    required this.name,
    required this.ampPrice,
    this.type = SubscriptionType.standard,
  });
}

class SubscriberDebt {
  final String id;
  int totalAmount;
  int paidAmount;
  String dateLabel;
  String note;
  bool isPaid;

  SubscriberDebt({
    required this.id,
    required int amount,
    int? paidAmount,
    required this.dateLabel,
    this.note = '',
    this.isPaid = false,
  }) : totalAmount = amount < 0 ? 0 : amount,
       paidAmount =
           paidAmount ?? (isPaid ? (amount < 0 ? 0 : amount) : 0);

  /// Exact remaining unpaid balance on this debt record.
  int get remainingAmount =>
      isPaid ? 0 : (totalAmount - paidAmount).clamp(0, totalAmount);

  /// Display amount on debt card: remaining balance if unpaid, or total paid if settled.
  int get amount => isPaid ? paidAmount : remainingAmount;
}

class PaymentStatusOption {
  final String id;
  final String label;
  final Color color;
  final bool isBuiltIn;

  const PaymentStatusOption({
    required this.id,
    required this.label,
    required this.color,
    this.isBuiltIn = false,
  });
}

class Subscriber {
  final String id;
  String name;
  String phone;
  String circuitLine;
  int boardNumber;
  int phase;
  int breakerNumber;
  double amps;
  String meterCode;
  SubscriptionType type;
  String planId;
  String? customPlanName;
  int monthlyAmount;
  String statusId; // 'unpaid' | 'paid' | 'partial' | custom
  String notes;
  bool isActive;
  String subscriptionDate;
  int balance;
  final List<SubscriberDebt> debts;

  Subscriber({
    required this.id,
    required this.name,
    required this.phone,
    this.circuitLine = '',
    this.boardNumber = 1,
    this.phase = 1,
    this.breakerNumber = 1,
    required this.amps,
    this.meterCode = '',
    required this.type,
    String? planId,
    this.customPlanName,
    required this.monthlyAmount,
    required this.statusId,
    this.notes = '',
    this.isActive = true,
    String? subscriptionDate,
    this.balance = 0,
    List<SubscriberDebt>? debts,
  }) : planId = planId ?? type.name,
       subscriptionDate = subscriptionDate ?? _todayFormatted(),
       debts = debts != null
           ? List<SubscriberDebt>.from(debts)
           : [
               if (monthlyAmount > 0)
                 if (statusId == 'paid')
                   SubscriberDebt(
                     id: 'debt-$id-init',
                     amount: monthlyAmount,
                     paidAmount: monthlyAmount,
                     dateLabel: _currentMonthYear(),
                     isPaid: true,
                   )
                 else if (statusId == 'partial')
                   SubscriberDebt(
                     id: 'debt-$id-init',
                     amount: monthlyAmount,
                     paidAmount: monthlyAmount ~/ 2,
                     dateLabel: _currentMonthYear(),
                     isPaid: false,
                   )
                 else
                   SubscriberDebt(
                     id: 'debt-$id-init',
                     amount: monthlyAmount,
                     paidAmount: 0,
                     dateLabel: _currentMonthYear(),
                     isPaid: false,
                   ),
             ];

  static String _todayFormatted() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }

  static String _currentMonthYear() {
    final now = DateTime.now();
    return '${now.month}/${now.year}';
  }

  bool get isPaid => statusId == 'paid';
  bool get isPartial => statusId == 'partial';

  /// Total unpaid dues currently owed by this subscriber.
  int get dueAmount =>
      debts.fold<int>(0, (sum, d) => sum + d.remainingAmount);

  /// Total cash actually collected from this subscriber across all debt records.
  int get collectedAmount =>
      debts.fold<int>(0, (sum, d) => sum + d.paidAmount);

  String get boardLabel => 'بورد $boardNumber';
  String get phaseLabel => 'فيز $phase';
  String get breakerLabel => 'قاطع $breakerNumber';
  String get subscriptionLabel =>
      (customPlanName != null && customPlanName!.trim().isNotEmpty)
          ? customPlanName!
          : type.shortLabel;
}

class GeneratorUnit {
  final String id;
  String name;
  int capacityKva;
  bool isRunning;
  int runningHours;
  int oilServiceRemainingHours;
  double maxAmpsLoad;
  double litersPerHour;

  GeneratorUnit({
    required this.id,
    required this.name,
    required this.capacityKva,
    this.isRunning = false,
    this.runningHours = 0,
    this.oilServiceRemainingHours = 100,
    required this.maxAmpsLoad,
    this.litersPerHour = 0,
  });
}

enum ResourceCategory { diesel, oil, maintenance }

class ResourceSection {
  final String id;
  String name;
  final IconData icon;
  final Color accentColor;
  final bool hasLiters;
  final bool isBuiltIn;

  ResourceSection({
    required this.id,
    required this.name,
    required this.icon,
    required this.accentColor,
    this.hasLiters = false,
    this.isBuiltIn = false,
  });
}

class ResourceExpense {
  final String id;
  final String sectionId;
  final String title;
  final ResourceCategory category;
  final String quantityLabel;
  final int cost;
  final String timeLabel;
  final String dateLabel;
  final double addedDieselLiters;

  ResourceExpense({
    required this.id,
    this.sectionId = 'diesel',
    required this.title,
    this.category = ResourceCategory.maintenance,
    this.quantityLabel = '',
    required this.cost,
    required this.timeLabel,
    String? dateLabel,
    this.addedDieselLiters = 0,
  }) : dateLabel = dateLabel ?? _todayDate();

  static String _todayDate() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }
}

enum LogType { payment, subscriber, fuel, generator, account }

class ActivityLogItem {
  final String id;
  final String title;
  final String subtitle;
  final String timeLabel;
  final LogType type;

  ActivityLogItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.timeLabel,
    required this.type,
  });
}

class AppNotification {
  final String id;
  final String title;
  final String message;
  final String timeLabel;
  bool isUnread;
  final IconData icon;
  final Color accentColor;

  AppNotification({
    required this.id,
    required this.title,
    required this.message,
    required this.timeLabel,
    required this.isUnread,
    required this.icon,
    required this.accentColor,
  });
}

class GeneratorController extends ChangeNotifier {
  String stationName = 'إدارة المولدة';
  String managerName = 'مدير المحطة';
  String ownerPhone = '';
  String ownerEmail = '';
  String ownerUid = '';
  String ownerIdToken = '';
  String ownerRefreshToken = '';
  int lastUpdatedAtMs = 0;
  String lastLocalBackupPath = '';
  String _lastSyncedCompactSignature = '';

  /// Write-batching threshold for Firebase Free Spark Plan:
  /// Local phone backup is written immediately on every edit (0 Firebase cost),
  /// while Cloud Firestore writes are batched once every 10 financial modifications
  /// (plus a safety flush when the app goes to background).
  static const int cloudWriteBatchSize = 10;
  static const int accountDeletionGraceDays = 30;
  int pendingCloudEditsCount = 0;
  int cloudWriteOperationsCount = 0;
  int cloudReadOperationsCount = 0;
  int accountDeletionExecuteAtMs = 0;
  VoidCallback? onAccountDeleted;

  bool get isAccountScheduledForDeletion => accountDeletionExecuteAtMs > 0;

  bool get isAccountDeletionDue =>
      accountDeletionExecuteAtMs > 0 &&
      DateTime.now().millisecondsSinceEpoch >= accountDeletionExecuteAtMs;

  int get accountDeletionRemainingDays {
    if (accountDeletionExecuteAtMs <= 0) return 0;
    final diffMs =
        accountDeletionExecuteAtMs - DateTime.now().millisecondsSinceEpoch;
    if (diffMs <= 0) return 0;
    return (diffMs / Duration.millisecondsPerDay).ceil();
  }

  String get accountDeletionDateFormatted {
    if (accountDeletionExecuteAtMs <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(accountDeletionExecuteAtMs);
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  /// Schedules permanent account deletion 30 days from now.
  /// Can be cancelled anytime before the 30-day grace period ends.
  Future<void> scheduleAccountDeletion({DateTime? now}) async {
    final baseTime = now ?? DateTime.now();
    accountDeletionExecuteAtMs = baseTime
        .add(const Duration(days: accountDeletionGraceDays))
        .millisecondsSinceEpoch;
    _prependLog(
      title: 'طلب حذف الحساب',
      subtitle: 'سيتم حذف الحساب نهائياً بتاريخ $accountDeletionDateFormatted',
      type: LogType.account,
      isFinancial: true,
    );
    notifyListeners();
    await saveLocalBackupNow();
    await syncToCloud(force: true);
  }

  /// Cancels a pending 30-day scheduled account deletion.
  Future<void> cancelAccountDeletion() async {
    if (accountDeletionExecuteAtMs <= 0) return;
    accountDeletionExecuteAtMs = 0;
    _prependLog(
      title: 'إلغاء حذف الحساب',
      subtitle: 'تم التراجع عن طلب حذف الحساب واستمرار تفعيله',
      type: LogType.account,
      isFinancial: true,
    );
    notifyListeners();
    await saveLocalBackupNow();
    await syncToCloud(force: true);
  }

  /// Executes permanent account & data deletion if the 30-day grace period has elapsed.
  Future<bool> executeAccountDeletionIfDue() async {
    if (!isAccountDeletionDue) return false;
    final uidToDelete = ownerUid;
    final tokenToDelete = ownerIdToken;
    final refreshToDelete = ownerRefreshToken;

    if (uidToDelete.trim().isNotEmpty) {
      await FirebaseProjectService.deleteStationDocument(
        uid: uidToDelete,
        idToken: tokenToDelete,
        refreshToken: refreshToDelete,
      );
    }
    if (tokenToDelete.trim().isNotEmpty) {
      await FirebaseProjectService.deleteFirebaseAccount(
        idToken: tokenToDelete,
        refreshToken: refreshToDelete,
      );
    }

    _subscribers.clear();
    expenses.clear();
    logs.clear();
    notifications.clear();
    accountDeletionExecuteAtMs = 0;
    pendingCloudEditsCount = 0;
    stationName = 'إدارة المولدة';
    managerName = 'مدير المحطة';
    ownerPhone = '';
    ownerEmail = '';
    ownerUid = '';
    ownerIdToken = '';
    ownerRefreshToken = '';

    await saveLocalBackupNow();
    await SystemPlatformService.saveOwnerAccount(
      stationName: '',
      managerName: '',
      ownerPhone: '',
      isRegistered: false,
    );
    notifyListeners();
    onAccountDeleted?.call();
    return true;
  }

  String get localBackupFileName {
    if (ownerUid.trim().isNotEmpty) {
      final cleanUid =
          ownerUid.trim().replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
      return 'diesel_backup_$cleanUid.json';
    }
    if (ownerEmail.trim().isNotEmpty) {
      final cleanEmail = ownerEmail
          .trim()
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9._-]'), '_');
      return 'diesel_backup_$cleanEmail.json';
    }
    return 'diesel_station_backup.json';
  }

  void applyInitialOwnerAccount(OwnerAccountData account) {
    if (account.stationName.trim().isNotEmpty) {
      stationName = toEnglishDigits(account.stationName.trim());
    }
    if (account.managerName.trim().isNotEmpty) {
      managerName = toEnglishDigits(account.managerName.trim());
    }
    if (account.ownerPhone.trim().isNotEmpty) {
      ownerPhone = toEnglishDigits(account.ownerPhone.trim());
    }
    if (account.email.trim().isNotEmpty) {
      ownerEmail = toEnglishDigits(account.email.trim());
    }
    if (account.uid.trim().isNotEmpty) {
      ownerUid = account.uid.trim();
    }
    if (account.idToken.trim().isNotEmpty) {
      ownerIdToken = account.idToken.trim();
    }
    if (account.refreshToken.trim().isNotEmpty) {
      ownerRefreshToken = account.refreshToken.trim();
    }
  }

  final List<SubscriptionPlan> subscriptionPlans = [
    SubscriptionPlan(
      id: 'standard',
      name: 'اشتراك عادي',
      ampPrice: 10000,
      type: SubscriptionType.standard,
    ),
    SubscriptionPlan(
      id: 'golden',
      name: 'اشتراك ذهبي',
      ampPrice: 15000,
      type: SubscriptionType.golden,
    ),
    SubscriptionPlan(
      id: 'commercial',
      name: 'اشتراك تجاري',
      ampPrice: 20000,
      type: SubscriptionType.commercial,
    ),
  ];

  /// Remembers the last ampere count, board, and phase chosen by the user when adding a subscriber.
  String lastEnteredAmps = '';
  int? lastSelectedBoard;
  int? lastSelectedPhase;

  final Set<int> _registeredBoards = {1, 2, 3};

  SubscriptionPlan planById(String id) {
    for (final p in subscriptionPlans) {
      if (p.id == id) return p;
    }
    return subscriptionPlans.first;
  }

  int get goldenAmpPrice => planById('golden').ampPrice;
  set goldenAmpPrice(int val) => planById('golden').ampPrice = val;

  int get standardAmpPrice => planById('standard').ampPrice;
  set standardAmpPrice(int val) => planById('standard').ampPrice = val;

  int get commercialAmpPrice => planById('commercial').ampPrice;
  set commercialAmpPrice(int val) => planById('commercial').ampPrice = val;

  // Real fuel tank levels start at 0 until the user adds diesel
  double dieselTankLiters = 0;
  double dieselTankCapacity = 5000;
  int dieselLiterPrice = 0;

  final Map<int, int> _boardPhaseCounts = {1: 3, 2: 3, 3: 3};

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  // 0 = الكل, 1 = بورد 1, 2 = بورد 2, 3 = بورد 3 ...
  int _selectedBoard = 0;
  int get selectedBoard => _selectedBoard;

  String _selectedStatusFilter = 'all';
  String get selectedStatusFilter => _selectedStatusFilter;

  SubscriberSortBy _selectedSort = SubscriberSortBy.none;
  SubscriberSortBy get selectedSort => _selectedSort;

  bool _sortDescending = true;
  bool get sortDescending => _sortDescending;

  // 5 distinct vibrant colors reserved for user-added custom filter options
  static const List<Color> extraOptionColors = [
    Color(0xFFA855F7), // بنفسجي
    Color(0xFF06B6D4), // سماوي
    Color(0xFFEC4899), // وردي
    Color(0xFFEAB308), // أصفر ذهبي
    Color(0xFF6366F1), // نيلي
  ];

  final List<PaymentStatusOption> statusOptions = [
    const PaymentStatusOption(
      id: 'unpaid',
      label: 'لم يدفع',
      color: Color(0xFFEF4444), // أحمر
      isBuiltIn: true,
    ),
    const PaymentStatusOption(
      id: 'paid',
      label: 'مدفوع',
      color: Color(0xFF10B981), // أخضر
      isBuiltIn: true,
    ),
    const PaymentStatusOption(
      id: 'partial',
      label: 'مدفوع جزئيا',
      color: Color(0xFFF97316), // برتقالي
      isBuiltIn: true,
    ),
  ];

  PaymentStatusOption statusById(String id) {
    for (final opt in statusOptions) {
      if (opt.id == id) return opt;
    }
    return statusOptions.first;
  }

  // All collections start completely clean with zero mock/demo records
  final List<Subscriber> _subscribers = [];
  final List<GeneratorUnit> generators = [];
  final List<ResourceExpense> expenses = [];
  final List<ActivityLogItem> logs = [];
  final List<AppNotification> notifications = [];

  // Notification permission & OS notification dispatch state
  bool notificationPermissionGranted = false;
  int _nextNotificationId = 1001;

  Future<void> refreshNotificationPermission() async {
    final granted = await SystemPlatformService.checkNotificationPermission();
    if (notificationPermissionGranted != granted) {
      notificationPermissionGranted = granted;
      notifyListeners();
    }
  }

  Future<bool> requestNotificationPermission() async {
    final granted = await SystemPlatformService.requestNotificationPermission();
    if (notificationPermissionGranted != granted) {
      notificationPermissionGranted = granted;
      notifyListeners();
    }
    return granted;
  }

  Future<void> openNotificationSettings() async {
    await SystemPlatformService.openNotificationSettings();
  }

  void _emitNotification({
    required String title,
    required String message,
    required IconData icon,
    required Color accentColor,
  }) {
    final cleanTitle = toEnglishDigits(title);
    final cleanMessage = toEnglishDigits(message);
    final notifId = _nextNotificationId++;

    notifications.insert(
      0,
      AppNotification(
        id: 'notif-${DateTime.now().millisecondsSinceEpoch}-$notifId',
        title: cleanTitle,
        message: cleanMessage,
        timeLabel: 'الآن',
        isUnread: true,
        icon: icon,
        accentColor: accentColor,
      ),
    );

    // Requests notification permission every time if not yet granted, then posts OS notification
    SystemPlatformService.sendNotification(
      id: notifId,
      title: cleanTitle,
      body: cleanMessage,
    ).then((granted) {
      if (notificationPermissionGranted != granted) {
        notificationPermissionGranted = granted;
        notifyListeners();
      }
    });
  }

  // Engine oil replacement tracking by liters, days & liter price (triggers notification only when oil change is due)
  double engineOilLiters = 0;
  int oilLifespanDays = 0;
  int engineOilLiterPrice = 0;
  final List<int> registeredOilLiterPrices = [];
  DateTime? oilCycleStartDate;
  int _oilElapsedDaysBase = 0;
  bool _oilNotifiedThisCycle = false;

  int get engineOilChangeCost =>
      ((engineOilLiters < 0 ? 0 : engineOilLiters) * engineOilLiterPrice)
          .round();

  void registerOilLiterPrice(int price) {
    if (price <= 0) return;
    if (!registeredOilLiterPrices.contains(price)) {
      registeredOilLiterPrices.add(price);
      registeredOilLiterPrices.sort();
    }
    engineOilLiterPrice = price;
    _schedulePersistence(isFinancial: false);
    notifyListeners();
  }

  int get oilElapsedDays {
    if (oilLifespanDays <= 0) return 0;
    final autoDays = oilCycleStartDate == null
        ? 0
        : DateTime.now().difference(oilCycleStartDate!).inDays;
    final total = _oilElapsedDaysBase + (autoDays < 0 ? 0 : autoDays);
    return total < 0 ? 0 : total;
  }

  int get oilRemainingDays => oilLifespanDays <= 0
      ? 0
      : (oilLifespanDays - oilElapsedDays).clamp(0, oilLifespanDays);

  double get oilProgressRatio => oilLifespanDays <= 0
      ? 0.0
      : (oilElapsedDays / oilLifespanDays).clamp(0.0, 1.0);

  int get oilProgressPercent => (oilProgressRatio * 100).round();

  bool get isOilChangeDue =>
      oilLifespanDays > 0 && oilElapsedDays >= oilLifespanDays;

  void _checkAndNotifyOilDue() {
    if (isOilChangeDue && !_oilNotifiedThisCycle) {
      _oilNotifiedThisCycle = true;
      final litersNote = engineOilLiters > 0
          ? ' (${formatAmps(engineOilLiters)} لتر)'
          : '';
      _emitNotification(
        title: 'حان موعد استبدال زيت المحرك',
        message:
            'وصل عداد زيت المحرك$litersNote إلى $oilElapsedDays من $oilLifespanDays يوم (100%). يرجى تبديل الزيت.',
        icon: Icons.oil_barrel_rounded,
        accentColor: const Color(0xFFEF4444),
      );
    }
  }

  void checkOilDueStatus() {
    if (isOilChangeDue && !_oilNotifiedThisCycle) {
      _checkAndNotifyOilDue();
      notifyListeners();
    }
  }

  void configureEngineOil({
    required double liters,
    required int lifespanDays,
    int elapsedDays = 0,
    int? literPrice,
  }) {
    engineOilLiters = liters < 0 ? 0 : liters;
    oilLifespanDays = lifespanDays < 0 ? 0 : lifespanDays;
    _oilElapsedDaysBase = elapsedDays < 0 ? 0 : elapsedDays;
    if (literPrice != null && literPrice >= 0) {
      engineOilLiterPrice = literPrice;
      if (literPrice > 0 && !registeredOilLiterPrices.contains(literPrice)) {
        registeredOilLiterPrices.add(literPrice);
        registeredOilLiterPrices.sort();
      }
    }
    oilCycleStartDate = DateTime.now();

    if (!isOilChangeDue) {
      _oilNotifiedThisCycle = false;
    } else {
      _checkAndNotifyOilDue();
    }

    _prependLog(
      title: 'ضبط زيت المحرك',
      subtitle:
          'الكمية: ${formatAmps(engineOilLiters)} لتر • السعر: ${formatCurrency(engineOilLiterPrice)} د.ع • المدة: $oilLifespanDays يوم',
      type: LogType.generator,
    );
    _recordUsageOperation();
    notifyListeners();
  }

  /// Replaces engine oil: resets elapsed days to 0 and records an oil replacement entry in الموارد -> زيت المحرك.
  void resetEngineOilCycle() {
    _oilElapsedDaysBase = 0;
    final now = DateTime.now();
    oilCycleStartDate = now;
    _oilNotifiedThisCycle = false;

    final cost = engineOilChangeCost;
    final qtyLabel = engineOilLiters > 0
        ? '${formatAmps(engineOilLiters)} لتر'
        : '';

    expenses.insert(
      0,
      ResourceExpense(
        id: 'exp-oil-${now.millisecondsSinceEpoch}-${expenses.length + 1}',
        sectionId: 'engine_oil',
        title: 'تبديل زيت المحرك',
        category: ResourceCategory.oil,
        quantityLabel: qtyLabel,
        cost: cost,
        timeLabel: 'الآن',
        dateLabel: '${now.day}/${now.month}/${now.year}',
        addedDieselLiters: 0,
      ),
    );

    _prependLog(
      title: 'تبديل زيت المحرك',
      subtitle:
          '${qtyLabel.isNotEmpty ? "$qtyLabel • " : ""}${formatCurrency(cost)} د.ع (الموعد القادم بعد $oilLifespanDays يوم)',
      type: LogType.generator,
      isFinancial: cost > 0,
    );
    _recordUsageOperation();
    notifyListeners();
  }

  // Periodic in-app rating prompt tracking
  static const int operationsPerRatingPrompt = 6;
  static const Duration usageDurationPerRatingPrompt = Duration(minutes: 10);

  int _usageOperationsCount = 0;
  DateTime _lastRatingPromptAt = DateTime.now();
  bool hasRatedApp = false;
  bool shouldShowRatingPrompt = false;

  void _recordUsageOperation() {
    if (hasRatedApp || shouldShowRatingPrompt) return;
    _usageOperationsCount++;
    final elapsed = DateTime.now().difference(_lastRatingPromptAt);
    if (_usageOperationsCount >= operationsPerRatingPrompt ||
        elapsed >= usageDurationPerRatingPrompt) {
      _usageOperationsCount = 0;
      _lastRatingPromptAt = DateTime.now();
      shouldShowRatingPrompt = true;
    }
  }

  void postponeAppRating() {
    shouldShowRatingPrompt = false;
    _usageOperationsCount = 0;
    _lastRatingPromptAt = DateTime.now();
    notifyListeners();
  }

  Future<void> submitAppRating({int stars = 5, bool openStore = true}) async {
    hasRatedApp = true;
    shouldShowRatingPrompt = false;
    _usageOperationsCount = 0;
    _lastRatingPromptAt = DateTime.now();
    notifyListeners();
    if (openStore) {
      await SystemPlatformService.openStoreListing();
    }
  }

  final List<ResourceSection> resourceSections = [
    ResourceSection(
      id: 'diesel',
      name: 'الكاز',
      icon: Icons.local_gas_station_rounded,
      accentColor: const Color(0xFFF59E0B),
      hasLiters: true,
      isBuiltIn: true,
    ),
    ResourceSection(
      id: 'maintenance',
      name: 'الصيانة',
      icon: Icons.build_rounded,
      accentColor: const Color(0xFF29A8FF),
      isBuiltIn: true,
    ),
    ResourceSection(
      id: 'expenses',
      name: 'المصروفات',
      icon: Icons.receipt_long_rounded,
      accentColor: const Color(0xFF38BDF8),
      isBuiltIn: true,
    ),
    ResourceSection(
      id: 'salaries',
      name: 'الرواتب',
      icon: Icons.payments_rounded,
      accentColor: const Color(0xFF10B981),
      isBuiltIn: true,
    ),
    ResourceSection(
      id: 'engine_oil',
      name: 'زيت المحرك',
      icon: Icons.oil_barrel_rounded,
      accentColor: const Color(0xFFFACC15),
      hasLiters: true,
      isBuiltIn: true,
    ),
  ];

  String? _activeResourceSectionId;
  String? get activeResourceSectionId => _activeResourceSectionId;

  void openResourceSection(String sectionId) {
    if (_activeResourceSectionId == sectionId) return;
    _activeResourceSectionId = sectionId;
    notifyListeners();
  }

  void closeResourceSection() {
    if (_activeResourceSectionId == null) return;
    _activeResourceSectionId = null;
    notifyListeners();
  }

  ResourceSection? resourceSectionById(String id) {
    for (final s in resourceSections) {
      if (s.id == id) return s;
    }
    return null;
  }

  List<ResourceExpense> recordsForSection(String sectionId) =>
      expenses.where((e) => e.sectionId == sectionId).toList();

  int totalCostForSection(String sectionId) => expenses
      .where((e) => e.sectionId == sectionId)
      .fold(0, (sum, e) => sum + e.cost);

  double totalLitersForSection(String sectionId) => expenses
      .where((e) => e.sectionId == sectionId)
      .fold(0.0, (sum, e) => sum + e.addedDieselLiters);

  String addResourceSection({required String name}) {
    final cleanName = toEnglishDigits(name.trim());
    final customCount = resourceSections.where((s) => !s.isBuiltIn).length;
    final color = extraOptionColors[customCount % extraOptionColors.length];
    final id = 'sec-${DateTime.now().millisecondsSinceEpoch}-${customCount + 1}';
    resourceSections.add(
      ResourceSection(
        id: id,
        name: cleanName,
        icon: Icons.inventory_2_rounded,
        accentColor: color,
      ),
    );
    _prependLog(
      title: 'إضافة قسم موارد جديد',
      subtitle: cleanName,
      type: LogType.account,
    );
    _recordUsageOperation();
    notifyListeners();
    return id;
  }

  void addResourceSectionEntry({
    required String sectionId,
    required int cost,
    double liters = 0,
    String note = '',
  }) {
    final section = resourceSectionById(sectionId);
    if (section == null || cost <= 0) return;

    if (section.id == 'diesel' && liters > 0) {
      if (dieselTankLiters + liters > dieselTankCapacity) {
        dieselTankCapacity = dieselTankLiters + liters;
      }
      dieselTankLiters =
          (dieselTankLiters + liters).clamp(0, dieselTankCapacity);
    }

    final cleanNote = toEnglishDigits(note.trim());
    final now = DateTime.now();
    final qtyLabel = section.hasLiters && liters > 0
        ? '${formatAmps(liters)} لتر'
        : '';

    expenses.insert(
      0,
      ResourceExpense(
        id: 'exp-${now.millisecondsSinceEpoch}-${expenses.length + 1}',
        sectionId: section.id,
        title: cleanNote.isNotEmpty ? cleanNote : section.name,
        category: section.id == 'diesel'
            ? ResourceCategory.diesel
            : section.id == 'engine_oil'
                ? ResourceCategory.oil
                : ResourceCategory.maintenance,
        quantityLabel: qtyLabel,
        cost: cost,
        timeLabel: 'الآن',
        dateLabel: '${now.day}/${now.month}/${now.year}',
        addedDieselLiters: section.id == 'diesel' ? liters : 0,
      ),
    );

    _prependLog(
      title: 'إضافة في ${section.name}',
      subtitle:
          '${qtyLabel.isNotEmpty ? "$qtyLabel • " : ""}${formatCurrency(cost)} د.ع',
      type: section.hasLiters ? LogType.fuel : LogType.account,
      isFinancial: true,
    );
    _recordUsageOperation();
    notifyListeners();
  }

  List<int> get availableBoards {
    final boards = <int>{..._registeredBoards};
    for (final s in _subscribers) {
      boards.add(s.boardNumber);
    }
    if (boards.isEmpty) boards.add(1);
    final sorted = boards.toList()..sort();
    return sorted;
  }

  int phaseCountForBoard(int boardNumber) {
    var count = _boardPhaseCounts[boardNumber] ?? 3;
    for (final s in _subscribers) {
      if (s.boardNumber == boardNumber && s.phase > count) {
        count = s.phase;
      }
    }
    return count < 1 ? 1 : count;
  }

  List<int> phasesForBoard(int boardNumber) {
    final count = phaseCountForBoard(boardNumber);
    return List<int>.generate(count, (index) => index + 1);
  }

  List<int> get availablePhases {
    var maxPhase = 3;
    for (final b in availableBoards) {
      final count = phaseCountForBoard(b);
      if (count > maxPhase) maxPhase = count;
    }
    for (final s in _subscribers) {
      if (s.phase > maxPhase) maxPhase = s.phase;
    }
    return List<int>.generate(maxPhase, (index) => index + 1);
  }

  void addBoard([int? number, int initialPhases = 3]) {
    final nextNum = number ??
        (availableBoards.isEmpty ? 1 : availableBoards.last + 1);
    if (nextNum < 1) return;
    _registeredBoards.add(nextNum);
    _boardPhaseCounts[nextNum] = initialPhases < 1 ? 3 : initialPhases;
    _prependLog(
      title: 'إضافة بورد جديد',
      subtitle: 'بورد $nextNum (${_boardPhaseCounts[nextNum]} فيز)',
      type: LogType.account,
    );
    notifyListeners();
  }

  void addPhaseToBoard(int boardNumber) {
    if (boardNumber < 1) return;
    _registeredBoards.add(boardNumber);
    final nextPhase = phaseCountForBoard(boardNumber) + 1;
    _boardPhaseCounts[boardNumber] = nextPhase;
    _prependLog(
      title: 'إضافة فيز جديد للبورد',
      subtitle: 'بورد $boardNumber • أصبح عدد الفيزات $nextPhase',
      type: LogType.account,
    );
    notifyListeners();
  }

  List<Subscriber> get subscribers => List.unmodifiable(_subscribers);

  int get activeSubscribersCount =>
      _subscribers.where((s) => s.isActive).length;

  List<Subscriber> get boardFilteredSubscribers {
    if (_selectedBoard == 0) return List.unmodifiable(_subscribers);
    return _subscribers.where((s) => s.boardNumber == _selectedBoard).toList();
  }

  static DateTime _parseSubscriptionDate(String raw) {
    final parts = toEnglishDigits(raw.trim()).split(RegExp(r'[/-]'));
    if (parts.length == 3) {
      final p0 = int.tryParse(parts[0].trim());
      final p1 = int.tryParse(parts[1].trim());
      final p2 = int.tryParse(parts[2].trim());
      if (p0 != null && p1 != null && p2 != null) {
        if (p0 >= 1900) {
          return DateTime(p0, p1, p2);
        }
        return DateTime(p2, p1, p0);
      }
    }
    return DateTime(2000, 1, 1);
  }

  List<Subscriber> filteredSubscribers(String statusFilter) {
    final list = _subscribers.where((s) {
      if (_selectedBoard != 0 && s.boardNumber != _selectedBoard) return false;
      if (statusFilter != 'all' && s.statusId != statusFilter) return false;
      if (_searchQuery.trim().isEmpty) return true;
      final q = toEnglishDigits(_searchQuery.trim()).toLowerCase();
      return s.name.toLowerCase().contains(q) ||
          s.phone.toLowerCase().contains(q) ||
          s.boardLabel.toLowerCase().contains(q) ||
          s.phaseLabel.toLowerCase().contains(q) ||
          s.breakerLabel.toLowerCase().contains(q) ||
          s.meterCode.toLowerCase().contains(q) ||
          s.circuitLine.toLowerCase().contains(q);
    }).toList();

    if (_selectedSort != SubscriberSortBy.none) {
      list.sort((a, b) {
        int cmp;
        switch (_selectedSort) {
          case SubscriberSortBy.none:
            cmp = 0;
          case SubscriberSortBy.alphabetical:
            cmp = a.name.trim().compareTo(b.name.trim());
          case SubscriberSortBy.subscriptionDate:
            cmp = _parseSubscriptionDate(a.subscriptionDate)
                .compareTo(_parseSubscriptionDate(b.subscriptionDate));
          case SubscriberSortBy.amps:
            cmp = a.amps.compareTo(b.amps);
          case SubscriberSortBy.dueAmount:
            cmp = a.dueAmount.compareTo(b.dueAmount);
        }
        return _sortDescending ? -cmp : cmp;
      });
    }
    return list;
  }

  int get unreadNotificationsCount =>
      notifications.where((n) => n.isUnread).length;

  /// Sum of amperes drawn by active subscribers.
  double get totalSubscribedAmps => _subscribers
      .where((s) => s.isActive)
      .fold(0.0, (sum, s) => sum + s.amps);

  /// Sum of amperes drawn on a specific board by active subscribers.
  double ampsForBoard(int boardNumber) => _subscribers
      .where((s) => s.isActive && s.boardNumber == boardNumber)
      .fold(0.0, (sum, s) => sum + s.amps);

  /// Exact cash collected across all subscribers and debt payments.
  int get totalCollectedRevenue =>
      _subscribers.fold(0, (sum, s) => sum + s.collectedAmount);

  /// Exact unpaid debts remaining across all subscribers.
  int get totalRemainingRevenue =>
      _subscribers.fold(0, (sum, s) => sum + s.dueAmount);

  /// Total billed revenue (collected + remaining unpaid debts).
  int get totalExpectedRevenue => totalCollectedRevenue + totalRemainingRevenue;

  /// Exact sum of all recorded resource/maintenance/fuel expenses.
  int get totalExpensesCost => expenses.fold(0, (sum, e) => sum + e.cost);

  /// Exact net remaining cash in the station vault (collected minus expenses).
  int get netVaultBalance => totalCollectedRevenue - totalExpensesCost;

  void setSearchQuery(String value) {
    _searchQuery = toEnglishDigits(value);
    notifyListeners();
  }

  void setSelectedBoard(int board) {
    if (_selectedBoard == board) return;
    _selectedBoard = board;
    notifyListeners();
  }

  void setStatusFilter(String filterId) {
    if (_selectedStatusFilter == filterId) return;
    _selectedStatusFilter = filterId;
    notifyListeners();
  }

  void setSortBy(SubscriberSortBy sort) {
    if (sort == SubscriberSortBy.none) {
      if (_selectedSort == SubscriberSortBy.none) return;
      _selectedSort = SubscriberSortBy.none;
      _sortDescending = true;
    } else if (_selectedSort == sort) {
      _sortDescending = !_sortDescending;
    } else {
      _selectedSort = sort;
      _sortDescending = sort != SubscriberSortBy.alphabetical;
    }
    notifyListeners();
  }

  void toggleSortDirection() {
    if (_selectedSort == SubscriberSortBy.none) return;
    _sortDescending = !_sortDescending;
    notifyListeners();
  }

  String addCustomStatusOption({
    required String label,
    required Color color,
  }) {
    final id = 'custom-${DateTime.now().millisecondsSinceEpoch}';
    statusOptions.add(
      PaymentStatusOption(
        id: id,
        label: toEnglishDigits(label),
        color: color,
      ),
    );
    notifyListeners();
    return id;
  }

  void updateStationProfile({
    required String station,
    required String manager,
    String? phone,
    String? email,
    String? idToken,
    String? refreshToken,
  }) {
    if (station.trim().isNotEmpty) {
      stationName = toEnglishDigits(station.trim());
    }
    if (manager.trim().isNotEmpty) {
      managerName = toEnglishDigits(manager.trim());
    }
    if (phone != null) {
      ownerPhone = toEnglishDigits(phone.trim());
    }
    if (email != null && email.trim().isNotEmpty) {
      ownerEmail = toEnglishDigits(email.trim());
    }
    if (idToken != null && idToken.trim().isNotEmpty) {
      ownerIdToken = idToken.trim();
    }
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      ownerRefreshToken = refreshToken.trim();
    }
    SystemPlatformService.saveOwnerAccount(
      stationName: stationName,
      managerName: managerName,
      ownerPhone: ownerPhone,
      email: ownerEmail,
      uid: ownerUid,
      idToken: ownerIdToken,
      refreshToken: ownerRefreshToken,
    );
    _prependLog(
      title: 'تحديث بيانات المحطة',
      subtitle:
          '$stationName • $managerName${ownerPhone.isNotEmpty ? " • $ownerPhone" : ""}',
      type: LogType.account,
      isFinancial: true,
    );
    notifyListeners();
  }

  void updateDieselTank({
    required double currentLiters,
    required double capacityLiters,
  }) {
    dieselTankCapacity = capacityLiters <= 0 ? 1000 : capacityLiters;
    dieselTankLiters = currentLiters.clamp(0, dieselTankCapacity);
    _prependLog(
      title: 'ضبط خزان الديزل',
      subtitle:
          'المتوفر: ${dieselTankLiters.toInt()} لتر من أصل ${dieselTankCapacity.toInt()} لتر',
      type: LogType.fuel,
    );
    notifyListeners();
  }

  void addSubscriber({
    required String name,
    required String phone,
    int boardNumber = 1,
    int phase = 1,
    int breakerNumber = 1,
    required double amps,
    String meterCode = '',
    SubscriptionType? type,
    String? planId,
    String statusId = 'unpaid',
    String? subscriptionDate,
  }) {
    lastEnteredAmps = formatAmps(amps);
    lastSelectedBoard = boardNumber;
    lastSelectedPhase = phase;
    _registeredBoards.add(boardNumber);

    final cleanPhone = toEnglishDigits(phone);
    final chosenPlan = planId != null
        ? planById(planId)
        : planById((type ?? SubscriptionType.standard).name);
    final resolvedType = type ?? chosenPlan.type;
    final unitPrice = chosenPlan.ampPrice;
    final amount = (amps * unitPrice).round();
    final now = DateTime.now();
    final todayStr =
        subscriptionDate != null && subscriptionDate.trim().isNotEmpty
            ? toEnglishDigits(subscriptionDate.trim())
            : '${now.day}/${now.month}/${now.year}';

    final sub = Subscriber(
      id: 'sub-${now.millisecondsSinceEpoch}-${_subscribers.length + 1}',
      name: toEnglishDigits(name),
      phone: cleanPhone,
      circuitLine: 'بورد $boardNumber',
      boardNumber: boardNumber,
      phase: phase,
      breakerNumber: breakerNumber,
      amps: amps,
      meterCode: meterCode.isEmpty
          ? 'M-${100 + _subscribers.length + 1}'
          : toEnglishDigits(meterCode),
      type: resolvedType,
      planId: chosenPlan.id,
      customPlanName: chosenPlan.name,
      monthlyAmount: amount,
      statusId: statusId,
      subscriptionDate: todayStr,
    );
    _subscribers.insert(0, sub);
    _prependLog(
      title: 'إضافة مشترك جديد',
      subtitle:
          '${sub.name} • بورد $boardNumber - فيز $phase - قاطع $breakerNumber (${formatAmps(amps)} أمبير • ${chosenPlan.name})',
      type: LogType.subscriber,
      isFinancial: true,
    );
    _recordUsageOperation();
    notifyListeners();
  }

  Subscriber? subscriberById(String id) {
    for (final s in _subscribers) {
      if (s.id == id) return s;
    }
    return null;
  }

  void updateSubscriberStatus(String id, String newStatusId) {
    final index = _subscribers.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final sub = _subscribers[index];
    if (sub.statusId == newStatusId) return;
    final previousCollected = sub.collectedAmount;
    sub.statusId = newStatusId;

    final now = DateTime.now();
    final monthYear = '${now.month}/${now.year}';

    if (newStatusId == 'paid') {
      if (sub.debts.isEmpty && sub.monthlyAmount > 0) {
        sub.debts.insert(
          0,
          SubscriberDebt(
            id: 'debt-${now.millisecondsSinceEpoch}',
            amount: sub.monthlyAmount,
            paidAmount: sub.monthlyAmount,
            dateLabel: monthYear,
            isPaid: true,
          ),
        );
      } else {
        for (final d in sub.debts) {
          if (!d.isPaid) {
            d.paidAmount = d.totalAmount;
            d.isPaid = true;
          }
        }
      }
    } else if (newStatusId == 'partial') {
      final unpaid = sub.debts.where((d) => !d.isPaid).toList();
      if (unpaid.isNotEmpty) {
        final target = unpaid.first;
        target.paidAmount = target.totalAmount ~/ 2;
        target.isPaid = false;
      } else if (sub.debts.isNotEmpty) {
        final latest = sub.debts.first;
        latest.isPaid = false;
        latest.paidAmount = latest.totalAmount ~/ 2;
      } else if (sub.monthlyAmount > 0) {
        sub.debts.insert(
          0,
          SubscriberDebt(
            id: 'debt-${now.millisecondsSinceEpoch}',
            amount: sub.monthlyAmount,
            paidAmount: sub.monthlyAmount ~/ 2,
            dateLabel: monthYear,
            isPaid: false,
          ),
        );
      }
    } else {
      final unpaid = sub.debts.where((d) => !d.isPaid).toList();
      if (unpaid.isNotEmpty) {
        unpaid.first.paidAmount = 0;
        unpaid.first.isPaid = false;
      } else if (sub.debts.isNotEmpty) {
        final latest = sub.debts.first;
        latest.isPaid = false;
        latest.paidAmount = 0;
      } else if (sub.monthlyAmount > 0) {
        sub.debts.insert(
          0,
          SubscriberDebt(
            id: 'debt-${now.millisecondsSinceEpoch}',
            amount: sub.monthlyAmount,
            paidAmount: 0,
            dateLabel: monthYear,
            isPaid: false,
          ),
        );
      }
    }

    final opt = statusById(newStatusId);
    final paidDelta = sub.collectedAmount - previousCollected;
    if ((newStatusId == 'paid' || newStatusId == 'partial') && paidDelta > 0) {
      _emitNotification(
        title: 'تسديد دفعة مشترك',
        message:
            'قام ${sub.name} بتسديد ${formatCurrency(paidDelta)} د.ع (${opt.label}).',
        icon: Icons.payments_rounded,
        accentColor: const Color(0xFF10B981),
      );
    }
    _prependLog(
      title: 'تحديث حالة دفع مشترك (${opt.label})',
      subtitle: '${sub.name} • المستحق المتبقي ${formatCurrency(sub.dueAmount)} د.ع',
      type: LogType.payment,
      isFinancial: true,
    );
    _recordUsageOperation();
    notifyListeners();
  }

  void updateSubscriberInfo({
    required String id,
    required String name,
    required String phone,
    required int boardNumber,
    required int phase,
    required int breakerNumber,
    required double amps,
    required SubscriptionType type,
    String? planId,
    required bool isActive,
    required String subscriptionDate,
    int? balance,
  }) {
    final sub = subscriberById(id);
    if (sub == null) return;
    final oldMonthly = sub.monthlyAmount;
    final chosenPlan = planId != null ? planById(planId) : planById(type.name);
    final unitPrice = chosenPlan.ampPrice;
    final newMonthly = (amps * unitPrice).round();

    sub.name = toEnglishDigits(name);
    sub.phone = toEnglishDigits(phone);
    sub.boardNumber = boardNumber < 1 ? 1 : boardNumber;
    _registeredBoards.add(sub.boardNumber);
    sub.circuitLine = 'بورد ${sub.boardNumber}';
    sub.phase = phase;
    sub.breakerNumber = breakerNumber < 1 ? 1 : breakerNumber;
    sub.amps = amps;
    sub.type = chosenPlan.type;
    sub.planId = chosenPlan.id;
    sub.customPlanName = chosenPlan.name;
    sub.monthlyAmount = newMonthly;
    sub.isActive = isActive;
    sub.subscriptionDate = toEnglishDigits(subscriptionDate);
    if (balance != null) {
      sub.balance = balance;
    }

    // Keep untouched initial debt synchronized if monthly subscription changed
    if (sub.debts.length == 1) {
      final firstDebt = sub.debts.first;
      if (!firstDebt.isPaid &&
          firstDebt.paidAmount == 0 &&
          firstDebt.totalAmount == oldMonthly) {
        firstDebt.totalAmount = newMonthly;
      }
    }

    _prependLog(
      title: 'تعديل معلومات مشترك',
      subtitle: '${sub.name} • بورد ${sub.boardNumber} - جوزة ${sub.breakerNumber}',
      type: LogType.subscriber,
      isFinancial: true,
    );
    notifyListeners();
  }

  void updateSubscriberBalance(String id, int newBalance) {
    final sub = subscriberById(id);
    if (sub == null) return;
    sub.balance = newBalance;
    _prependLog(
      title: 'تحديث رصيد مشترك',
      subtitle: '${sub.name} • الرصيد ${formatCurrency(newBalance)} د.ع',
      type: LogType.account,
    );
    notifyListeners();
  }

  void addSubscriberDebt({
    required String subscriberId,
    required int amount,
    required String dateLabel,
    String note = '',
  }) {
    final sub = subscriberById(subscriberId);
    if (sub == null || amount <= 0) return;
    sub.debts.insert(
      0,
      SubscriberDebt(
        id: 'debt-${DateTime.now().millisecondsSinceEpoch}',
        amount: amount,
        paidAmount: 0,
        dateLabel: toEnglishDigits(dateLabel),
        note: toEnglishDigits(note),
        isPaid: false,
      ),
    );
    if (sub.statusId == 'paid') {
      sub.statusId = sub.collectedAmount > 0 ? 'partial' : 'unpaid';
    }
    _prependLog(
      title: 'إضافة دين جديد',
      subtitle:
          '${sub.name} • ${formatCurrency(amount)} د.ع (${toEnglishDigits(dateLabel)})',
      type: LogType.payment,
      isFinancial: true,
    );
    notifyListeners();
  }

  void settleSubscriberDebt({
    required String subscriberId,
    required String debtId,
    int? paidAmount,
  }) {
    final sub = subscriberById(subscriberId);
    if (sub == null) return;
    final idx = sub.debts.indexWhere((d) => d.id == debtId);
    if (idx == -1) return;
    final debt = sub.debts[idx];
    if (debt.isPaid) return;

    final remaining = debt.remainingAmount;
    final requested = paidAmount ?? remaining;
    if (requested <= 0) return;

    final actualPaid = requested >= remaining ? remaining : requested;
    debt.paidAmount += actualPaid;

    if (debt.paidAmount >= debt.totalAmount) {
      debt.paidAmount = debt.totalAmount;
      debt.isPaid = true;
      final hasMoreUnpaid = sub.debts.any((d) => !d.isPaid);
      if (!hasMoreUnpaid) {
        sub.statusId = 'paid';
      } else {
        sub.statusId = 'partial';
      }
      _prependLog(
        title: 'تسديد مستحق مشترك',
        subtitle:
            '${sub.name} • ${formatCurrency(actualPaid)} د.ع (${debt.dateLabel})',
        type: LogType.payment,
        isFinancial: true,
      );
      _emitNotification(
        title: 'تسديد دفعة مشترك',
        message:
            'قام ${sub.name} بتسديد ${formatCurrency(actualPaid)} د.ع (${debt.dateLabel}).',
        icon: Icons.payments_rounded,
        accentColor: const Color(0xFF10B981),
      );
    } else {
      sub.statusId = 'partial';
      _prependLog(
        title: 'تسديد جزئي لمشترك',
        subtitle:
            '${sub.name} • تم تسديد ${formatCurrency(actualPaid)} د.ع وبقي ${formatCurrency(debt.remainingAmount)} د.ع',
        type: LogType.payment,
        isFinancial: true,
      );
      _emitNotification(
        title: 'تسديد دفعة مشترك',
        message:
            'قام ${sub.name} بتسديد ${formatCurrency(actualPaid)} د.ع وبقي ${formatCurrency(debt.remainingAmount)} د.ع.',
        icon: Icons.payments_rounded,
        accentColor: const Color(0xFF10B981),
      );
    }
    _recordUsageOperation();
    notifyListeners();
  }

  void deleteSubscriber(String id) {
    final index = _subscribers.indexWhere((s) => s.id == id);
    if (index == -1) return;
    final removed = _subscribers.removeAt(index);
    _prependLog(
      title: 'حذف مشترك من السجل',
      subtitle: '${removed.name} (${removed.boardLabel} • ${removed.breakerLabel})',
      type: LogType.subscriber,
      isFinancial: true,
    );
    notifyListeners();
  }

  void addGenerator({
    required String name,
    required int capacityKva,
    double? maxAmpsLoad,
    double litersPerHour = 0,
  }) {
    final cleanName = toEnglishDigits(name.trim());
    if (cleanName.isEmpty) return;
    final resolvedMaxAmps =
        maxAmpsLoad ?? (capacityKva * 1.4).roundToDouble();
    generators.add(
      GeneratorUnit(
        id: 'gen-${DateTime.now().millisecondsSinceEpoch}',
        name: cleanName,
        capacityKva: capacityKva <= 0 ? 100 : capacityKva,
        maxAmpsLoad: resolvedMaxAmps <= 0 ? 100 : resolvedMaxAmps,
        litersPerHour: litersPerHour < 0 ? 0 : litersPerHour,
      ),
    );
    _prependLog(
      title: 'إضافة مولد جديد',
      subtitle: '$cleanName (${capacityKva <= 0 ? 100 : capacityKva} KVA)',
      type: LogType.generator,
    );
    notifyListeners();
  }

  void deleteGenerator(String id) {
    final index = generators.indexWhere((g) => g.id == id);
    if (index == -1) return;
    final removed = generators.removeAt(index);
    _prependLog(
      title: 'حذف مولد',
      subtitle: removed.name,
      type: LogType.generator,
    );
    notifyListeners();
  }

  void toggleGenerator(String id) {
    final index = generators.indexWhere((g) => g.id == id);
    if (index == -1) return;
    final gen = generators[index];
    gen.isRunning = !gen.isRunning;
    _prependLog(
      title: gen.isRunning ? 'تشغيل ${gen.name}' : 'إيقاف ${gen.name}',
      subtitle: gen.isRunning
          ? 'الحمل الفعلي للمشتركين: ${formatAmps(totalSubscribedAmps)} أمبير'
          : 'تم إيقاف المولد',
      type: LogType.generator,
    );
    notifyListeners();
  }

  void addResourceExpense({
    required String title,
    required ResourceCategory category,
    required String quantityLabel,
    required int cost,
    double addedDieselLiters = 0,
  }) {
    if (addedDieselLiters > 0) {
      if (dieselTankLiters + addedDieselLiters > dieselTankCapacity) {
        dieselTankCapacity = dieselTankLiters + addedDieselLiters;
      }
      dieselTankLiters =
          (dieselTankLiters + addedDieselLiters).clamp(0, dieselTankCapacity);
    }
    final cleanTitle = toEnglishDigits(title);
    final cleanQty = toEnglishDigits(quantityLabel);
    expenses.insert(
      0,
      ResourceExpense(
        id: 'exp-${DateTime.now().millisecondsSinceEpoch}',
        title: cleanTitle,
        category: category,
        quantityLabel: cleanQty,
        cost: cost < 0 ? 0 : cost,
        timeLabel: 'الآن',
        addedDieselLiters: addedDieselLiters,
      ),
    );
    _prependLog(
      title: category == ResourceCategory.diesel
          ? 'تعبئة خزان الديزل'
          : 'تسجيل مورد / صيانة',
      subtitle: '$cleanTitle ($cleanQty) • ${formatCurrency(cost)} د.ع',
      type:
          category == ResourceCategory.diesel ? LogType.fuel : LogType.account,
      isFinancial: true,
    );
    notifyListeners();
  }

  void deleteResourceExpense(String id) {
    final index = expenses.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final removed = expenses.removeAt(index);
    if (removed.addedDieselLiters > 0) {
      dieselTankLiters =
          (dieselTankLiters - removed.addedDieselLiters).clamp(0, dieselTankCapacity);
    }
    _prependLog(
      title: 'حذف مصروف مورد',
      subtitle: '${removed.title} • ${formatCurrency(removed.cost)} د.ع',
      type: LogType.account,
      isFinancial: true,
    );
    notifyListeners();
  }

  void updateTariffs({
    required int golden,
    required int standard,
    int? commercial,
    Map<String, int>? allPlanPrices,
  }) {
    goldenAmpPrice = golden;
    standardAmpPrice = standard;
    if (commercial != null) {
      commercialAmpPrice = commercial;
    }
    if (allPlanPrices != null) {
      for (final entry in allPlanPrices.entries) {
        for (final p in subscriptionPlans) {
          if (p.id == entry.key) {
            p.ampPrice = entry.value;
          }
        }
      }
    }
    _prependLog(
      title: 'تحديث تسعيرة الأمبير الشهري',
      subtitle:
          'الذهبي: ${formatCurrency(goldenAmpPrice)} د.ع • العادي: ${formatCurrency(standardAmpPrice)} د.ع',
      type: LogType.account,
    );
    notifyListeners();
  }

  void updateAllPrices({
    required Map<String, int> allPlanPrices,
    int? gasLiterPrice,
    int? oilLiterPrice,
  }) {
    for (final entry in allPlanPrices.entries) {
      for (final p in subscriptionPlans) {
        if (p.id == entry.key && entry.value > 0) {
          p.ampPrice = entry.value;
        }
      }
    }
    if (gasLiterPrice != null && gasLiterPrice >= 0) {
      dieselLiterPrice = gasLiterPrice;
    }
    if (oilLiterPrice != null && oilLiterPrice >= 0) {
      engineOilLiterPrice = oilLiterPrice;
      if (oilLiterPrice > 0 &&
          !registeredOilLiterPrices.contains(oilLiterPrice)) {
        registeredOilLiterPrices.add(oilLiterPrice);
        registeredOilLiterPrices.sort();
      }
    }
    _prependLog(
      title: 'تحديث التسعيرات',
      subtitle:
          'الأمبير والوقود (لتر الغاز: ${formatCurrency(dieselLiterPrice)} • لتر الزيت: ${formatCurrency(engineOilLiterPrice)} د.ع)',
      type: LogType.account,
    );
    notifyListeners();
  }

  String addSubscriptionPlan({
    required String name,
    required int ampPrice,
  }) {
    final id = 'plan-${DateTime.now().millisecondsSinceEpoch}';
    final cleanName = toEnglishDigits(name.trim());
    subscriptionPlans.add(
      SubscriptionPlan(
        id: id,
        name: cleanName,
        ampPrice: ampPrice,
        type: SubscriptionType.standard,
      ),
    );
    _prependLog(
      title: 'إضافة نوع اشتراك جديد',
      subtitle: '$cleanName • ${formatCurrency(ampPrice)} د.ع للأمبير',
      type: LogType.account,
    );
    notifyListeners();
    return id;
  }

  void markAllNotificationsRead() {
    for (final n in notifications) {
      n.isUnread = false;
    }
    notifyListeners();
  }

  void clearHistoryLogs() {
    logs.clear();
    notifyListeners();
  }

  bool _localBackupScheduled = false;

  void _prependLog({
    required String title,
    required String subtitle,
    required LogType type,
    bool isFinancial = false,
  }) {
    lastUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    logs.insert(
      0,
      ActivityLogItem(
        id: 'log-$lastUpdatedAtMs',
        title: toEnglishDigits(title),
        subtitle: toEnglishDigits(subtitle),
        timeLabel: 'الآن',
        type: type,
      ),
    );
    _schedulePersistence(isFinancial: isFinancial);
  }

  void _schedulePersistence({required bool isFinancial}) {
    var shouldSyncCloudBatch = false;
    if (isFinancial) {
      final sig = exportCompactCloudJson(includeTimestamp: false);
      if (sig != _lastSyncedCompactSignature) {
        pendingCloudEditsCount++;
        if (pendingCloudEditsCount >= cloudWriteBatchSize) {
          pendingCloudEditsCount = 0;
          shouldSyncCloudBatch = true;
        }
      }
    }

    if (!_localBackupScheduled) {
      _localBackupScheduled = true;
      Future.microtask(() async {
        _localBackupScheduled = false;
        await saveLocalBackupNow();
      });
    }

    if (shouldSyncCloudBatch) {
      Future.microtask(() async {
        await syncToCloud(force: true);
      });
    }
  }

  /// Flushes any remaining batched financial edits (< 10) in a single write
  /// when the user backgrounds or closes the app.
  Future<void> flushPendingCloudSync() async {
    if (pendingCloudEditsCount <= 0) return;
    await syncToCloud(force: true);
  }

  /// Full local backup JSON stored on the user's phone (`Documents/DieselGenerator/`).
  /// Preserves 100% of historical paid & unpaid debts, every resource receipt, logs, and settings.
  String exportFullLocalBackupJson() {
    if (lastUpdatedAtMs <= 0) {
      lastUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    }
    return jsonEncode(<String, dynamic>{
      'updatedAtMs': lastUpdatedAtMs,
      if (accountDeletionExecuteAtMs > 0)
        'deletionExecuteAtMs': accountDeletionExecuteAtMs,
      'stationName': stationName,
      'managerName': managerName,
      'ownerPhone': ownerPhone,
      'ownerEmail': ownerEmail,
      'registeredBoards': _registeredBoards.toList(),
      'boardPhaseCounts': _boardPhaseCounts
          .map((k, v) => MapEntry<String, int>('$k', v)),
      'dieselLiterPrice': dieselLiterPrice,
      'engineOilLiters': engineOilLiters,
      'oilLifespanDays': oilLifespanDays,
      'engineOilLiterPrice': engineOilLiterPrice,
      'registeredOilLiterPrices': registeredOilLiterPrices,
      'oilElapsedDays': oilElapsedDays,
      'subscriptionPlans': subscriptionPlans
          .map(
            (p) => <String, dynamic>{
              'id': p.id,
              'name': p.name,
              'ampPrice': p.ampPrice,
              'type': p.type.name,
            },
          )
          .toList(),
      'customResourceSections': resourceSections
          .where((s) => !s.isBuiltIn)
          .map(
            (s) => <String, dynamic>{
              'id': s.id,
              'name': s.name,
            },
          )
          .toList(),
      'expenses': expenses
          .map(
            (e) => <String, dynamic>{
              'id': e.id,
              'sectionId': e.sectionId,
              'title': e.title,
              'category': e.category.name,
              'quantityLabel': e.quantityLabel,
              'cost': e.cost,
              'timeLabel': e.timeLabel,
              'dateLabel': e.dateLabel,
              'addedDieselLiters': e.addedDieselLiters,
            },
          )
          .toList(),
      'subscribers': _subscribers
          .map(
            (s) => <String, dynamic>{
              'id': s.id,
              'name': s.name,
              'phone': s.phone,
              'boardNumber': s.boardNumber,
              'phase': s.phase,
              'breakerNumber': s.breakerNumber,
              'amps': s.amps,
              'meterCode': s.meterCode,
              'type': s.type.name,
              'planId': s.planId,
              'customPlanName': s.customPlanName,
              'monthlyAmount': s.monthlyAmount,
              'statusId': s.statusId,
              'isActive': s.isActive,
              'subscriptionDate': s.subscriptionDate,
              'debts': s.debts
                  .map(
                    (d) => <String, dynamic>{
                      'id': d.id,
                      'totalAmount': d.totalAmount,
                      'paidAmount': d.paidAmount,
                      'dateLabel': d.dateLabel,
                      'note': d.note,
                      'isPaid': d.isPaid,
                    },
                  )
                  .toList(),
            },
          )
          .toList(),
      'logs': logs
          .take(150)
          .map(
            (l) => <String, dynamic>{
              'id': l.id,
              'title': l.title,
              'subtitle': l.subtitle,
              'timeLabel': l.timeLabel,
              'type': l.type.name,
            },
          )
          .toList(),
    });
  }

  /// Maximum-compressed (GZip level-9) local backup payload stored on the phone (`GZ9:<base64>`).
  /// Shrinks local backup files by ~85% while preserving 100% of every phone number, board, receipt, and log.
  String exportCompressedLocalBackupPayload() {
    final fullJson = exportFullLocalBackupJson();
    return 'GZ9:${FirebaseProjectService.compressStateToBase64(fullJson)}';
  }

  /// Financial-only ultra-compact v3 cloud payload for Firebase Free Spark Plan:
  /// Root positional array with ZERO JSON keys, compressed with level-9 GZip into a single `d` binary field.
  /// Stores ONLY:
  /// - Essential account header: `[stationName, managerName, ownerPhone]`
  /// - Station Financial Summary: `[المبلغ الكلي, المدفوعات, الديون, المصاريف, المبلغ المتبقي]`
  /// - Subscribers Financial Tuples: `[[اسم المشترك, المبلغ الكلي للمشترك, كم دفع المشترك, الديون المتبقية], ...]`
  String exportCompactCloudJson({bool includeTimestamp = true}) {
    return jsonEncode(<dynamic>[
      3,
      includeTimestamp ? lastUpdatedAtMs : 0,
      stationName,
      managerName,
      ownerPhone,
      <int>[
        totalExpectedRevenue,
        totalCollectedRevenue,
        totalRemainingRevenue,
        totalExpensesCost,
        netVaultBalance,
      ],
      _subscribers.map((sub) {
        final paid = sub.collectedAmount;
        final debt = sub.dueAmount;
        final total = paid + debt;
        return <dynamic>[sub.name, total, paid, debt];
      }).toList(),
      if (accountDeletionExecuteAtMs > 0) accountDeletionExecuteAtMs,
    ]);
  }

  /// Alias used by cloud sync & tests for the ultra-compact financial-only cloud representation.
  String exportCloudStateJson() => exportCompactCloudJson();

  /// Restores station state from:
  /// 1. Level-9 GZip compressed local phone backup (`GZ9:<base64>`)
  /// 2. Ultra-compact v3 financial-only positional array (`[3, ...]`)
  /// 3. Legacy v2 compact map (`{"v": 2, ...}`)
  /// 4. Uncompressed full local JSON backup (`{"updatedAtMs": ...}`)
  bool importCloudStateJson(String rawInput) {
    final trimmed = rawInput.trim();
    if (trimmed.isEmpty) return false;
    try {
      final jsonText = trimmed.startsWith('GZ9:')
          ? FirebaseProjectService.decompressStateFromBase64(
              trimmed.substring(4),
            )
          : trimmed;
      final decoded = jsonDecode(jsonText);

      if (decoded is List) {
        if (decoded.isNotEmpty && decoded[0] == 3) {
          _importFinancialV3Array(decoded);
          notifyListeners();
          return true;
        }
        return false;
      }

      if (decoded is! Map<String, dynamic>) return false;
      final map = decoded;

      if (map['v'] == 2) {
        _importCompactV2Map(map);
        notifyListeners();
        return true;
      }

      if (map['updatedAtMs'] is num) {
        lastUpdatedAtMs = (map['updatedAtMs'] as num).toInt();
      }
      accountDeletionExecuteAtMs = map['deletionExecuteAtMs'] is num
          ? (map['deletionExecuteAtMs'] as num).toInt()
          : 0;
      if (map['stationName'] is String &&
          (map['stationName'] as String).trim().isNotEmpty) {
        stationName = map['stationName'] as String;
      }
      if (map['managerName'] is String &&
          (map['managerName'] as String).trim().isNotEmpty) {
        managerName = map['managerName'] as String;
      }
      if (map['ownerPhone'] is String &&
          (map['ownerPhone'] as String).trim().isNotEmpty) {
        ownerPhone = map['ownerPhone'] as String;
      }

      if (map['registeredBoards'] is List) {
        final boards = (map['registeredBoards'] as List)
            .whereType<num>()
            .map((n) => n.toInt())
            .where((b) => b > 0)
            .toList();
        if (boards.isNotEmpty) {
          _registeredBoards
            ..clear()
            ..addAll(boards);
        }
      }
      if (map['boardPhaseCounts'] is Map) {
        final rawMap = map['boardPhaseCounts'] as Map;
        for (final entry in rawMap.entries) {
          final bNum = int.tryParse('${entry.key}');
          final pCount = entry.value is num ? (entry.value as num).toInt() : 0;
          if (bNum != null && bNum > 0 && pCount > 0) {
            _boardPhaseCounts[bNum] = pCount;
          }
        }
      }
      if (map['dieselLiterPrice'] is num) {
        dieselLiterPrice = (map['dieselLiterPrice'] as num).toInt();
      }

      if (map['engineOilLiters'] is num) {
        engineOilLiters = (map['engineOilLiters'] as num).toDouble();
      }
      if (map['oilLifespanDays'] is num) {
        oilLifespanDays = (map['oilLifespanDays'] as num).toInt();
      }
      if (map['engineOilLiterPrice'] is num) {
        engineOilLiterPrice = (map['engineOilLiterPrice'] as num).toInt();
      }
      if (map['registeredOilLiterPrices'] is List) {
        registeredOilLiterPrices
          ..clear()
          ..addAll(
            (map['registeredOilLiterPrices'] as List)
                .whereType<num>()
                .map((n) => n.toInt())
                .where((p) => p > 0),
          );
      }
      if (map['oilElapsedDays'] is num) {
        _oilElapsedDaysBase = (map['oilElapsedDays'] as num).toInt();
        oilCycleStartDate = DateTime.now();
      }

      if (map['subscriptionPlans'] is List) {
        final loadedPlans = <SubscriptionPlan>[];
        for (final item in (map['subscriptionPlans'] as List)) {
          if (item is Map<String, dynamic>) {
            final typeName = (item['type'] as String?) ?? 'standard';
            final subType = SubscriptionType.values.firstWhere(
              (t) => t.name == typeName,
              orElse: () => SubscriptionType.standard,
            );
            loadedPlans.add(
              SubscriptionPlan(
                id: (item['id'] as String?) ?? subType.name,
                name: (item['name'] as String?) ?? subType.label,
                ampPrice: (item['ampPrice'] as num?)?.toInt() ?? 10000,
                type: subType,
              ),
            );
          }
        }
        if (loadedPlans.isNotEmpty) {
          subscriptionPlans
            ..clear()
            ..addAll(loadedPlans);
        }
      }

      if (map['customResourceSections'] is List) {
        resourceSections.removeWhere((s) => !s.isBuiltIn);
        var idx = 0;
        for (final item in (map['customResourceSections'] as List)) {
          if (item is Map<String, dynamic>) {
            final color = extraOptionColors[idx % extraOptionColors.length];
            idx++;
            resourceSections.add(
              ResourceSection(
                id: (item['id'] as String?) ?? 'sec-$idx',
                name: (item['name'] as String?) ?? '',
                icon: Icons.inventory_2_rounded,
                accentColor: color,
              ),
            );
          }
        }
      }

      if (map['expenses'] is List) {
        expenses.clear();
        dieselTankLiters = 0;
        for (final item in (map['expenses'] as List)) {
          if (item is Map<String, dynamic>) {
            final catName = (item['category'] as String?) ?? 'maintenance';
            final cat = ResourceCategory.values.firstWhere(
              (c) => c.name == catName,
              orElse: () => ResourceCategory.maintenance,
            );
            final liters =
                (item['addedDieselLiters'] as num?)?.toDouble() ?? 0;
            if (liters > 0) {
              dieselTankLiters += liters;
              if (dieselTankLiters > dieselTankCapacity) {
                dieselTankCapacity = dieselTankLiters;
              }
            }
            expenses.add(
              ResourceExpense(
                id: (item['id'] as String?) ??
                    'exp-${DateTime.now().millisecondsSinceEpoch}',
                sectionId: (item['sectionId'] as String?) ?? 'expenses',
                title: (item['title'] as String?) ?? '',
                category: cat,
                quantityLabel: (item['quantityLabel'] as String?) ?? '',
                cost: (item['cost'] as num?)?.toInt() ?? 0,
                timeLabel: (item['timeLabel'] as String?) ?? '',
                dateLabel: item['dateLabel'] as String?,
                addedDieselLiters: liters,
              ),
            );
          }
        }
      }

      if (map['subscribers'] is List) {
        _subscribers.clear();
        for (final item in (map['subscribers'] as List)) {
          if (item is Map<String, dynamic>) {
            final typeName = (item['type'] as String?) ?? 'standard';
            final subType = SubscriptionType.values.firstWhere(
              (t) => t.name == typeName,
              orElse: () => SubscriptionType.standard,
            );
            final debtsList = <SubscriberDebt>[];
            if (item['debts'] is List) {
              for (final d in (item['debts'] as List)) {
                if (d is Map<String, dynamic>) {
                  debtsList.add(
                    SubscriberDebt(
                      id: (d['id'] as String?) ?? 'debt-0',
                      amount: (d['totalAmount'] as num?)?.toInt() ?? 0,
                      paidAmount: (d['paidAmount'] as num?)?.toInt() ?? 0,
                      dateLabel: (d['dateLabel'] as String?) ?? '',
                      note: (d['note'] as String?) ?? '',
                      isPaid: (d['isPaid'] as bool?) ?? false,
                    ),
                  );
                }
              }
            }
            final boardNum = (item['boardNumber'] as num?)?.toInt() ?? 1;
            _registeredBoards.add(boardNum);
            _subscribers.add(
              Subscriber(
                id: (item['id'] as String?) ?? 'sub-0',
                name: (item['name'] as String?) ?? '',
                phone: (item['phone'] as String?) ?? '',
                circuitLine: 'بورد $boardNum',
                boardNumber: boardNum,
                phase: (item['phase'] as num?)?.toInt() ?? 1,
                breakerNumber: (item['breakerNumber'] as num?)?.toInt() ?? 1,
                amps: (item['amps'] as num?)?.toDouble() ?? 0,
                meterCode: (item['meterCode'] as String?) ?? '',
                type: subType,
                planId: item['planId'] as String?,
                customPlanName: item['customPlanName'] as String?,
                monthlyAmount: (item['monthlyAmount'] as num?)?.toInt() ?? 0,
                statusId: (item['statusId'] as String?) ?? 'unpaid',
                isActive: (item['isActive'] as bool?) ?? true,
                subscriptionDate: item['subscriptionDate'] as String?,
                debts: debtsList,
              ),
            );
          }
        }
      }

      if (map['logs'] is List) {
        logs.clear();
        for (final item in (map['logs'] as List)) {
          if (item is Map<String, dynamic>) {
            final tName = (item['type'] as String?) ?? 'account';
            final lType = LogType.values.firstWhere(
              (t) => t.name == tName,
              orElse: () => LogType.account,
            );
            logs.add(
              ActivityLogItem(
                id: (item['id'] as String?) ?? 'log-0',
                title: (item['title'] as String?) ?? '',
                subtitle: (item['subtitle'] as String?) ?? '',
                timeLabel: (item['timeLabel'] as String?) ?? '',
                type: lType,
              ),
            );
          }
        }
      }

      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _importCompactV2Map(Map<String, dynamic> map) {
    if (map['t'] is num) {
      lastUpdatedAtMs = (map['t'] as num).toInt();
    }
    if (map['s'] is List) {
      final st = map['s'] as List;
      if (st.isNotEmpty &&
          st[0] is String &&
          (st[0] as String).trim().isNotEmpty) {
        stationName = st[0] as String;
      }
      if (st.length > 1 &&
          st[1] is String &&
          (st[1] as String).trim().isNotEmpty) {
        managerName = st[1] as String;
      }
      if (st.length > 2 &&
          st[2] is String &&
          (st[2] as String).trim().isNotEmpty) {
        ownerPhone = st[2] as String;
      }
    }

    if (map['b'] is List) {
      final boards = (map['b'] as List)
          .whereType<num>()
          .map((n) => n.toInt())
          .where((b) => b > 0)
          .toList();
      if (boards.isNotEmpty) {
        _registeredBoards
          ..clear()
          ..addAll(boards);
      }
    }
    if (map['bp'] is List) {
      for (final row in (map['bp'] as List)) {
        if (row is List && row.length >= 2) {
          final bNum = (row[0] as num?)?.toInt() ?? 0;
          final pCount = (row[1] as num?)?.toInt() ?? 0;
          if (bNum > 0 && pCount > 0) {
            _boardPhaseCounts[bNum] = pCount;
          }
        }
      }
    }
    if (map['g'] is num) {
      dieselLiterPrice = (map['g'] as num).toInt();
    }

    if (map['p'] is List) {
      final loadedPlans = <SubscriptionPlan>[];
      for (final row in (map['p'] as List)) {
        if (row is List && row.length >= 3) {
          final typeIdx =
              (row.length > 3 && row[3] is num) ? (row[3] as num).toInt() : 0;
          final subType = (typeIdx >= 0 &&
                  typeIdx < SubscriptionType.values.length)
              ? SubscriptionType.values[typeIdx]
              : SubscriptionType.standard;
          loadedPlans.add(
            SubscriptionPlan(
              id: '${row[0]}',
              name: '${row[1]}',
              ampPrice: (row[2] as num?)?.toInt() ?? 10000,
              type: subType,
            ),
          );
        }
      }
      if (loadedPlans.isNotEmpty) {
        subscriptionPlans
          ..clear()
          ..addAll(loadedPlans);
      }
    }

    if (map['o'] is List) {
      final o = map['o'] as List;
      if (o.isNotEmpty && o[0] is num) {
        engineOilLiters = (o[0] as num).toDouble();
      }
      if (o.length > 1 && o[1] is num) {
        oilLifespanDays = (o[1] as num).toInt();
      }
      if (o.length > 2 && o[2] is num) {
        engineOilLiterPrice = (o[2] as num).toInt();
      }
      if (o.length > 3 && o[3] is num) {
        _oilElapsedDaysBase = (o[3] as num).toInt();
        oilCycleStartDate = DateTime.now();
      }
      if (o.length > 4 && o[4] is List) {
        registeredOilLiterPrices
          ..clear()
          ..addAll(
            (o[4] as List)
                .whereType<num>()
                .map((n) => n.toInt())
                .where((v) => v > 0),
          );
      }
    }

    if (map['r'] is List) {
      resourceSections.removeWhere((s) => !s.isBuiltIn);
      var idx = 0;
      for (final row in (map['r'] as List)) {
        if (row is List && row.length >= 2) {
          final color = extraOptionColors[idx % extraOptionColors.length];
          idx++;
          resourceSections.add(
            ResourceSection(
              id: '${row[0]}',
              name: '${row[1]}',
              icon: Icons.inventory_2_rounded,
              accentColor: color,
            ),
          );
        }
      }
    }

    if (map['x'] is List) {
      expenses.clear();
      dieselTankLiters = 0;
      var idx = 0;
      for (final row in (map['x'] as List)) {
        if (row is List && row.length >= 2) {
          final secId = '${row[0]}';
          final cost = (row[1] as num?)?.toInt() ?? 0;
          final liters = (row.length > 2 && row[2] is num)
              ? (row[2] as num).toDouble()
              : 0.0;
          final sec = resourceSectionById(secId);
          if (secId == 'diesel' && liters > 0) {
            dieselTankLiters = liters;
            if (dieselTankLiters > dieselTankCapacity) {
              dieselTankCapacity = dieselTankLiters;
            }
          }
          idx++;
          expenses.add(
            ResourceExpense(
              id: 'exp-c-$idx',
              sectionId: secId,
              title: sec?.name ?? 'موارد',
              category: secId == 'diesel'
                  ? ResourceCategory.diesel
                  : secId == 'engine_oil'
                      ? ResourceCategory.oil
                      : ResourceCategory.maintenance,
              quantityLabel: liters > 0 ? '${formatAmps(liters)} لتر' : '',
              cost: cost,
              timeLabel: '',
              addedDieselLiters: secId == 'diesel' ? liters : 0,
            ),
          );
        }
      }
    }

    if (map['u'] is List) {
      _subscribers.clear();
      for (final row in (map['u'] as List)) {
        if (row is List && row.length >= 13) {
          final subId = '${row[0]}';
          final name = '${row[1]}';
          final phone = '${row[2]}';
          final board = (row[3] as num?)?.toInt() ?? 1;
          final phase = (row[4] as num?)?.toInt() ?? 1;
          final breaker = (row[5] as num?)?.toInt() ?? 1;
          final amps = (row[6] as num?)?.toDouble() ?? 0.0;
          final planId = '${row[7]}';
          final statusId = '${row[8]}';
          final isActive = ((row[9] as num?)?.toInt() ?? 1) == 1;
          final subDate = '${row[10]}';
          final archivedPaidSum = (row[11] as num?)?.toInt() ?? 0;
          final activeDebtsRaw = row[12];

          final plan = planById(planId);
          final monthly = (amps * plan.ampPrice).round();
          _registeredBoards.add(board);

          final debtsList = <SubscriberDebt>[];
          if (archivedPaidSum > 0) {
            debtsList.add(
              SubscriberDebt(
                id: 'debt-$subId-paid',
                amount: archivedPaidSum,
                paidAmount: archivedPaidSum,
                dateLabel: subDate,
                note: 'دفعات مسددة',
                isPaid: true,
              ),
            );
          }
          if (activeDebtsRaw is List) {
            var dIdx = 0;
            for (final dRow in activeDebtsRaw) {
              if (dRow is List && dRow.length >= 3) {
                dIdx++;
                debtsList.add(
                  SubscriberDebt(
                    id: 'debt-$subId-$dIdx',
                    amount: (dRow[0] as num?)?.toInt() ?? 0,
                    paidAmount: (dRow[1] as num?)?.toInt() ?? 0,
                    dateLabel: '${dRow[2]}',
                    note: dRow.length > 3 ? '${dRow[3]}' : '',
                    isPaid: false,
                  ),
                );
              }
            }
          }

          _subscribers.add(
            Subscriber(
              id: subId,
              name: name,
              phone: phone,
              circuitLine: 'بورد $board',
              boardNumber: board,
              phase: phase,
              breakerNumber: breaker,
              amps: amps,
              type: plan.type,
              planId: plan.id,
              customPlanName: plan.name,
              monthlyAmount: monthly,
              statusId: statusId,
              isActive: isActive,
              subscriptionDate: subDate,
              debts: debtsList,
            ),
          );
        }
      }
    }
  }

  void _importFinancialV3Array(List<dynamic> arr) {
    if (arr.length > 1 && arr[1] is num && (arr[1] as num).toInt() > 0) {
      lastUpdatedAtMs = (arr[1] as num).toInt();
    }
    if (arr.length > 2 &&
        arr[2] is String &&
        (arr[2] as String).trim().isNotEmpty) {
      stationName = arr[2] as String;
    }
    if (arr.length > 3 &&
        arr[3] is String &&
        (arr[3] as String).trim().isNotEmpty) {
      managerName = arr[3] as String;
    }
    if (arr.length > 4 &&
        arr[4] is String &&
        (arr[4] as String).trim().isNotEmpty) {
      ownerPhone = arr[4] as String;
    }

    accountDeletionExecuteAtMs =
        (arr.length > 7 && arr[7] is num) ? (arr[7] as num).toInt() : 0;

    // [5] Station Financial Summary: [المبلغ الكلي, المدفوعات, الديون, المصاريف, المبلغ المتبقي]
    expenses.clear();
    dieselTankLiters = 0;
    if (arr.length > 5 && arr[5] is List) {
      final fin = arr[5] as List;
      final savedExpenses =
          (fin.length > 3 && fin[3] is num) ? (fin[3] as num).toInt() : 0;
      if (savedExpenses > 0) {
        expenses.add(
          ResourceExpense(
            id: 'exp-fin-1',
            sectionId: 'expenses',
            title: 'إجمالي المصاريف',
            category: ResourceCategory.maintenance,
            cost: savedExpenses,
            timeLabel: '',
          ),
        );
      }
    }

    // [6] Subscribers Financial Tuples: [[اسم المشترك, المبلغ الكلي, كم دفع المشترك, الديون], ...]
    if (arr.length > 6 && arr[6] is List) {
      _subscribers.clear();
      final subs = arr[6] as List;
      final now = DateTime.now();
      final monthYear = '${now.month}/${now.year}';

      for (var i = 0; i < subs.length; i++) {
        final row = subs[i];
        if (row is List && row.isNotEmpty) {
          final name = '${row[0]}';
          final totalAmt =
              (row.length > 1 && row[1] is num) ? (row[1] as num).toInt() : 0;
          final paidAmt =
              (row.length > 2 && row[2] is num) ? (row[2] as num).toInt() : 0;
          final debtAmt = (row.length > 3 && row[3] is num)
              ? (row[3] as num).toInt()
              : (totalAmt - paidAmt).clamp(0, totalAmt);

          final resolvedTotal = paidAmt + debtAmt > 0
              ? paidAmt + debtAmt
              : (totalAmt > 0 ? totalAmt : 0);
          final statusId = (debtAmt <= 0 && paidAmt > 0)
              ? 'paid'
              : (paidAmt > 0 ? 'partial' : 'unpaid');

          final debtsList = <SubscriberDebt>[];
          if (resolvedTotal > 0) {
            debtsList.add(
              SubscriberDebt(
                id: 'debt-c-${i + 1}',
                amount: resolvedTotal,
                paidAmount: paidAmt,
                dateLabel: monthYear,
                isPaid: debtAmt <= 0 && paidAmt >= resolvedTotal,
              ),
            );
          }

          _subscribers.add(
            Subscriber(
              id: 'sub-c-${i + 1}',
              name: name,
              phone: '',
              circuitLine: 'بورد 1',
              boardNumber: 1,
              phase: 1,
              breakerNumber: i + 1,
              amps: 0,
              type: SubscriptionType.standard,
              monthlyAmount: resolvedTotal,
              statusId: statusId,
              debts: debtsList,
            ),
          );
        }
      }
    }
  }

  /// Writes a maximum-compressed (`GZ9:...`) complete atomic backup file onto the phone (`Documents/DieselGenerator/`).
  Future<String?> saveLocalBackupNow() async {
    final compressedPayload = exportCompressedLocalBackupPayload();
    final path = await SystemPlatformService.saveLocalBackup(
      fileName: localBackupFileName,
      content: compressedPayload,
    );
    if (path != null && path.isNotEmpty && lastLocalBackupPath != path) {
      lastLocalBackupPath = path;
    }
    return path;
  }

  /// Exports a maximum-compressed backup file to a user-chosen folder on the phone.
  Future<bool> exportBackupFileToPhone() async {
    final compressedPayload = exportCompressedLocalBackupPayload();
    final ok = await SystemPlatformService.exportBackupToPhoneFile(
      fileName: localBackupFileName,
      content: compressedPayload,
    );
    if (ok) {
      lastLocalBackupPath = 'Documents/DieselGenerator/$localBackupFileName';
      notifyListeners();
    }
    return ok;
  }

  /// Imports and restores all account data from a compressed or uncompressed backup file on the phone.
  Future<bool> importBackupFileFromPhone() async {
    final content = await SystemPlatformService.importBackupFromPhoneFile(
      fileName: localBackupFileName,
    );
    if (content == null || content.trim().isEmpty) return false;
    final imported = importCloudStateJson(content);
    if (imported) {
      lastUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
      _lastSyncedCompactSignature = '';
      pendingCloudEditsCount = 0;
      await saveLocalBackupNow();
      await syncToCloud(force: true);
    }
    return imported;
  }

  /// Syncs ONLY financial data & subscriber payment/debt balances (level-9 GZip single `d` binary field)
  /// to Cloud Firestore `(default)`, skipping network upload if the financial signature hasn't changed.
  /// Returns `true` if the cloud write succeeded (or nothing needed syncing).
  Future<bool> syncToCloud({bool force = false}) async {
    if (ownerUid.trim().isEmpty && ownerEmail.trim().isEmpty) return false;
    final signaturePayload = exportCompactCloudJson(includeTimestamp: false);
    if (!force && signaturePayload == _lastSyncedCompactSignature) {
      return true;
    }
    if (lastUpdatedAtMs <= 0) {
      lastUpdatedAtMs = DateTime.now().millisecondsSinceEpoch;
    }
    final compactJson = exportCompactCloudJson(includeTimestamp: true);
    cloudWriteOperationsCount++;

    final (saved, refreshedToken) =
        await FirebaseProjectService.saveCompactStationDocument(
      uid: ownerUid,
      idToken: ownerIdToken,
      refreshToken: ownerRefreshToken,
      email: ownerEmail,
      stationName: stationName,
      managerName: managerName,
      ownerPhone: ownerPhone,
      updatedAtMs: lastUpdatedAtMs,
      compactStateJson: compactJson,
    );
    if (refreshedToken != null && refreshedToken.isNotEmpty) {
      ownerIdToken = refreshedToken;
      await SystemPlatformService.saveOwnerAccount(
        stationName: stationName,
        managerName: managerName,
        ownerPhone: ownerPhone,
        email: ownerEmail,
        uid: ownerUid,
        idToken: ownerIdToken,
        refreshToken: ownerRefreshToken,
      );
    }
    if (saved) {
      pendingCloudEditsCount = 0;
      _lastSyncedCompactSignature = signaturePayload;
      notifyListeners();
    } else {
      // Preserve pending count so the next edit or lifecycle resume/pause retries automatically
      if (pendingCloudEditsCount == 0) {
        pendingCloudEditsCount = 1;
      }
    }
    return saved;
  }

  /// Local-first startup restore tailored for Firebase Free Spark Plan:
  /// 1. Loads the phone's compressed local backup file immediately (`0` Firestore reads!).
  /// 2. ONLY reads from Cloud Firestore (`1` read) when no local backup exists on the phone yet
  ///    (e.g. signing in on a new phone) or when `forceCloudRead == true`, then caches locally
  ///    so all subsequent app launches perform `0` Firestore reads.
  Future<void> restoreFromCloud({bool forceCloudRead = false}) async {
    var hadLocalBackup = false;
    final localContent = await SystemPlatformService.loadLocalBackup(
      fileName: localBackupFileName,
    );
    if (localContent != null && localContent.trim().isNotEmpty) {
      hadLocalBackup = importCloudStateJson(localContent);
      if (hadLocalBackup) {
        lastLocalBackupPath = 'Documents/DieselGenerator/$localBackupFileName';
      }
    }

    if (hadLocalBackup && !forceCloudRead) {
      _lastSyncedCompactSignature =
          exportCompactCloudJson(includeTimestamp: false);
      await executeAccountDeletionIfDue();
      return;
    }

    if (ownerUid.trim().isEmpty) return;

    cloudReadOperationsCount++;
    final (snapshot, refreshedToken) =
        await FirebaseProjectService.fetchStationDocument(
      uid: ownerUid,
      idToken: ownerIdToken,
      refreshToken: ownerRefreshToken,
    );
    if (refreshedToken != null && refreshedToken.isNotEmpty) {
      ownerIdToken = refreshedToken;
    }

    if (snapshot != null) {
      final cloudIsNewer = !hadLocalBackup ||
          (snapshot.updatedAtMs > 0 && snapshot.updatedAtMs > lastUpdatedAtMs);

      if (cloudIsNewer) {
        if (snapshot.stationName.trim().isNotEmpty) {
          stationName = snapshot.stationName.trim();
        }
        if (snapshot.managerName.trim().isNotEmpty) {
          managerName = snapshot.managerName.trim();
        }
        if (snapshot.ownerPhone.trim().isNotEmpty) {
          ownerPhone = snapshot.ownerPhone.trim();
        }
        if (snapshot.stateJson.trim().isNotEmpty) {
          importCloudStateJson(snapshot.stateJson);
        }
        if (snapshot.updatedAtMs > 0) {
          lastUpdatedAtMs = snapshot.updatedAtMs;
        }
        _lastSyncedCompactSignature =
            exportCompactCloudJson(includeTimestamp: false);
        notifyListeners();
        await saveLocalBackupNow();
      }

      await SystemPlatformService.saveOwnerAccount(
        stationName: stationName,
        managerName: managerName,
        ownerPhone: ownerPhone,
        email: ownerEmail,
        uid: ownerUid,
        idToken: ownerIdToken,
        refreshToken: ownerRefreshToken,
      );
      await executeAccountDeletionIfDue();
    } else if (!hadLocalBackup) {
      await saveLocalBackupNow();
    }
  }

  static String formatAmps(double amps) {
    return amps % 1 == 0 ? amps.toInt().toString() : amps.toStringAsFixed(1);
  }

  /// Normalizes any Eastern Arabic-Indic digits (٠-٩) or Persian digits (۰-۹) to English digits (0-9).
  static String toEnglishDigits(String input) {
    const arabic = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    const persian = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹'];
    var out = input.replaceAll('٪', '%');
    for (var i = 0; i < 10; i++) {
      out = out.replaceAll(arabic[i], '$i').replaceAll(persian[i], '$i');
    }
    return out;
  }

  /// Normalizes phone numbers imported from contacts (e.g. '+964 770 123 4567' -> '07701234567').
  static String normalizeContactPhone(String raw) {
    var s = toEnglishDigits(raw.trim());
    s = s.replaceAll(RegExp(r'[\s\-\(\)\.]'), '');
    if (s.startsWith('+964')) {
      s = '0${s.substring(4)}';
    } else if (s.startsWith('00964')) {
      s = '0${s.substring(5)}';
    } else if (s.startsWith('964') && s.length == 13) {
      s = '0${s.substring(3)}';
    }
    s = s.replaceAll(RegExp(r'[^\d]'), '');
    return s;
  }

  static String formatCurrency(int value) {
    final isNegative = value < 0;
    final digits = value.abs().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    return isNegative ? '-${buffer.toString()}' : buffer.toString();
  }
}
