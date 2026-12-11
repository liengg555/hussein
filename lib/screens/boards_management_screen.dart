import 'package:material_ui/material_ui.dart';
import '../models/generator_models.dart';
import '../theme/app_theme.dart';
import '../widgets/back_navigation.dart';

class BoardsManagementScreen extends StatelessWidget {
  final GeneratorController controller;

  const BoardsManagementScreen({super.key, required this.controller});

  Future<void> _showAddBoardDialog(BuildContext context) async {
    final phasesCtrl = TextEditingController(text: '3');
    final nextBoardNum = controller.availableBoards.isEmpty
        ? 1
        : controller.availableBoards.last + 1;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return EdgeSwipeBack(
          onBack: () => Navigator.of(ctx).maybePop(),
          child: StatefulBuilder(
            builder: (ctx, setDialogState) {
              final parsedPhases = int.tryParse(
                GeneratorController.toEnglishDigits(phasesCtrl.text.trim()),
              );
              final isReady = parsedPhases != null && parsedPhases > 0;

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
                          Expanded(
                            child: Text(
                              'إضافة بورد $nextBoardNum',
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
                      const SizedBox(height: 16),
                      const Text(
                        'عدد الفيزات',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 7),
                      SizedBox(
                        height: 48,
                        child: TextField(
                          controller: phasesCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setDialogState(() {}),
                          scrollPadding: EdgeInsets.zero,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                          cursorColor: AppColors.primaryBlue,
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: '3',
                            suffixText: 'فيز',
                            suffixStyle: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                            prefixIcon: const Icon(
                              Icons.electrical_services_rounded,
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
                              ? () {
                                  controller.addBoard(
                                    nextBoardNum,
                                    parsedPhases,
                                  );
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
                            'إضافة بورد',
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

  @override
  Widget build(BuildContext context) {
    return EdgeSwipeBack(
      onBack: () => Navigator.of(context).maybePop(),
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final boards = controller.availableBoards;

          return Scaffold(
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
                            'البوردات',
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
            floatingActionButtonLocation:
                FloatingActionButtonLocation.endFloat,
            floatingActionButton: SizedBox(
              width: 58,
              height: 58,
              child: FloatingActionButton(
                key: const ValueKey('add_board_fab'),
                onPressed: () => _showAddBoardDialog(context),
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                tooltip: 'إضافة بورد جديد',
                child: const Icon(Icons.add_rounded, size: 30),
              ),
            ),
            body: ListView.separated(
              padding: const EdgeInsets.fromLTRB(14, 16, 14, 96),
              itemCount: boards.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final boardNum = boards[index];
                final phases = controller.phasesForBoard(boardNum);
                final boardAmps = controller.ampsForBoard(boardNum);

                return Container(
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
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: Color(0xFF263854),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.dashboard_customize_rounded,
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
                                  'بورد $boardNum',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'عدد الفيزات: ${phases.length} فيز • ${GeneratorController.formatAmps(boardAmps)} أمبير',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            key: ValueKey('add_phase_board_$boardNum'),
                            onPressed: () =>
                                controller.addPhaseToBoard(boardNum),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primaryBlue,
                              side: BorderSide(
                                color: AppColors.primaryBlue
                                    .withValues(alpha: 0.55),
                              ),
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 17),
                            label: const Text(
                              'إضافة فيز',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: phases.map((p) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.scaffoldBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: const Color(0xFF253044),
                              ),
                            ),
                            child: Text(
                              'فيز $p',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
