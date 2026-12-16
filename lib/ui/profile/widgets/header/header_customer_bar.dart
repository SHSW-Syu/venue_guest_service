import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/gender_avatar.dart';

import 'header_checkin_pill.dart';

/// 顧客詳細画面上部の固定ゲストヘッダー（性別アイコン・座席番号・氏名・受付カプセル・配慮警告バー）
class HeaderCustomerBar extends StatelessWidget {
  final CustomerProfile customer;
  final MembershipTier tier;
  final void Function({required bool isCheckedIn, String? customTime})
  onUpdateCheckIn;

  const HeaderCustomerBar({
    super.key,
    required this.customer,
    required this.tier,
    required this.onUpdateCheckIn,
  });

  static const double _avatarSize = 50.0;
  static const double _controlHeight = 26.0;
  static const double _nameFontSize = AppStyles.fontHero;

  static const StrutStyle _capsuleStrut = StrutStyle(
    fontSize: AppStyles.fontCaption,
    height: 1.15,
    forceStrutHeight: true,
  );

  @override
  Widget build(BuildContext context) {
    final Color themeColor = tier.themeColor;
    final String shortSeatNum = VenueSeat.extractSeatNumber(customer.seatId);
    final List<String> alerts = customer.derivedAlerts;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 12),
      color: AppColors.cardBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _buildAvatar(themeColor),
              const SizedBox(width: 14),
              _buildSeatBadge(
                shortSeatNum: shortSeatNum,
                themeColor: themeColor,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        customer.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        strutStyle: const StrutStyle(
                          fontSize: _nameFontSize,
                          height: 1.1,
                          forceStrutHeight: true,
                        ),
                        style: const TextStyle(
                          fontSize: _nameFontSize,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    HeaderCheckInPill(
                      seatId: customer.seatId,
                      isCheckedIn: customer.isCheckedIn,
                      checkInTime: customer.checkInTime,
                      themeColor: themeColor,
                      onUpdateCheckIn: onUpdateCheckIn,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _buildTierBadge(),
            ],
          ),
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 10),
            _buildCautionBanner(alerts),
          ],
        ],
      ),
    );
  }

  Widget _buildAvatar(Color themeColor) {
    final Color fill = Color.alphaBlend(
      themeColor.withValues(alpha: 0.10),
      AppColors.cardBg,
    );
    final Color border = Color.alphaBlend(
      themeColor.withValues(alpha: 0.24),
      AppColors.cardBg,
    );

    return Container(
      width: _avatarSize,
      height: _avatarSize,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: Border.all(color: border),
      ),
      alignment: Alignment.center,
      child: GenderAvatar(
        gender: customer.gender,
        size: 36,
        color: themeColor,
      ),
    );
  }

  Widget _buildSeatBadge({
    required String shortSeatNum,
    required Color themeColor,
  }) {
    final Color fill = Color.alphaBlend(
      themeColor.withValues(alpha: 0.10),
      AppColors.cardBg,
    );
    final Color border = Color.alphaBlend(
      themeColor.withValues(alpha: 0.26),
      AppColors.cardBg,
    );

    return Container(
      height: _controlHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: border),
      ),
      child: Center(
        widthFactor: 1.0,
        child: Text(
          shortSeatNum,
          strutStyle: _capsuleStrut,
          style: TextStyle(
            color: themeColor,
            fontWeight: FontWeight.w800,
            fontSize: AppStyles.fontCaption,
            letterSpacing: 0.3,
          ),
        ),
      ),
    );
  }

  Widget _buildTierBadge() {
    final MembershipTier memberTier = MembershipTier.fromAnyLabel(
      customer.vipTier,
    );
    final Color memberColor = memberTier.themeColor;
    final Color fill = Color.alphaBlend(
      memberColor.withValues(alpha: 0.08),
      AppColors.cardBg,
    );
    final Color border = Color.alphaBlend(
      memberColor.withValues(alpha: 0.24),
      AppColors.cardBg,
    );

    return Container(
      height: _controlHeight,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(_controlHeight / 2),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Transform.rotate(
            angle: math.pi / 4,
            child: Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: memberColor,
                borderRadius: BorderRadius.circular(1.2),
              ),
            ),
          ),
          const SizedBox(width: 7),
          Text(
            customer.vipTier,
            strutStyle: _capsuleStrut,
            style: TextStyle(
              fontSize: AppStyles.fontCaption,
              fontWeight: FontWeight.w700,
              color: memberColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCautionBanner(List<String> alerts) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7.5),
      decoration: BoxDecoration(
        color: AppColors.cautionBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.cautionBorder, width: 1),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.cautionAccent,
            size: 17.5,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (int i = 0; i < alerts.length; i++) ...[
                  if (i > 0)
                    const Text(
                      '／',
                      style: TextStyle(
                        fontSize: AppStyles.fontCaption,
                        fontWeight: FontWeight.w600,
                        color: AppColors.cautionAccent,
                      ),
                    ),
                  Text(
                    alerts[i],
                    style: const TextStyle(
                      color: AppColors.cautionText,
                      fontWeight: FontWeight.w700,
                      fontSize: AppStyles.fontCaption,
                      height: 1.2,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}