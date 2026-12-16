import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 顧客詳細画面の過去のイベント・会場参加履歴セクション（閲覧専用）
class InfoAttendanceSection extends StatelessWidget {
  final List<AttendanceRecord> history;

  const InfoAttendanceSection({super.key, required this.history});

  @override
  Widget build(BuildContext context) {
    if (history.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.subSurfaceBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: const Center(
          child: Text(
            '過去の参加履歴はありません',
            style: TextStyle(
              fontSize: AppStyles.fontSub,
              color: AppColors.slatePrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < history.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildHistoryRow(history[i]),
        ],
      ],
    );
  }

  Widget _buildHistoryRow(AttendanceRecord record) {
    final MembershipTier recordTier = MembershipTier.fromAnyLabel(
      record.seatTier,
    );
    final Color tierColor = recordTier.themeColor;
    final Color tierFill = Color.alphaBlend(
      tierColor.withValues(alpha: 0.10),
      AppColors.cardBg,
    );
    final Color tierBorder = Color.alphaBlend(
      tierColor.withValues(alpha: 0.22),
      AppColors.cardBg,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.cardBg,
              borderRadius: BorderRadius.circular(7),
              border: Border.all(color: AppColors.borderLight),
            ),
            child: Text(
              record.date.replaceAll('-', '/'),
              style: const TextStyle(
                color: AppColors.slatePrimary,
                fontWeight: FontWeight.w700,
                fontSize: AppStyles.fontCaption,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              record.eventName,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: AppStyles.fontBody,
                color: AppColors.primaryDark,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: tierFill,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: tierBorder),
            ),
            child: Text(
              recordTier.seatZoneLabel,
              style: TextStyle(
                fontSize: AppStyles.fontCaption,
                fontWeight: FontWeight.w700,
                color: tierColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}