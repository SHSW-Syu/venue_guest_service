import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_arrangement.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 顧客詳細画面の基本情報セクション（2列固定プロフィール項目＋事前登録の個別手配・配慮事項）
class InfoBasicSection extends StatelessWidget {
  final CustomerProfile customer;
  final MembershipTier tier;

  const InfoBasicSection({
    super.key,
    required this.customer,
    required this.tier,
  });

  static const double _softTintAlpha = 0.11;
  static const double _badgeBoxSize = 40.0;
  static const double _badgeIconSize = 22.0;

  static const TextStyle _fieldLabelStyle = TextStyle(
    fontSize: AppStyles.fontCaption,
    color: AppColors.slatePrimary,
  );

  @override
  Widget build(BuildContext context) {
    final Color themeColor = tier.themeColor;

    final String genderText = switch (customer.gender) {
      CustomerGender.male => '男性',
      CustomerGender.female => '女性',
      CustomerGender.unknown => '非公開',
    };

    final String shortSeatNum = VenueSeat.extractSeatNumber(customer.seatId);

    final List<(String, String, bool)> staticFields = [
      ('氏名', customer.name, false),
      ('フリガナ', customer.furigana, false),
      ('性別', genderText, false),
      ('座席', tier.formatSeatLabel(shortSeatNum), false),
      ('会員ステータス', customer.vipTier, false),
      ('会員コード', customer.customerCode, true),
      ('所属・役職', customer.organization, false),
      ('対応言語', customer.language, false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < staticFields.length; i += 2) ...[
          if (i > 0) const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: _buildFieldItem(
                    label: staticFields[i].$1,
                    value: staticFields[i].$2,
                    isMonospace: staticFields[i].$3,
                  ),
                ),
              ),
              Expanded(
                child: _buildFieldItem(
                  label: staticFields[i + 1].$1,
                  value: staticFields[i + 1].$2,
                  isMonospace: staticFields[i + 1].$3,
                ),
              ),
            ],
          ),
        ],
        if (customer.hasSpecialArrangements) ...[
          const SizedBox(height: 20),
          const Divider(height: 1, color: AppColors.borderLight),
          const SizedBox(height: 16),
          _buildSpecialArrangementsBlock(customer.arrangements, themeColor),
        ],
      ],
    );
  }

  Widget _buildFieldItem({
    required String label,
    required String value,
    bool isMonospace = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _fieldLabelStyle),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: AppStyles.fontBody,
            fontWeight: FontWeight.w600,
            color: AppColors.primaryDark,
            fontFeatures: isMonospace
                ? const [FontFeature.tabularFigures()]
                : null,
            letterSpacing: isMonospace ? 0.4 : 0.0,
          ),
        ),
      ],
    );
  }

  Widget _buildSpecialArrangementsBlock(
    List<CustomerArrangement> arrangements,
    Color themeColor,
  ) {
    final Color softBadgeBg = Color.alphaBlend(
      themeColor.withValues(alpha: _softTintAlpha),
      AppColors.cardBg,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('個別手配・配慮事項', style: _fieldLabelStyle),
        const SizedBox(height: 10),
        for (int i = 0; i < arrangements.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _buildThreeTierArrangementRow(
            item: arrangements[i],
            themeColor: themeColor,
            softBadgeBg: softBadgeBg,
          ),
        ],
      ],
    );
  }

  Widget _buildThreeTierArrangementRow({
    required CustomerArrangement item,
    required Color themeColor,
    required Color softBadgeBg,
  }) {
    final bool hasNote = item.trimmedNote != null;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: _badgeBoxSize,
            height: _badgeBoxSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: softBadgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              item.category.icon,
              color: themeColor,
              size: _badgeIconSize,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Text(
                      item.category.label,
                      style: TextStyle(
                        fontSize: AppStyles.fontCaption,
                        fontWeight: FontWeight.w700,
                        color: themeColor,
                        height: 1.2,
                      ),
                    ),
                    if (hasNote) ...[
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          item.subItem.label,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: AppStyles.fontCaption,
                            fontWeight: FontWeight.w500,
                            color: AppColors.slatePrimary,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  hasNote ? item.trimmedNote! : item.subItem.label,
                  style: const TextStyle(
                    fontSize: AppStyles.fontBody,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryDark,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}