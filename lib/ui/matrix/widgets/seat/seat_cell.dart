import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/gender_avatar.dart';

import 'seat_service_icons_row.dart';

/// 座席マトリクス内の個別ゲスト座席セル（モード連動枠色・入場ドット・注意事項バッジ・配布アイコン列）
class SeatCell extends StatelessWidget {
  final String displayLabel;
  final String zoneKey;
  final CustomerProfile customer;
  final String? activeServiceKey;
  final bool isDistributing;
  final bool isCanceling;
  final bool isServiceLimitReached;
  final bool canCancelService;
  final bool isCheckInMode;
  final bool isSeatChangeMode;
  final bool isSelectedForSeatChange;
  final double width;
  final bool isWideVvip;
  final VoidCallback onTap;

  const SeatCell({
    super.key,
    required this.displayLabel,
    required this.zoneKey,
    required this.customer,
    this.activeServiceKey,
    required this.isDistributing,
    this.isCanceling = false,
    this.isServiceLimitReached = false,
    this.canCancelService = false,
    this.isCheckInMode = false,
    this.isSeatChangeMode = false,
    this.isSelectedForSeatChange = false,
    this.width = 80.0,
    this.isWideVvip = false,
    required this.onTap,
  });

  static const double _cellHeight = 90.0;
  static const double _cellRadius = 12.0;
  static const double _cornerTop = 8.0;
  static const double _cornerSide = 5.5;
  static const double _cornerSlotSize = 16.0;
  static const double _checkInDotSize = 12.0;
  static const double _cautionRingSize = 12.6;

  static const Duration _stateAnimDuration = Duration(milliseconds: 420);
  static const Duration _iconAnimDuration = Duration(milliseconds: 300);

