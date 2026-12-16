import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

import 'inventory_stat_cell.dart';

/// 在庫調整ダイアログ上部のタイトルヘッダーおよび4列ステータス概況バー
class InventorySummaryHeader extends StatelessWidget {
  final String serviceLabel;
  final IconData serviceIcon;
  final int maxPerGuest;
  final int total;
  final int baseDistributed;
  final int previewDistributed;
  final int baseOverrideCount;
  final int previewOverrideCount;
  final int baseLossCount;
  final int previewLossCount;
  final int baseRemaining;
  final int previewRemaining;
  final bool hasPendingChanges;
  final VoidCallback onClose;

  const InventorySummaryHeader({
    super.key,
    required this.serviceLabel,
    required this.serviceIcon,
    required this.maxPerGuest,
    required this.total,
    required this.baseDistributed,
    required this.previewDistributed,
    required this.baseOverrideCount,
    required this.previewOverrideCount,
    required this.baseLossCount,
    required this.previewLossCount,
    required this.baseRemaining,
    required this.previewRemaining,
    required this.hasPendingChanges,
    required this.onClose,
  });

  String? get _overrideBadgeText {
    if (baseOverrideCount == 0 && previewOverrideCount == 0) return null;
    return previewOverrideCount != baseOverrideCount
        ? '特例 $baseOverrideCount → $previewOverrideCount'
        : '特例 $baseOverrideCount';
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildTitleBar(),
        const SizedBox(height: 16),
        _buildStockOverviewStrip(),
      ],
    );
  }

  Widget _buildTitleBar() {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.accentBlueLight,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.accentBlueBorder),
          ),
          child: Icon(serviceIcon, size: 22, color: AppColors.accentBlue),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$serviceLabelの在庫調整・特例配布',
                style: const TextStyle(
                  fontSize: AppStyles.fontTitle,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '配布上限：お一人様 $maxPerGuest 点まで ／ ロス調整・特例配布は下部ボタンで一括確定',
                style: const TextStyle(
                  fontSize: AppStyles.fontCaption,
                  color: AppColors.slatePrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.subSurfaceBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.borderLight),
              ),
              child: const Icon(
                Icons.close_rounded,
                size: 19,
                color: AppColors.slatePrimary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStockOverviewStrip() {
    final bool isZero = previewRemaining <= 0;
    final Color remColor = isZero
        ? AppColors.cautionText
        : (previewRemaining != baseRemaining
              ? AppColors.accentBlue
              : AppColors.primaryDark);
    final cells = <Widget>[
      InventoryStatCell(
        label: '総数',
        baseValue: total,
        previewValue: total,
        valueColor: AppColors.primaryDark,
      ),
      InventoryStatCell(
        label: '配布',
        baseValue: baseDistributed,
        previewValue: previewDistributed,
        valueColor: AppColors.accentBlue,
        badgeText: _overrideBadgeText,
      ),
      InventoryStatCell(
        label: 'ロス',
        baseValue: baseLossCount,
        previewValue: previewLossCount,
        valueColor: previewLossCount > 0
            ? AppColors.cautionText
            : AppColors.slateSecondary,
      ),
      InventoryStatCell(
        label: '残数',
        baseValue: baseRemaining,
        previewValue: previewRemaining,
        valueColor: remColor,
        badgeText: hasPendingChanges ? '確定後' : null,
        isCautionBadge: isZero,
      ),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.subSurfaceBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            for (int i = 0; i < cells.length; i++) ...[
              if (i > 0)
                const VerticalDivider(width: 20, color: AppColors.borderLight),
              Expanded(child: cells[i]),
            ],
          ],
        ),
      ),
    );
  }
}