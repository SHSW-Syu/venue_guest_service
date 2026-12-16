import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 在庫ボード右端の縦スライド式エリア（座席ランク）切替スイッチャー
class OverviewZoneSwitcher extends StatelessWidget {
  final String selectedZone;
  final ValueChanged<String> onZoneChanged;

  const OverviewZoneSwitcher({
    super.key,
    required this.selectedZone,
    required this.onZoneChanged,
  });

  static const double switcherWidth = 112.0;
  static const Duration _slideAnimDuration = Duration(milliseconds: 320);
  static const Duration _textAnimDuration = Duration(milliseconds: 240);

  @override
  Widget build(BuildContext context) {
    const List<MembershipTier> tiers = MembershipTier.values;
    int selectedIndex = tiers.indexWhere((t) => t.zoneKey == selectedZone);
    if (selectedIndex < 0) selectedIndex = 0;

    final double targetAlignmentY = tiers.length <= 1
        ? 0.0
        : -1.0 + (2.0 * selectedIndex / (tiers.length - 1));
    final Color pillColor = AppColors.getZoneColor(selectedZone);

    return Container(
      width: switcherWidth,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: _slideAnimDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment(0.0, targetAlignmentY),
              child: FractionallySizedBox(
                widthFactor: 1.0,
                heightFactor: 1.0 / tiers.length,
                child: AnimatedContainer(
                  duration: _slideAnimDuration,
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: [
                      BoxShadow(
                        color: pillColor.withValues(alpha: 0.25),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Column(
            children: [
              for (final tier in tiers)
                Expanded(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onZoneChanged(tier.zoneKey),
                      child: Center(
                        child: AnimatedDefaultTextStyle(
                          duration: _textAnimDuration,
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontSize: AppStyles.fontSub,
                            fontWeight: selectedZone == tier.zoneKey
                                ? FontWeight.w700
                                : FontWeight.w600,
                            letterSpacing: 0.4,
                            color: selectedZone == tier.zoneKey
                                ? Colors.white
                                : AppColors.slatePrimary,
                          ),
                          child: Text(tier.seatZoneLabel),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}