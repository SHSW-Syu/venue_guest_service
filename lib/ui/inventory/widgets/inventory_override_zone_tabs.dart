import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 在庫調整ダイアログ内の座席配布凡例ヘッダーおよび横スライド式エリア切替タブ
class InventoryOverrideZoneTabs extends StatelessWidget {
  final String selectedZone;
  final List<VenueSeat> allSeats;
  final ValueChanged<String> onZoneChanged;

  const InventoryOverrideZoneTabs({
    super.key,
    required this.selectedZone,
    required this.allSeats,
    required this.onZoneChanged,
  });

  static const Duration _tabSlideDuration = Duration(milliseconds: 300);

  int _countSeatsInZone(String zone) {
    int count = 0;
    for (final seat in allSeats) {
      if (seat.zoneCode == zone) count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildDistributionHeader(),
        const SizedBox(height: 12),
        _buildSlidingTabs(),
      ],
    );
  }

  Widget _buildDistributionHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          '座席別配布・特例追加',
          style: TextStyle(
            fontSize: AppStyles.fontBody,
            fontWeight: FontWeight.w800,
            color: AppColors.primaryDark,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildLegendDot(
              bgColor: AppColors.cardBg,
              borderColor: AppColors.accentBlue,
              label: '特例対象（＋/－で件数選択）',
            ),
            const SizedBox(width: 14),
            _buildLegendDot(
              bgColor: AppColors.accentBlueLight,
              borderColor: AppColors.accentBlueBorder,
              label: '上限未達（確認後に通常配布計上）',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLegendDot({
    required Color bgColor,
    required Color borderColor,
    required String label,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: borderColor, width: 1.6),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: AppStyles.fontCaption,
            fontWeight: FontWeight.w600,
            color: AppColors.slatePrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildSlidingTabs() {
    const List<MembershipTier> tiers = MembershipTier.values;
    int selectedIndex = tiers.indexWhere((t) => t.zoneKey == selectedZone);
    if (selectedIndex < 0) selectedIndex = 0;

    final double targetAlignmentX = tiers.length <= 1
        ? 0.0
        : -1.0 + (2.0 * selectedIndex / (tiers.length - 1));
    final Color pillColor = tiers[selectedIndex].themeColor;

    return Container(
      height: 42,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: _tabSlideDuration,
              curve: Curves.easeOutCubic,
              alignment: Alignment(targetAlignmentX, 0.0),
              child: FractionallySizedBox(
                widthFactor: 1.0 / tiers.length,
                heightFactor: 1.0,
                child: AnimatedContainer(
                  duration: _tabSlideDuration,
                  curve: Curves.easeOutCubic,
                  decoration: BoxDecoration(
                    color: pillColor,
                    borderRadius: BorderRadius.circular(8.5),
                    boxShadow: [
                      BoxShadow(
                        color: pillColor.withValues(alpha: 0.24),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(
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
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          style: TextStyle(
                            fontSize: AppStyles.fontSub,
                            fontWeight: FontWeight.w700,
                            color: selectedZone == tier.zoneKey
                                ? Colors.white
                                : AppColors.slatePrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          child: Text(
                            '${tier.seatZoneLabel} (${_countSeatsInZone(tier.zoneKey)})',
                          ),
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