  ({Color bgColor, Color borderColor}) _resolveCellColors(
    Color zoneThemeColor,
  ) {
    if (isCanceling) {
      return (
        bgColor: canCancelService ? AppColors.cardBg : AppColors.cancelModeLight,
        borderColor: canCancelService
            ? AppColors.alertText
            : AppColors.cancelModeBorder,
      );
    }
    if (isDistributing) {
      return (
        bgColor: isServiceLimitReached
            ? AppColors.accentBlueLight
            : AppColors.cardBg,
        borderColor: isServiceLimitReached
            ? AppColors.accentBlueBorder
            : AppColors.accentBlue,
      );
    }
    if (isCheckInMode) {
      return (
        bgColor: customer.isCheckedIn
            ? AppColors.checkInModeLight
            : AppColors.cardBg,
        borderColor: customer.isCheckedIn
            ? AppColors.checkInModeBorder
            : AppColors.checkInMode,
      );
    }
    if (isSeatChangeMode) {
      return (
        bgColor: isSelectedForSeatChange
            ? AppColors.seatChangeModeLight
            : AppColors.cardBg,
        borderColor: isSelectedForSeatChange
            ? AppColors.seatChangeModeBorder
            : AppColors.seatChangeMode,
      );
    }
    return (
      bgColor: AppColors.cardBg,
      borderColor: Color.alphaBlend(
        zoneThemeColor.withValues(alpha: 0.38),
        AppColors.cardBg,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isCancelDisabled = isCanceling && !canCancelService;
    final bool isAnyActionMode =
        isDistributing || isCanceling || isCheckInMode || isSeatChangeMode;
    final Color zoneThemeColor = AppColors.getZoneColor(zoneKey);
    final cellColors = _resolveCellColors(zoneThemeColor);

    final Color dotColor = isCheckInMode
        ? AppColors.checkInMode
        : Color.alphaBlend(
            zoneThemeColor.withValues(alpha: isAnyActionMode ? 0.35 : 0.85),
            cellColors.bgColor,
          );
    final double shadowAlpha = isAnyActionMode
        ? 0.0
        : (isWideVvip ? 0.08 : 0.04);

    return MouseRegion(
      cursor: isCancelDisabled
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedContainer(
              duration: _stateAnimDuration,
              curve: Curves.easeInOutSine,
              width: width,
              height: _cellHeight,
              padding: const EdgeInsets.only(top: 8.5, bottom: 4.5),
              decoration: BoxDecoration(
                color: cellColors.bgColor,
                border: Border.all(color: cellColors.borderColor, width: 2),
                borderRadius: BorderRadius.circular(_cellRadius),
                boxShadow: [
                  BoxShadow(
                    color: zoneThemeColor.withValues(alpha: shadowAlpha),
                    blurRadius: isWideVvip ? 6 : 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 36,
                    child: Center(
                      child: AnimatedSwitcher(
                        duration: _iconAnimDuration,
                        child: GenderAvatar(
                          key: ValueKey(customer.gender),
                          gender: customer.gender,
                          size: 36,
                          color: zoneThemeColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 15,
                    child: Center(
                      child: Text(
                        displayLabel,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: AppStyles.fontSub,
                          height: 1.0,
                          letterSpacing: 0.3,
                          color: zoneThemeColor,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 16,
                    child: Center(
                      child: SeatServiceIconsRow(
                        customerCode: customer.customerCode,
                        serviceLogs: customer.serviceLogs,
                        activeServiceKey: activeServiceKey,
                        isDistributing: isDistributing,
                        isCanceling: isCanceling,
                        isAnyActionMode: isAnyActionMode,
                        isWideVvip: isWideVvip,
                        zoneThemeColor: zoneThemeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _buildCheckInDot(customer.isCheckedIn, dotColor),
            _buildCornerBadges(isAnyActionMode, zoneThemeColor),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckInDot(bool isCheckedIn, Color dotColor) {
    return Positioned(
      top: _cornerTop,
      left: _cornerSide,
      child: IgnorePointer(
        child: SizedBox(
          width: _cornerSlotSize,
          height: _cornerSlotSize,
          child: Center(
            child: AnimatedScale(
              scale: isCheckedIn ? 1.0 : 0.4,
              duration: _stateAnimDuration,
              curve: Curves.easeInOutSine,
              child: AnimatedOpacity(
                opacity: isCheckedIn ? 1.0 : 0.0,
                duration: _stateAnimDuration,
                curve: Curves.easeInOutSine,
                child: AnimatedContainer(
                  duration: _stateAnimDuration,
                  curve: Curves.easeInOutSine,
                  width: _checkInDotSize,
                  height: _checkInDotSize,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCornerBadges(bool isAnyActionMode, Color zoneThemeColor) {
    final Color dimmedZone = zoneThemeColor.withValues(alpha: 0.38);
    final Color cautionColor = isAnyActionMode
        ? dimmedZone
        : AppColors.cautionAccent;
    final Color noteColor = isAnyActionMode
        ? dimmedZone
        : zoneThemeColor.withValues(alpha: 0.85);

    return Positioned(
      top: _cornerTop,
      right: _cornerSide,
      child: IgnorePointer(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildAnimatedBadgeSlot(
              isVisible: customer.hasCautionAlert,
              targetColor: cautionColor,
              builder: _buildGeometricCautionRing,
            ),
            _buildAnimatedBadgeSlot(
              isVisible: customer.specialRequirements.isNotEmpty,
              targetColor: noteColor,
              builder: (c) =>
                  Icon(Icons.sticky_note_2_rounded, size: 15.5, color: c),
            ),
            _buildAnimatedBadgeSlot(
              isVisible: customer.serviceFeedbacks.isNotEmpty,
              targetColor: noteColor,
              builder: (c) => Icon(Icons.sms_rounded, size: 14.5, color: c),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGeometricCautionRing(Color color) {
    return Container(
      width: _cautionRingSize,
      height: _cautionRingSize,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: 1.4),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 1.4,
            height: 4.3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(0.7),
            ),
          ),
          const SizedBox(height: 1.1),
          Container(
            width: 1.5,
            height: 1.5,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimatedBadgeSlot({
    required bool isVisible,
    required Color targetColor,
    required Widget Function(Color color) builder,
  }) {
    return AnimatedAlign(
      duration: _iconAnimDuration,
      curve: Curves.easeInOutSine,
      alignment: Alignment.center,
      heightFactor: isVisible ? 1.0 : 0.0,
      child: AnimatedScale(
        scale: isVisible ? 1.0 : 0.5,
        duration: _iconAnimDuration,
        curve: Curves.easeInOutSine,
        child: AnimatedOpacity(
          opacity: isVisible ? 1.0 : 0.0,
          duration: _iconAnimDuration,
          curve: Curves.easeInOutSine,
          child: SizedBox(
            width: _cornerSlotSize,
            height: _cornerSlotSize,
            child: Center(
              child: TweenAnimationBuilder<Color?>(
                duration: _stateAnimDuration,
                curve: Curves.easeInOutSine,
                tween: ColorTween(end: targetColor),
                builder: (_, animColor, _) => builder(animColor ?? targetColor),
              ),
            ),
          ),
        ),
      ),
    );
  }
}