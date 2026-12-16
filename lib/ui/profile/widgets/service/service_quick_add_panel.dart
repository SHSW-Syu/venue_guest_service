import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// サービス利用状況セクション内のインライン配布追加パネル（クラス色統一・ホバーなし仕様）
class ServiceQuickAddPanel extends StatelessWidget {
  final MembershipTier tier;
  final Color themeColor;
  final Map<String, Map<String, dynamic>> inventory;
  final List<ServiceRecord> serviceLogs;
  final int Function(String serviceKey) getServiceLimit;
  final ValueChanged<String> onSelectService;

  const ServiceQuickAddPanel({
    super.key,
    required this.tier,
    required this.themeColor,
    required this.inventory,
    required this.serviceLogs,
    required this.getServiceLimit,
    required this.onSelectService,
  });

  static const double _panelRadius = 14.0;
  static const Duration _stateAnimDuration = Duration(milliseconds: 200);

  static IconData resolveServiceIcon(
    Map<String, Map<String, dynamic>> inventory,
    String serviceKey,
  ) {
    final Object? rawIcon = inventory[serviceKey]?['icon'];
    if (rawIcon is IconData) return rawIcon;
    return switch (serviceKey) {
      'Champagne' => Icons.wine_bar_outlined,
      'Snack' => Icons.local_cafe_outlined,
      'Gift' => Icons.card_giftcard_outlined,
      _ => Icons.room_service_outlined,
    };
  }

  static String resolveServiceLabel(
    Map<String, Map<String, dynamic>> inventory,
    String serviceKey,
  ) {
    final Object? rawLabel = inventory[serviceKey]?['label'];
    if (rawLabel is String && rawLabel.isNotEmpty) return rawLabel;
    return switch (serviceKey) {
      'Champagne' => 'シャンパン',
      'Snack' => 'スイーツ',
      'Gift' => 'ギフト',
      _ => serviceKey,
    };
  }

  @override
  Widget build(BuildContext context) {
    final entries = inventory.entries.toList();
    final Color panelBorder = Color.alphaBlend(
      themeColor.withValues(alpha: 0.30),
      AppColors.subSurfaceBg,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(_panelRadius),
        border: Border.all(color: panelBorder, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '追加配布するサービスを選択（タップで即時記録）',
            style: TextStyle(
              fontSize: AppStyles.fontCaption,
              fontWeight: FontWeight.w700,
              color: AppColors.slatePrimary,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (int i = 0; i < entries.length; i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: _buildOptionCard(
                    serviceKey: entries[i].key,
                    remaining: entries[i].value['remaining'] as int,
                    usedCount: serviceLogs
                        .where((e) => e.serviceKey == entries[i].key)
                        .length,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOptionCard({
    required String serviceKey,
    required int remaining,
    required int usedCount,
  }) {
    final bool isAllowed = tier.isServiceAllowed(serviceKey);
    final int maxLimit = getServiceLimit(serviceKey);
    final bool isReachedLimit = usedCount >= maxLimit;
    final bool isOutOfStock = remaining <= 0;

    final bool canNormal = isAllowed && !isReachedLimit && !isOutOfStock;
    final bool canOverride = !isOutOfStock && (!isAllowed || isReachedLimit);
    final bool isTappable = canNormal || canOverride;

    final Color bgColor = canNormal
        ? AppColors.cardBg
        : (canOverride
              ? Color.alphaBlend(
                  themeColor.withValues(alpha: 0.08),
                  AppColors.cardBg,
                )
              : AppColors.disabledBg);

    final Color borderColor = canNormal
        ? Color.alphaBlend(
            themeColor.withValues(alpha: 0.45),
            AppColors.cardBg,
          )
        : (canOverride
              ? Color.alphaBlend(
                  themeColor.withValues(alpha: 0.24),
                  AppColors.cardBg,
                )
              : AppColors.borderLight);

    final Color titleColor = canNormal
        ? AppColors.primaryDark
        : (isOutOfStock ? AppColors.slateSecondary : AppColors.slatePrimary);
    final Color iconColor = canNormal
        ? themeColor
        : (isOutOfStock
              ? AppColors.slateSecondary
              : Color.alphaBlend(
                  themeColor.withValues(alpha: 0.70),
                  AppColors.cardBg,
                ));
    final Color subtitleColor = isOutOfStock
        ? AppColors.slateSecondary
        : AppColors.slatePrimary;

    final Color overrideBadgeBg = Color.alphaBlend(
      themeColor.withValues(alpha: 0.15),
      AppColors.cardBg,
    );
    final Color overrideBadgeBorder = Color.alphaBlend(
      themeColor.withValues(alpha: 0.38),
      AppColors.cardBg,
    );

    final String baseStats = isAllowed
        ? '配布 $usedCount/$maxLimit・残 $remaining'
        : '配布 $usedCount/0・残 $remaining';
    final String statusLine = isOutOfStock
        ? '$baseStats・在庫切れ'
        : (!isAllowed
              ? '$baseStats・対象外サービス'
              : (isReachedLimit ? '$baseStats・上限到達' : baseStats));

    return MouseRegion(
      cursor: isTappable ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: isTappable ? () => onSelectService(serviceKey) : null,
        child: AnimatedContainer(
          duration: _stateAnimDuration,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: canNormal ? 1.3 : 1.0,
            ),
            boxShadow: canNormal
                ? [
                    BoxShadow(
                      color: themeColor.withValues(alpha: 0.08),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 20,
                child: Row(
                  children: [
                    Icon(
                      resolveServiceIcon(inventory, serviceKey),
                      size: 17,
                      color: iconColor,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        resolveServiceLabel(inventory, serviceKey),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: AppStyles.fontSub,
                          fontWeight:
                              canNormal ? FontWeight.w700 : FontWeight.w600,
                          height: 1.1,
                          color: titleColor,
                        ),
                      ),
                    ),
                    if (canNormal) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.add_circle_rounded,
                        size: 17.5,
                        color: themeColor,
                      ),
                    ] else if (canOverride) ...[
                      const SizedBox(width: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: overrideBadgeBg,
                          borderRadius: BorderRadius.circular(5),
                          border: Border.all(
                            color: overrideBadgeBorder,
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.add_rounded,
                              size: 11.5,
                              color: themeColor,
                            ),
                            const SizedBox(width: 1),
                            Text(
                              '特例追加',
                              style: TextStyle(
                                fontSize: AppStyles.fontMicro,
                                fontWeight: FontWeight.w700,
                                height: 1.15,
                                color: themeColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 16,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    statusLine,
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: AppStyles.fontCaption,
                      fontWeight: canNormal ? FontWeight.w600 : FontWeight.w500,
                      height: 1.1,
                      color: subtitleColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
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