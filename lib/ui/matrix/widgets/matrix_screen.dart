import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';
import 'package:venue_guest_service/ui/inventory/widgets/inventory_adjust_dialog.dart';
import 'package:venue_guest_service/ui/matrix/view_models/matrix_view_model.dart';

import 'control/control_elastic_board.dart';
import 'matrix_zone_header.dart';
import 'overview/overview_board.dart';
import 'seat/seat_matrix_grid.dart';

/// 会場サービス管理のメイン画面骨格（在庫ボード・操作バー・座席マトリクスの統合配置）
class MatrixScreen extends StatelessWidget {
  final VenueRepository repository;
  final MatrixViewModel viewModel;

  const MatrixScreen({
    super.key,
    required this.repository,
    required this.viewModel,
  });

  Future<void> _handleResetDemoData(BuildContext context) async {
    final bool confirmed = await AppAlertPrompts.confirmResetDemoData(context);
    if (confirmed) {
      await viewModel.resetDemoData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([repository, viewModel]),
      builder: (context, _) {
        final bool hasActiveService = viewModel.activeServiceMode != null;

        return Scaffold(
          backgroundColor: AppColors.surfaceBg,
          appBar: AppBar(
            title: const Text('会場サービス管理', style: AppStyles.sectionTitle),
            titleSpacing: 24,
            actions: [
              _buildResetActionButton(context),
              const SizedBox(width: 24),
            ],
          ),
          body: Column(
            children: [
              OverviewBoard(
                inventory: repository.inventory,
                selectedZone: viewModel.selectedZone,
                onZoneChanged: viewModel.setZone,
                isServiceAllowed: viewModel.isServiceAllowedInSelectedZone,
                activeServiceKey: viewModel.activeServiceMode,
                isDistributingMode: hasActiveService && !viewModel.isCancelMode,
                isCancelingMode: hasActiveService && viewModel.isCancelMode,
                isOtherActionMode:
                    viewModel.isCheckInMode || viewModel.isSeatChangeMode,
                onOpenServiceAdjust: (serviceKey) => InventoryAdjustDialog.show(
                  context,
                  repository: repository,
                  serviceKey: serviceKey,
                  initialZone: viewModel.selectedZone,
                ),
              ),
              ControlElasticBoard(
                activeServiceMode: viewModel.activeServiceMode,
                isCancelMode: viewModel.isCancelMode,
                isCheckInMode: viewModel.isCheckInMode,
                isSeatChangeMode: viewModel.isSeatChangeMode,
                isServiceAllowed: viewModel.isServiceAllowedInSelectedZone,
                onToggleMode: viewModel.toggleServiceMode,
                onToggleCancelMode: viewModel.toggleCancelMode,
                onToggleCheckInMode: viewModel.toggleCheckInMode,
                onToggleSeatChangeMode: viewModel.toggleSeatChangeMode,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MatrixZoneHeader(
                        selectedZone: viewModel.selectedZone,
                        activeServiceMode: viewModel.activeServiceMode,
                        isCancelMode: viewModel.isCancelMode,
                        isCheckInMode: viewModel.isCheckInMode,
                        isSeatChangeMode: viewModel.isSeatChangeMode,
                        selectedSwapSeatId: viewModel.selectedSwapSeatId,
                        seats: repository.seats,
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: SizedBox(
                          width: double.infinity,
                          child: SingleChildScrollView(
                            child: SeatMatrixGrid(
                              repository: repository,
                              viewModel: viewModel,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildResetActionButton(BuildContext context) {
    return Center(
      child: OutlinedButton.icon(
        onPressed: () => _handleResetDemoData(context),
        icon: const Icon(
          Icons.restart_alt_rounded,
          size: 16,
          color: AppColors.slatePrimary,
        ),
        label: const Text(
          'データ初期化',
          style: TextStyle(
            fontSize: AppStyles.fontCaption,
            fontWeight: FontWeight.w600,
            color: AppColors.slatePrimary,
          ),
        ),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          minimumSize: const Size(0, 34),
          side: const BorderSide(color: AppColors.borderLight),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          backgroundColor: AppColors.subSurfaceBg,
        ),
      ),
    );
  }
}