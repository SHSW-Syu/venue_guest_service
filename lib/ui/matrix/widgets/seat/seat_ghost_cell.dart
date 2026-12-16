import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 同一列に混在する他ランク座席の建築平面図プレースホルダー
class SeatGhostCell extends StatelessWidget {
  final String displayLabel;
  final String zoneLabel;
  final double width;
  final bool isSelectedForSeatChange;
  final VoidCallback? onTap;

  const SeatGhostCell({
    super.key,
    required this.displayLabel,
    required this.zoneLabel,
    this.width = 80.0,
    this.isSelectedForSeatChange = false,
    this.onTap,
  });

  static const double _cellHeight = 90.0;
  static const double _cellRadius = 12.0;
  static const Duration _stateAnimDuration = Duration(milliseconds: 420);

  @override
  Widget build(BuildContext context) {
    final Color bgColor = isSelectedForSeatChange
        ? AppColors.seatChangeModeLight
        : AppColors.subSurfaceBg;

    final Color borderColor = isSelectedForSeatChange
        ? AppColors.borderMedium
        : AppColors.borderLight;

    final Color accentTextColor = isSelectedForSeatChange
        ? AppColors.slatePrimary
        : AppColors.slateSecondary;

    return MouseRegion(
      cursor: onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: _stateAnimDuration,
          curve: Curves.easeInOutSine,
          width: width,
          height: _cellHeight,
          padding: const EdgeInsets.only(top: 9.3, bottom: 5.3),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(_cellRadius),
            border: Border.all(color: borderColor, width: 1.2),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 36,
                child: Center(
                  child: AnimatedContainer(
                    duration: _stateAnimDuration,
                    curve: Curves.easeInOutSine,
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: borderColor, width: 1.2),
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
                      fontSize: AppStyles.fontSub,
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      color: accentTextColor,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 16,
                child: Center(
                  child: Text(
                    isSelectedForSeatChange ? '選択中' : zoneLabel,
                    style: TextStyle(
                      fontSize: AppStyles.fontCaption,
                      fontWeight: isSelectedForSeatChange
                          ? FontWeight.w700
                          : FontWeight.w500,
                      height: 1.0,
                      color: accentTextColor,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}