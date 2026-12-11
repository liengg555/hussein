import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import 'engine_oil_screen.dart';

class StatisticsScreen extends StatelessWidget {
  final GeneratorController controller;

  const StatisticsScreen({super.key, required this.controller});

  static const List<Color> _boardColors = [
    AppColors.primaryBlue,
    AppColors.accentCyan,
    AppColors.successGreen,
    AppColors.warningAmber,
  ];

  @override
  Widget build(BuildContext context) {
    final collected = controller.totalCollectedRevenue;
    final remainingDebts = controller.totalRemainingRevenue;
    final expenses = controller.totalExpensesCost;
    final netRemainingAmount = controller.netVaultBalance;

    final totalAmps = controller.totalSubscribedAmps;
    final boards = controller.availableBoards;
    final oilRatio = controller.oilProgressRatio;
    final oilPercent = controller.oilProgressPercent;
    final oilZoneColor = EngineOilProgressBar.activeZoneColor(oilRatio);

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 30),
      children: [
        // 6 KPI Cards Grid (2 columns x 3 rows on phones)
        GridView(
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 240,
            mainAxisExtent: 98,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _StatKpiCard(
              title: 'إجمالي المشتركين',
              value: '${controller.activeSubscribersCount}',
              unit: 'مشترك فعال',
              icon: Icons.people_alt_rounded,
              accent: AppColors.primaryBlue,
            ),
            _StatKpiCard(
              title: 'مجموع الأمبيرات',
              value: GeneratorController.formatAmps(totalAmps),
              unit: 'أمبير مباع',
              icon: Icons.bolt_rounded,
              accent: AppColors.warningAmber,
            ),
            _StatKpiCard(
              title: 'المبالغ المحصلة',
              value: GeneratorController.formatCurrency(collected),
              unit: 'د.ع',
              icon: Icons.payments_rounded,
              accent: AppColors.successGreen,
            ),
            _StatKpiCard(
              title: 'الديون المتبقية',
              value: GeneratorController.formatCurrency(remainingDebts),
              unit: 'د.ع',
              icon: Icons.pending_actions_rounded,
              accent: AppColors.warningAmber,
            ),
            _StatKpiCard(
              title: 'المصاريف',
              value: GeneratorController.formatCurrency(expenses),
              unit: 'د.ع',
              icon: Icons.receipt_long_rounded,
              accent: AppColors.dangerRed,
            ),
            _StatKpiCard(
              title: 'المبلغ المتبقي',
              value: GeneratorController.formatCurrency(netRemainingAmount),
              unit: 'د.ع',
              icon: Icons.account_balance_wallet_rounded,
              accent: netRemainingAmount >= 0
                  ? AppColors.accentCyan
                  : AppColors.dangerRed,
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Engine Oil Card ('زيت المحرك') — opens EngineOilScreen on tap
        Material(
          color: AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => EngineOilScreen(controller: controller),
                ),
              );
            },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: controller.isOilChangeDue
                      ? AppColors.dangerRed.withValues(alpha: 0.55)
                      : AppColors.borderSubtle,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: oilZoneColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.oil_barrel_rounded,
                          color: oilZoneColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'زيت المحرك',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (controller.engineOilLiters > 0) ...[
                              const SizedBox(height: 2),
                              Text(
                                '${GeneratorController.formatAmps(controller.engineOilLiters)} لتر',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '$oilPercent%',
                        style: TextStyle(
                          color: oilZoneColor,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textMuted,
                        size: 20,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  EngineOilProgressBar(
                    progress: oilRatio,
                    height: 12,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${controller.oilElapsedDays} / ${controller.oilLifespanDays} يوم',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Flexible(
                        child: Text(
                          controller.oilLifespanDays <= 0
                              ? 'اضغط لإدخال اللترات والأيام'
                              : controller.isOilChangeDue
                                  ? 'حان موعد تبديل الزيت!'
                                  : 'متبقي ${controller.oilRemainingDays} يوم',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: controller.isOilChangeDue
                                ? AppColors.dangerRed
                                : AppColors.textSecondary,
                            fontSize: 12.5,
                            fontWeight: controller.isOilChangeDue
                                ? FontWeight.w800
                                : FontWeight.w600,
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
        const SizedBox(height: 14),

        // Boards Drawn Amperes Card ('البوردات')
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.dashboard_customize_rounded,
                      color: AppColors.primaryBlue,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Text(
                    'البوردات',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...List.generate(boards.length, (index) {
                final boardNum = boards[index];
                final boardAmps = controller.ampsForBoard(boardNum);
                final ratio = totalAmps <= 0
                    ? 0.0
                    : (boardAmps / totalAmps).clamp(0.0, 1.0);
                final color = _boardColors[index % _boardColors.length];

                return Padding(
                  padding: EdgeInsets.only(
                    bottom: index == boards.length - 1 ? 0 : 12,
                  ),
                  child: _BoardLoadRow(
                    boardLabel: 'بورد $boardNum',
                    ampsLabel:
                        '${GeneratorController.formatAmps(boardAmps)} أمبير',
                    ratio: ratio,
                    color: color,
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }
}

class _StatKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;
  final Color accent;

  const _StatKpiCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  unit,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BoardLoadRow extends StatelessWidget {
  final String boardLabel;
  final String ampsLabel;
  final double ratio;
  final Color color;

  const _BoardLoadRow({
    required this.boardLabel,
    required this.ampsLabel,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              boardLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              ampsLabel,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: AppColors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
