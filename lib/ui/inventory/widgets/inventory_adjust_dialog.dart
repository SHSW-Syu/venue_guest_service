import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';
import 'package:venue_guest_service/ui/inventory/view_models/inventory_adjust_view_model.dart';

import 'inventory_loss_bar.dart';
import 'inventory_override_confirm_bar.dart';
import 'inventory_override_seat_card.dart';
import 'inventory_override_zone_tabs.dart';
import 'inventory_summary_header.dart';

/// 閲覧モードまたは配布モード中の単品在庫カードから展開する在庫調整・特例配布ダイアログ
class InventoryAdjustDialog extends StatefulWidget {
  final VenueRepository repository;
  final String serviceKey;
  final String initialZone;

  const InventoryAdjustDialog({
    super.key,
    required this.repository,
    required this.serviceKey,
    required this.initialZone,
  });

  static Future<void> show(
    BuildContext context, {
    required VenueRepository repository,
    required String serviceKey,
    required String initialZone,
  }) {
    final Widget dialog = InventoryAdjustDialog(
      repository: repository,
      serviceKey: serviceKey,
      initialZone: initialZone,
    );
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'inventory_adjust_dialog',
      barrierColor: Colors.black.withValues(alpha: 0.32),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => dialog,
      transitionBuilder: (_, animation, _, child) {
        final Animation<double> curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<InventoryAdjustDialog> createState() => _InventoryAdjustDialogState();
}

class _InventoryAdjustDialogState extends State<InventoryAdjustDialog> {
  static const double _dialogWidth = 656.0;

  late final InventoryAdjustViewModel _viewModel;
  bool _isConfirmingDiscard = false;

  @override
  void initState() {
    super.initState();
    _viewModel = InventoryAdjustViewModel(
      repository: widget.repository,
      serviceKey: widget.serviceKey,
      initialZone: widget.initialZone,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  IconData _resolveServiceIcon(String key) => switch (key) {
    'Champagne' => Icons.wine_bar_outlined,
    'Snack' => Icons.local_cafe_outlined,
    'Gift' => Icons.card_giftcard_outlined,
    _ => Icons.analytics_outlined,
  };

  void _handleSeatStep(String seatId, int delta) {
    if (!_viewModel.tryStepSeat(seatId, delta)) {
      AppAlertPrompts.showPreviewStockLimitNotice(context);
    }
  }

  Future<void> _handleNonEligibleTap(
    VenueSeat seat,
    CustomerProfile guest,
  ) async {
    if (_viewModel.previewRemainingStock <= 0) {
      await AppAlertPrompts.showPreviewOutOfStockNotice(context);
      return;
    }

    if (_viewModel.baseRemainingStock <= 0) {
      await AppAlertPrompts.showUncommittedLossNotice(context);
      return;
    }

    final bool confirmed =
        await AppAlertPrompts.confirmNormalDistributionFromDialog(
          context,
          seatLabel: seat.displayLabel,
          customerName: guest.name,
          maxPerGuest: _viewModel.maxPerGuest,
        );
    if (confirmed && mounted) {
      _viewModel.distributeNormal(seat.seatId);
    }
  }

  Future<void> _confirmDiscardAndClose() async {
    if (_isConfirmingDiscard) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!_viewModel.hasPendingChanges) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    _isConfirmingDiscard = true;
    final bool confirmed =
        await AppAlertPrompts.confirmDiscardInventoryChanges(context);
    _isConfirmingDiscard = false;
    if (confirmed && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _handleCommitChanges() {
    if (!_viewModel.hasPendingChanges) return;
    _viewModel.commitChanges();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final Size screenSize = MediaQuery.sizeOf(context);
    final double topBarBottom =
        MediaQuery.paddingOf(context).top + kToolbarHeight;
    final double verticalMargin = screenSize.height >= 860
        ? (topBarBottom - 6.0).clamp(24.0, 80.0)
        : 24.0;
    final double dialogHeight = (screenSize.height - verticalMargin * 2).clamp(
      560.0,
      1020.0,
    );

    return ListenableBuilder(
      listenable: Listenable.merge([widget.repository, _viewModel]),
      builder: (context, _) {
        final String zone = _viewModel.filterZone;
        final int previewRemaining = _viewModel.previewRemainingStock;
        final bool hasPending = _viewModel.hasPendingChanges;

        return PopScope(
          canPop: !hasPending,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) {
              _confirmDiscardAndClose();
            }
          },
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                width: _dialogWidth,
                height: dialogHeight,
                margin: const EdgeInsets.symmetric(horizontal: 24),
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 22),
                decoration: BoxDecoration(
                  color: AppColors.cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 32,
                      offset: const Offset(0, 14),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InventorySummaryHeader(
                      serviceLabel: _viewModel.serviceLabel,
                      serviceIcon: _resolveServiceIcon(widget.serviceKey),
                      maxPerGuest: _viewModel.maxPerGuest,
                      total: _viewModel.totalStock,
                      baseDistributed: _viewModel.baseDistributedCount,
                      previewDistributed: _viewModel.previewDistributedCount,
                      baseOverrideCount: _viewModel.baseOverrideCount,
                      previewOverrideCount: _viewModel.previewOverrideCount,
                      baseLossCount: _viewModel.baseLossCount,
                      previewLossCount: _viewModel.previewLossCount,
                      baseRemaining: _viewModel.baseRemainingStock,
                      previewRemaining: previewRemaining,
                      hasPendingChanges: hasPending,
                      onClose: () => Navigator.of(context).maybePop(),
                    ),
                    const SizedBox(height: 12),
                    InventoryLossBar(
                      lossCount: _viewModel.previewLossCount,
                      remainingStock: previewRemaining,
                      onAdjustDelta: _viewModel.stageLossDelta,
                    ),
                    const Divider(height: 28, color: AppColors.borderLight),
                    InventoryOverrideZoneTabs(
                      selectedZone: zone,
                      allSeats: widget.repository.seats,
                      onZoneChanged: _viewModel.selectZone,
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _buildSeatGrid(
                        seats: _viewModel.seatsForZone(zone),
                        zoneAllowed: _viewModel.isZoneAllowed(zone),
                        previewRemaining: previewRemaining,
                      ),
                    ),
                    const SizedBox(height: 16),
                    InventoryOverrideConfirmBar(
                      hasStaged: hasPending,
                      confirmLabel: _viewModel.buildConfirmLabel(),
                      onClear: _viewModel.clearAll,
                      onConfirm: _handleCommitChanges,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSeatGrid({
    required List<VenueSeat> seats,
    required bool zoneAllowed,
    required int previewRemaining,
  }) {
    final bool canAddMore = previewRemaining > 0;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: GridView.builder(
        key: ValueKey<String>('seat_grid_${_viewModel.filterZone}'),
        padding: EdgeInsets.zero,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 9,
          crossAxisSpacing: 10,
          mainAxisExtent: 54,
        ),
        itemCount: seats.length,
        itemBuilder: (_, index) {
          final VenueSeat seat = seats[index];
          final CustomerProfile guest = _viewModel.getCustomer(seat.seatId);
          return InventoryOverrideSeatCard(
            seat: seat,
            guest: guest,
            distributedCount: _viewModel.countGuestService(guest),
            maxPerGuest: _viewModel.maxPerGuest,
            zoneAllowed: zoneAllowed,
            stagedCount: _viewModel.stagedCountOf(seat.seatId),
            lastDisplayCount: _viewModel.lastDisplayCountOf(seat.seatId),
            canAddMore: canAddMore,
            onStepDelta: (delta) => _handleSeatStep(seat.seatId, delta),
            onNonEligibleTap: () => _handleNonEligibleTap(seat, guest),
          );
        },
      ),
    );
  }
}