import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';
import 'package:venue_guest_service/ui/matrix/view_models/matrix_view_model.dart';
import 'package:venue_guest_service/ui/profile/widgets/profile_screen.dart';

import 'seat_cell.dart';
import 'seat_ghost_cell.dart';
import 'seat_stage_header.dart';

/// 会場座席マトリクス本体（行・通路ブロック構築および受付／席替／配布／取消／詳細遷移ハンドリング）
class SeatMatrixGrid extends StatelessWidget {
  final VenueRepository repository;
  final MatrixViewModel viewModel;

  const SeatMatrixGrid({
    super.key,
    required this.repository,
    required this.viewModel,
  });

  static const Duration _zoneSwitchDuration = Duration(milliseconds: 340);

  String _resolveSeatDisplayLabel(String seatId) {
    for (final seat in repository.seats) {
      if (seat.seatId == seatId) return seat.displayLabel;
    }
    return VenueSeat.extractSeatNumber(seatId);
  }

  String _ghostZoneLabel(String zoneCode) =>
      switch (MembershipTier.fromZoneKey(zoneCode)) {
        MembershipTier.vvip => '貴賓席',
        MembershipTier.vip => '優待席',
        MembershipTier.general => '一般席',
      };

  Future<void> _handleSeatChangeTap(
    BuildContext context,
    String seatId,
    String displayLabel,
  ) async {
    final String? sourceSeatId = viewModel.selectedSwapSeatId;
    if (sourceSeatId == null || sourceSeatId == seatId) {
      viewModel.toggleSwapSourceSeat(seatId);
      return;
    }

    final String sourceZone = sourceSeatId.split('-').first;
    final String targetZone = seatId.split('-').first;
    final bool confirmed = await AppAlertPrompts.confirmSeatSwap(
      context,
      sourceZoneLabel: MembershipTier.fromZoneKey(sourceZone).seatZoneLabel,
      sourceSeatLabel: _resolveSeatDisplayLabel(sourceSeatId),
      sourceCustomerName: repository.getCustomer(sourceSeatId).name,
      targetZoneLabel: MembershipTier.fromZoneKey(targetZone).seatZoneLabel,
      targetSeatLabel: displayLabel,
      targetCustomerName: repository.getCustomer(seatId).name,
      isCrossZone: sourceZone != targetZone,
    );
    if (confirmed) viewModel.confirmSeatSwap(seatId);
  }

  Future<void> _handleCancelServiceTap(
    BuildContext context,
    String seatId,
    String displayLabel,
  ) async {
    final String? mode = viewModel.activeServiceMode;
    if (mode == null) return;

    final customer = repository.getCustomer(seatId);
    final ServiceRecord? target = customer.serviceLogs
        .where((r) => r.serviceKey == mode)
        .lastOrNull;
    if (target == null) return;

    final bool confirmed = await AppAlertPrompts.confirmRevokeService(
      context,
      seatLabel: displayLabel,
      customerName: customer.name,
      serviceLabel: repository.getServiceLabel(mode),
      rawTimestamp: target.timestamp,
      isOverride: target.isOverride,
    );
    if (confirmed) viewModel.cancelLastService(seatId);
  }

