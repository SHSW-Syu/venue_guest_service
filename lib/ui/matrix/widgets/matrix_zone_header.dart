import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 座席マトリクス上部のエリア見出しおよび現在モード案内カプセルバー（等濃度クロスディゾルブ仕様）
class MatrixZoneHeader extends StatelessWidget {
  final String selectedZone;
  final String? activeServiceMode;
  final bool isCancelMode;
  final bool isCheckInMode;
  final bool isSeatChangeMode;
  final String? selectedSwapSeatId;
  final List<VenueSeat> seats;

  const MatrixZoneHeader({
    super.key,
    required this.selectedZone,
    required this.activeServiceMode,
    required this.isCancelMode,
    required this.isCheckInMode,
    required this.isSeatChangeMode,
    required this.selectedSwapSeatId,
    required this.seats,
  });

  static const double _zoneHeaderHeight = 26.0;
  static const double _modeBadgeHeight = 26.0;
  static const Duration _badgeAnimDuration = Duration(milliseconds: 260);
  static const Duration _dissolveDuration = Duration(milliseconds: 160);

  static const StrutStyle _badgeStrut = StrutStyle(
    fontSize: AppStyles.fontCaption,
    height: 1.15,
    forceStrutHeight: true,
  );

  String _buildSeatChangeGuide() {
    final String? sourceSeatId = selectedSwapSeatId;
    if (sourceSeatId == null) {
      return '変更元の座席をタップ';
    }

    final String sourceZone = sourceSeatId.split('-').first;
    String seatNum = VenueSeat.extractSeatNumber(sourceSeatId);
    for (final seat in seats) {
      if (seat.seatId == sourceSeatId) {
        seatNum = seat.displayLabel;
        break;
      }
    }

    if (sourceZone == selectedZone) {
      return '$seatNum 選択中 → 変更先をタップ';
    }

    final String shortZoneName = switch (MembershipTier.fromZoneKey(
      sourceZone,
    )) {
      MembershipTier.vvip => '貴賓',
      MembershipTier.vip => '優待',
      MembershipTier.general => '一般',
    };
    return '$shortZoneName $seatNum 選択中 → 変更先をタップ';
  }

  @override
  Widget build(BuildContext context) {
    final bool isDistributing = activeServiceMode != null;
    final bool isCanceling = isDistributing && isCancelMode;
    final MembershipTier currentTier = MembershipTier.fromZoneKey(selectedZone);

    final Color badgeColor = isCanceling
        ? AppColors.alertText
        : (isDistributing
              ? AppColors.accentBlue
              : (isCheckInMode
                    ? AppColors.checkInMode
                    : (isSeatChangeMode
                          ? AppColors.seatChangeMode
                          : currentTier.themeColor)));

    final String modeTitle = isCanceling
        ? '取消モード'
        : (isDistributing
              ? '配布モード'
              : (isCheckInMode
                    ? '受付モード'
                    : (isSeatChangeMode ? '席替モード' : '閲覧モード')));

    final String actionGuide = isCanceling
        ? '座席タップで１件取消'
        : (isDistributing
              ? '座席タップで１件追加'
              : (isCheckInMode
                    ? '座席タップで入場受付'
                    : (isSeatChangeMode
                          ? _buildSeatChangeGuide()
                          : '座席タップで詳細表示')));

    return SizedBox(
      height: _zoneHeaderHeight,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          AnimatedSwitcher(
            duration: _dissolveDuration,
            switchInCurve: Curves.easeOutQuad,
            switchOutCurve: Curves.easeOutQuad,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.centerLeft,
              children: [
                if (previousChildren.isNotEmpty) previousChildren.last,
                ?currentChild,
              ],
            ),
            transitionBuilder: (child, animation) =>
                FadeTransition(opacity: animation, child: child),
            child: Text(
              currentTier.seatZoneLabel,
              key: ValueKey(currentTier.seatZoneLabel),
              style: AppStyles.pageTitle,
            ),
          ),
          AnimatedContainer(
            duration: _badgeAnimDuration,
            curve: Curves.easeOutCubic,
            height: _modeBadgeHeight,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(_modeBadgeHeight / 2),
              boxShadow: [
                BoxShadow(
                  color: badgeColor.withValues(alpha: 0.22),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildBadgeTextSwitcher(
                  text: modeTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: AppStyles.fontCaption,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.3,
                  ),
                ),
                Container(
                  width: 1,
                  height: 11,
                  margin: const EdgeInsets.symmetric(horizontal: 9),
                  color: Colors.white.withValues(alpha: 0.40),
                ),
                ClipRect(
                  child: AnimatedSize(
                    duration: _badgeAnimDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    child: _buildBadgeTextSwitcher(
                      text: actionGuide,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: AppStyles.fontCaption,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeTextSwitcher({
    required String text,
    required TextStyle style,
  }) {
    return AnimatedSwitcher(
      duration: _dissolveDuration,
      switchInCurve: Curves.easeOutQuad,
      switchOutCurve: Curves.easeOutQuad,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (previousChildren.isNotEmpty)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Align(
                alignment: Alignment.centerLeft,
                child: previousChildren.last,
              ),
            ),
          ?currentChild,
        ],
      ),
      transitionBuilder: (child, animation) =>
          FadeTransition(opacity: animation, child: child),
      child: Text(
        text,
        key: ValueKey(text),
        maxLines: 1,
        softWrap: false,
        strutStyle: _badgeStrut,
        style: style,
      ),
    );
  }
}