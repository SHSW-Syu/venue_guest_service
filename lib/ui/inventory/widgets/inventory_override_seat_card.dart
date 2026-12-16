import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 在庫調整ダイアログ内の個別座席タイル（右端アンカー固定スライドステッパー内蔵）
class InventoryOverrideSeatCard extends StatelessWidget {
  final VenueSeat seat;
  final CustomerProfile guest;
  final int distributedCount;
  final int maxPerGuest;
  final bool zoneAllowed;
  final int stagedCount;
  final int lastDisplayCount;
  final bool canAddMore;
  final ValueChanged<int> onStepDelta;
  final VoidCallback onNonEligibleTap;

  const InventoryOverrideSeatCard({
    super.key,
    required this.seat,
    required this.guest,
    required this.distributedCount,
    required this.maxPerGuest,
    required this.zoneAllowed,
    required this.stagedCount,
    required this.lastDisplayCount,
    required this.canAddMore,
    required this.onStepDelta,
    required this.onNonEligibleTap,
  });

  static const double _stepperBtnSize = 27.0;
  static const Duration _stepperSlideDuration = Duration(milliseconds: 260);

  @override
  Widget build(BuildContext context) {
    final bool isOverrideEligible =
        !zoneAllowed || distributedCount >= maxPerGuest;
    final bool hasStaged = stagedCount > 0;

    final Color cardBg = isOverrideEligible
        ? AppColors.cardBg
        : AppColors.accentBlueLight;
    final Color borderColor = isOverrideEligible
        ? AppColors.accentBlue
        : AppColors.accentBlueBorder;
    final Color seatPillBg = hasStaged
        ? AppColors.accentBlue
        : (isOverrideEligible ? AppColors.accentBlueLight : AppColors.cardBg);
    final Color seatPillText = hasStaged
        ? Colors.white
        : (isOverrideEligible ? AppColors.accentBlue : AppColors.slatePrimary);

    final String statusSubtitle = zoneAllowed
        ? '配布済 $distributedCount / $maxPerGuest'
        : (distributedCount > 0
              ? '対象外サービス（特例済 $distributedCount）'
              : '対象外サービス');

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (isOverrideEligible) {
            if (stagedCount == 0) onStepDelta(1);
          } else {
            onNonEligibleTap();
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: borderColor,
              width: hasStaged ? 2.0 : (isOverrideEligible ? 1.5 : 1.2),
            ),
            boxShadow: hasStaged
                ? [
                    BoxShadow(
                      color: AppColors.accentBlue.withValues(alpha: 0.14),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : const [],
          ),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: seatPillBg,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  seat.displayLabel,
                  style: TextStyle(
                    fontSize: AppStyles.fontCaption,
                    fontWeight: FontWeight.w800,
                    color: seatPillText,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: _buildGuestInfoColumn(
                  isOverrideEligible: isOverrideEligible,
                  statusSubtitle: statusSubtitle,
                ),
              ),
              const SizedBox(width: 6),
              if (isOverrideEligible)
                _buildOverrideStepper(hasStaged: hasStaged)
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    '上限未達',
                    style: TextStyle(
                      fontSize: AppStyles.fontCaption,
                      fontWeight: FontWeight.w700,
                      color: AppColors.slatePrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGuestInfoColumn({
    required bool isOverrideEligible,
    required String statusSubtitle,
  }) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                guest.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: AppStyles.fontSub,
                  fontWeight: FontWeight.w700,
                  color: guest.isCheckedIn
                      ? AppColors.primaryDark
                      : AppColors.slatePrimary,
                  height: 1.15,
                ),
              ),
            ),
            if (!guest.isCheckedIn) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 4.5,
                  vertical: 1.2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.controlIdleBg,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: AppColors.borderMedium,
                    width: 0.8,
                  ),
                ),
                child: const Text(
                  '未入場',
                  style: TextStyle(
                    fontSize: AppStyles.fontMicro,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    color: AppColors.slatePrimary,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 2),
        Text(
          statusSubtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: AppStyles.fontCaption,
            fontWeight: FontWeight.w600,
            color: isOverrideEligible
                ? AppColors.accentBlue
                : AppColors.slatePrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildOverrideStepper({required bool hasStaged}) {
    final int displayCount = hasStaged ? stagedCount : lastDisplayCount;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRect(
          child: AnimatedAlign(
            duration: _stepperSlideDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.centerLeft,
            widthFactor: hasStaged ? 1.0 : 0.0,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              opacity: hasStaged ? 1.0 : 0.0,
              child: IgnorePointer(
                ignoring: !hasStaged,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildStepperIconBtn(
                      icon: Icons.remove_rounded,
                      enabled: true,
                      onTap: () => onStepDelta(-1),
                    ),
                    SizedBox(
                      width: 24,
                      child: Center(
                        child: Text(
                          '$displayCount',
                          style: const TextStyle(
                            fontSize: AppStyles.fontBody,
                            fontWeight: FontWeight.w800,
                            color: AppColors.accentBlue,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        _buildStepperIconBtn(
          icon: Icons.add_rounded,
          enabled: canAddMore,
          onTap: () => onStepDelta(1),
        ),
      ],
    );
  }

  Widget _buildStepperIconBtn({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: _stepperBtnSize,
          height: _stepperBtnSize,
          decoration: BoxDecoration(
            color: enabled ? AppColors.cardBg : AppColors.controlIdleBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: enabled
                  ? AppColors.accentBlueBorder
                  : AppColors.borderLight,
            ),
          ),
          child: Icon(
            icon,
            size: _stepperBtnSize * 0.56,
            color: enabled ? AppColors.accentBlue : AppColors.slateSecondary,
          ),
        ),
      ),
    );
  }
}