  Future<void> _handleSeatTap({
    required BuildContext context,
    required String seatId,
    required String displayLabel,
    required bool isDistributing,
    required bool isCanceling,
    required bool canCancelService,
  }) async {
    if (viewModel.isCheckInMode) {
      final customer = repository.getCustomer(seatId);
      if (!customer.isCheckedIn) {
        viewModel.checkInSeat(seatId);
        return;
      }
      final bool confirmed = await AppAlertPrompts.confirmCancelCheckIn(
        context,
        seatLabel: displayLabel,
        customerName: customer.name,
        rawCheckInTime: customer.checkInTime,
      );
      if (confirmed) viewModel.cancelCheckInSeat(seatId);
      return;
    }
    if (viewModel.isSeatChangeMode) {
      await _handleSeatChangeTap(context, seatId, displayLabel);
      return;
    }
    if (isCanceling) {
      if (canCancelService) {
        await _handleCancelServiceTap(context, seatId, displayLabel);
      }
      return;
    }
    if (isDistributing) {
      final String mode = viewModel.activeServiceMode!;
      final DistributeResult result = viewModel.distributeService(seatId);
      final String label = repository.getServiceLabel(mode);
      if (result == DistributeResult.limitReached) {
        await AppAlertPrompts.showLimitReachedNotice(
          context,
          seatLabel: displayLabel,
          serviceLabel: label,
          maxLimit: repository.getServiceLimit(mode),
        );
      } else if (result == DistributeResult.outOfStock) {
        await AppAlertPrompts.showOutOfStockNotice(context, serviceLabel: label);
      }
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ProfileScreen(seatId: seatId, repository: repository),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String zone = viewModel.selectedZone;
    final List<SeatTheaterRowLayout> allRows = SeatTheaterRowLayout.buildRows(
      repository.seats,
    );
    final List<SeatTheaterRowLayout> targetRows = [
      for (final row in allRows)
        if (row.containsZone(zone)) row,
    ];
    final List<SeatTheaterRowLayout> precedingRows = targetRows.isEmpty
        ? const []
        : [
            for (final row in allRows)
              if (row.rowOrder < targetRows.first.rowOrder) row,
          ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final SeatTheaterMetrics m = SeatTheaterRowLayout.resolveMetrics(
          allRows: allRows,
          availableWidth: constraints.maxWidth,
        );
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: m.needsHorizontalScroll
              ? null
              : const NeverScrollableScrollPhysics(),
          child: AnimatedSwitcher(
            duration: _zoneSwitchDuration,
            switchInCurve: Curves.easeInOutSine,
            switchOutCurve: Curves.easeInOutSine,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.topLeft,
              children: [...previousChildren, ?currentChild],
            ),
            child: Column(
              key: ValueKey(zone),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SeatStageHeader(
                  stageWidth: m.stageWidth,
                  wingLineWidth: 48.0 * m.scale,
                  precedingRows: precedingRows,
                ),
                const SizedBox(height: 14),
                for (final row in targetRows) _buildTheaterRow(context, row, m),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTheaterRow(
    BuildContext context,
    SeatTheaterRowLayout row,
    SeatTheaterMetrics m,
  ) {
    final List<List<VenueSeat>> blocks = row.orderedBlocks;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRowLetterBadge(row.rowCode),
          const SizedBox(width: SeatTheaterRowLayout.rowBadgeGap),
          for (int b = 0; b < blocks.length; b++) ...[
            if (b > 0) SizedBox(width: m.aisleWidth),
            _buildSeatBlock(context, blocks[b], m),
          ],
        ],
      ),
    );
  }

  Widget _buildRowLetterBadge(String rowLetter) {
    final Color themeColor = AppColors.getZoneColor(viewModel.selectedZone);
    final Color badgeBg = Color.alphaBlend(
      themeColor.withValues(alpha: 0.10),
      AppColors.surfaceBg,
    );
    final Color badgeBorder = Color.alphaBlend(
      themeColor.withValues(alpha: 0.25),
      AppColors.surfaceBg,
    );

    return AnimatedContainer(
      duration: _zoneSwitchDuration,
      curve: Curves.easeInOutSine,
      width: SeatTheaterRowLayout.rowBadgeWidth,
      height: 36,
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: badgeBorder),
      ),
      alignment: Alignment.center,
      child: TweenAnimationBuilder<Color?>(
        duration: _zoneSwitchDuration,
        curve: Curves.easeInOutSine,
        tween: ColorTween(end: themeColor),
        builder: (_, animatedColor, _) => Text(
          rowLetter,
          style: TextStyle(
            fontSize: AppStyles.fontSub,
            fontWeight: FontWeight.w800,
            color: animatedColor ?? themeColor,
            height: 1.0,
          ),
        ),
      ),
    );
  }

  Widget _buildSeatBlock(
    BuildContext context,
    List<VenueSeat> seats,
    SeatTheaterMetrics m,
  ) {
    final String zone = viewModel.selectedZone;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < seats.length; i++) ...[
          if (i > 0)
            SizedBox(
              width: (seats[i - 1].isWideVvip && seats[i].isWideVvip)
                  ? m.vvipTableGap
                  : m.stdSeatGap,
            ),
          seats[i].zoneCode == zone
              ? _buildInteractiveCell(context, seats[i], m)
              : _buildGhostCell(seats[i], m),
        ],
      ],
    );
  }

  Widget _buildGhostCell(VenueSeat seat, SeatTheaterMetrics m) {
    final bool isSelected =
        viewModel.isSeatChangeMode &&
        viewModel.selectedSwapSeatId == seat.seatId;
    return SeatGhostCell(
      displayLabel: seat.displayLabel,
      zoneLabel: _ghostZoneLabel(seat.zoneCode),
      width: seat.isWideVvip ? m.vvipSeatWidth : m.stdSeatWidth,
      isSelectedForSeatChange: isSelected,
      onTap: isSelected
          ? () => viewModel.toggleSwapSourceSeat(seat.seatId)
          : null,
    );
  }

  Widget _buildInteractiveCell(
    BuildContext context,
    VenueSeat seat,
    SeatTheaterMetrics m,
  ) {
    final customer = repository.getCustomer(seat.seatId);
    final String? active = viewModel.activeServiceMode;
    final bool isDist = active != null;
    final bool isCancel = isDist && viewModel.isCancelMode;
    final int count = active == null
        ? 0
        : customer.serviceLogs.where((e) => e.serviceKey == active).length;
    final bool canCancel = isCancel && count > 0;

    return SeatCell(
      displayLabel: seat.displayLabel,
      zoneKey: seat.zoneCode,
      customer: customer,
      activeServiceKey: active,
      isDistributing: isDist,
      isCanceling: isCancel,
      isServiceLimitReached:
          active != null && count >= repository.getServiceLimit(active),
      canCancelService: canCancel,
      isCheckInMode: viewModel.isCheckInMode,
      isSeatChangeMode: viewModel.isSeatChangeMode,
      isSelectedForSeatChange:
          viewModel.isSeatChangeMode &&
          viewModel.selectedSwapSeatId == seat.seatId,
      width: seat.isWideVvip ? m.vvipSeatWidth : m.stdSeatWidth,
      isWideVvip: seat.isWideVvip,
      onTap: () => _handleSeatTap(
        context: context,
        seatId: seat.seatId,
        displayLabel: seat.displayLabel,
        isDistributing: isDist,
        isCanceling: isCancel,
        canCancelService: canCancel,
      ),
    );
  }
}