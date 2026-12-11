import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/modals_and_sheets.dart';
import 'boards_management_screen.dart';
import 'edit_owner_account_screen.dart';
import 'pricing_settings_screen.dart';

class AccountScreen extends StatelessWidget {
  final GeneratorController controller;
  final VoidCallback onEditTariffTap;
  final VoidCallback onOpenHistoryTap;

  const AccountScreen({
    super.key,
    required this.controller,
    required this.onEditTariffTap,
    required this.onOpenHistoryTap,
  });

  void _openEditAccountScreen(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EditOwnerAccountScreen(controller: controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final netBalance = controller.netVaultBalance;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
      children: [
        // Station Profile Card
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primaryBlue, AppColors.primaryBlueDark],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.bolt_rounded,
                  color: Colors.white,
                  size: 32,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.stationName,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'الإدارة: ${controller.managerName}',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                    if (controller.ownerPhone.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'الهاتف: ${controller.ownerPhone}',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    if (controller.ownerEmail.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        controller.ownerEmail,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('edit_station_profile_btn'),
                tooltip: 'تعديل الحساب',
                onPressed: () => _openEditAccountScreen(context),
                icon: const Icon(
                  Icons.edit_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Financial Cashbox Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF101929), Color(0xFF0B1018)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primaryBlue.withValues(alpha: 0.35),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'صافي صندوق المحطة الحالي',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${GeneratorController.formatCurrency(netBalance)} د.ع',
                style: TextStyle(
                  color: netBalance >= 0
                      ? AppColors.textPrimary
                      : AppColors.warningAmber,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(height: 1, color: AppColors.borderSubtle),
              ),
              Row(
                children: [
                  Expanded(
                    child: _VaultStatItem(
                      label: 'إجمالي الجباية المستلمة',
                      value:
                          '${GeneratorController.formatCurrency(controller.totalCollectedRevenue)} د.ع',
                      color: AppColors.successGreen,
                    ),
                  ),
                  Expanded(
                    child: _VaultStatItem(
                      label: 'إجمالي مصاريف الموارد',
                      value:
                          '${GeneratorController.formatCurrency(controller.totalExpensesCost)} د.ع',
                      color: AppColors.dangerRed,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 1. Standalone Card: 'سعر الأمبير' (NO numbers shown)
        _AccountActionCard(
          cardKey: const ValueKey('account_ampere_pricing_card'),
          icon: Icons.bolt_rounded,
          iconColor: AppColors.primaryBlue,
          title: 'سعر الأمبير',
          subtitle: 'أنواع الاشتراكات وسعر الأمبير لكل اشتراك',
          actionButtonKey: const ValueKey('account_edit_pricing_btn'),
          actionLabel: 'تعديل',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PricingSettingsScreen(
                  controller: controller,
                  mode: PricingSectionMode.ampereOnly,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // 2. Standalone Card: 'سعر الكاز وزيت المحرك' (NO numbers shown)
        _AccountActionCard(
          cardKey: const ValueKey('account_fuel_oil_pricing_card'),
          icon: Icons.local_gas_station_rounded,
          iconColor: AppColors.warningAmber,
          title: 'سعر الكاز وزيت المحرك',
          subtitle: 'تحديد سعر لتر الكاز وسعر لتر زيت المحرك',
          actionButtonKey: const ValueKey('account_edit_fuel_oil_btn'),
          actionLabel: 'تعديل',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PricingSettingsScreen(
                  controller: controller,
                  mode: PricingSectionMode.fuelAndOilOnly,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // 3. Standalone Card: 'البورد' (completely separate from the settings list)
        _AccountActionCard(
          cardKey: const ValueKey('account_boards_tile'),
          icon: Icons.dashboard_customize_rounded,
          iconColor: AppColors.accentCyan,
          title: 'البورد',
          subtitle: 'إدارة البوردات وعدد الفيزات وإضافة بوردات جديدة',
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => BoardsManagementScreen(controller: controller),
              ),
            );
          },
        ),
        const SizedBox(height: 14),

        // Backup, Notifications Permission Settings, App Rating & Activity Logs
        Material(
          color: AppColors.surfaceCard,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          child: Column(
            children: [
              ListTile(
                onTap: () async {
                  await controller.saveLocalBackupNow();
                  final synced = await controller.syncToCloud(force: true);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        synced
                            ? 'تمت مزامنة البيانات المالية مع السحابة بنجاح'
                            : 'تعذر الاتصال بالسحابة حالياً، البيانات محفوظة في الهاتف',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                leading: Icon(
                  controller.pendingCloudEditsCount == 0
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_upload_rounded,
                  color: controller.pendingCloudEditsCount == 0
                      ? AppColors.successGreen
                      : AppColors.warningAmber,
                ),
                title: const Text(
                  'المزامنة السحابية',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  controller.pendingCloudEditsCount == 0
                      ? 'جميع البيانات متزامنة • اضغط للمزامنة اليدوية'
                      : 'بانتظار المزامنة (${controller.pendingCloudEditsCount} تعديلات) • اضغط للحفظ الآن',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.sync_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              ListTile(
                onTap: () async {
                  await controller.saveLocalBackupNow();
                  final exported = await controller.exportBackupFileToPhone();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        exported
                            ? 'تم حفظ ملف النسخة الاحتياطية في الهاتف بنجاح'
                            : 'تم تحديث النسخة الاحتياطية التلقائية في مجلد Documents/DieselGenerator',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                leading: const Icon(
                  Icons.backup_rounded,
                  color: AppColors.successGreen,
                ),
                title: const Text(
                  'حفظ نسخة احتياطية في الهاتف',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'حفظ تلقائي في Documents/DieselGenerator • اضغط لحفظ ملف إضافي',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.download_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              ListTile(
                onTap: () async {
                  await controller.saveLocalBackupNow();
                  final synced = await controller.syncToCloud(force: true);
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        synced
                            ? 'تمت مزامنة البيانات المالية مع السحابة بنجاح'
                            : 'تعذر الاتصال بالسحابة حالياً، البيانات محفوظة في الهاتف',
                      ),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
                leading: Icon(
                  controller.pendingCloudEditsCount == 0
                      ? Icons.cloud_done_rounded
                      : Icons.cloud_upload_rounded,
                  color: controller.pendingCloudEditsCount == 0
                      ? AppColors.successGreen
                      : AppColors.warningAmber,
                ),
                title: const Text(
                  'المزامنة السحابية',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  controller.pendingCloudEditsCount == 0
                      ? 'جميع البيانات متزامنة • اضغط للمزامنة اليدوية'
                      : 'بانتظار المزامنة (${controller.pendingCloudEditsCount} تعديلات) • اضغط للحفظ الآن',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.sync_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              ListTile(
                onTap: () async {
                  final restored = await controller.importBackupFileFromPhone();
                  if (!context.mounted) return;
                  if (restored) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'تمت استعادة جميع بيانات النسخة الاحتياطية بنجاح',
                        ),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
                leading: const Icon(
                  Icons.settings_backup_restore_rounded,
                  color: AppColors.accentCyan,
                ),
                title: const Text(
                  'استعادة نسخة احتياطية من الهاتف',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'استرجاع كافة بيانات المشتركين والديون والموارد من ملف محفوظ',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.upload_file_rounded,
                  color: AppColors.textMuted,
                  size: 20,
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              ListTile(
                onTap: () => controller.openNotificationSettings(),
                leading: Icon(
                  Icons.notifications_active_rounded,
                  color: controller.notificationPermissionGranted
                      ? AppColors.successGreen
                      : AppColors.dangerRed,
                ),
                title: const Text(
                  'طلب إعطاء إذن الإشعارات',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  controller.notificationPermissionGranted
                      ? 'الإشعارات مفعّلة • اضغط لفتح إعدادات الإشعارات'
                      : 'اضغط للانتقال إلى إعدادات الهاتف وتفعيل الإشعارات',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.open_in_new_rounded,
                  color: AppColors.textMuted,
                  size: 19,
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              ListTile(
                onTap: () => AppModals.showAppRatingDialog(context, controller),
                leading: const Icon(
                  Icons.star_rounded,
                  color: AppColors.warningAmber,
                ),
                title: const Text(
                  'تقييم التطبيق',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: const Text(
                  'قيّم التطبيق على المتجر وشاركنا رأيك',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ),
              const Divider(height: 1, color: AppColors.borderSubtle),
              ListTile(
                onTap: onOpenHistoryTap,
                leading: const Icon(
                  Icons.history_rounded,
                  color: AppColors.primaryBlue,
                ),
                title: const Text(
                  'سجل العمليات والحركات الكامل',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  '${controller.logs.length} حركة مسجلة في النظام',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 12,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AccountActionCard extends StatelessWidget {
  final Key? cardKey;
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Key? actionButtonKey;
  final String? actionLabel;
  final VoidCallback onTap;

  const _AccountActionCard({
    this.cardKey,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    this.actionButtonKey,
    this.actionLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      key: cardKey,
      color: AppColors.surfaceCard,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (actionLabel != null)
                TextButton.icon(
                  key: actionButtonKey,
                  onPressed: onTap,
                  icon: const Icon(Icons.edit_rounded, size: 16),
                  label: Text(actionLabel!),
                )
              else
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VaultStatItem extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _VaultStatItem({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 14,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
