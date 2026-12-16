import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/profile/widgets/profile_expand_button.dart';

/// サービス配布履歴のアニメーション追跡スロット
class ServiceAnimatedRecordSlot {
  final ServiceRecord record;
  final bool initiallyVisible;
  bool isRemoving = false;

  ServiceAnimatedRecordSlot({
    required this.record,
    required this.initiallyVisible,
  });
}

/// サービス配布履歴リスト（追加・取消伸縮アニメーション・折りたたみ展開・空プレースホルダー）
class ServiceRecordListView extends StatelessWidget {
  final List<ServiceAnimatedRecordSlot> slots;
  final Map<String, int> liveIndexById;
  final int collapsedMaxCount;
  final bool isExpanded;
  final bool hasOverflow;
  final int hiddenCount;
  final Color themeColor;
  final IconData Function(String serviceKey) getServiceIcon;
  final String Function(String serviceKey) getServiceLabel;
  final ValueChanged<String> onRevokeRecord;
  final ValueChanged<String> onFinalizeRemove;
  final VoidCallback onToggleExpand;

  const ServiceRecordListView({
    super.key,
    required this.slots,
    required this.liveIndexById,
    required this.collapsedMaxCount,
    required this.isExpanded,
    required this.hasOverflow,
    required this.hiddenCount,
    required this.themeColor,
    required this.getServiceIcon,
    required this.getServiceLabel,
    required this.onRevokeRecord,
    required this.onFinalizeRemove,
    required this.onToggleExpand,
  });

  static const Duration _rowAnimDuration = Duration(milliseconds: 260);
  static const double _badgeBoxSize = 40.0;
  static const double _cardIconSize = 22.0;

  String _formatDateTime(String rawTimestamp) {
    if (rawTimestamp.contains('/') || rawTimestamp.contains('-')) {
      return rawTimestamp.replaceAll('-', '/');
    }
    final DateTime now = DateTime.now();
    final String datePart =
        '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
    return '$datePart $rawTimestamp';
  }

  @override
  Widget build(BuildContext context) {
    final bool isFolded = hasOverflow && !isExpanded;

    return AnimatedSwitcher(
      duration: _rowAnimDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: slots.isEmpty
          ? _buildEmptyPlaceholder()
          : Column(
              key: const ValueKey('records_list'),
              children: [
                for (final item in slots)
                  _buildAnimatedRecordRow(
                    item: item,
                    isCollapsedByFold:
                        !item.isRemoving &&
                        isFolded &&
                        (liveIndexById[item.record.id] ?? 0) >=
                            collapsedMaxCount,
                  ),
                _buildExpandButtonSlot(),
              ],
            ),
    );
  }

  Widget _buildEmptyPlaceholder() {
    return Padding(
      key: const ValueKey('empty_records'),
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.subSurfaceBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: const Center(
          child: Text(
            '配布済みのサービス履歴はありません',
            style: TextStyle(
              fontSize: AppStyles.fontSub,
              color: AppColors.slatePrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedRecordRow({
    required ServiceAnimatedRecordSlot item,
    required bool isCollapsedByFold,
  }) {
    final double beginT = item.initiallyVisible ? 1.0 : 0.0;
    final double endT = (item.isRemoving || isCollapsedByFold) ? 0.0 : 1.0;

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>(item.record.id),
      duration: _rowAnimDuration,
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: beginT, end: endT),
      onEnd: () {
        if (item.isRemoving) onFinalizeRemove(item.record.id);
      },
      builder: (_, t, child) {
        final double clamped = t.clamp(0.0, 1.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 10.0 * clamped),
            ClipRect(
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: clamped,
                child: Opacity(opacity: clamped, child: child),
              ),
            ),
          ],
        );
      },
      child: IgnorePointer(
        ignoring: item.isRemoving || isCollapsedByFold,
        child: _buildRecordTile(item.record),
      ),
    );
  }

  Widget _buildRecordTile(ServiceRecord record) {
    final Color softBadgeBg = Color.alphaBlend(
      themeColor.withValues(alpha: 0.11),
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
            width: _badgeBoxSize,
            height: _badgeBoxSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: softBadgeBg,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              getServiceIcon(record.serviceKey),
              size: _cardIconSize,
              color: themeColor,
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
                      getServiceLabel(record.serviceKey),
                      style: const TextStyle(
                        fontSize: AppStyles.fontBody,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    if (record.isOverride) ...[
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5.5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.accentBlueLight,
                          borderRadius: BorderRadius.circular(4.5),
                          border: Border.all(
                            color: AppColors.accentBlueBorder,
                            width: 0.8,
                          ),
                        ),
                        child: const Text(
                          '特例',
                          style: TextStyle(
                            fontSize: AppStyles.fontMicro,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                            color: AppColors.accentBlue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: AppColors.slateSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _formatDateTime(record.timestamp),
                      style: const TextStyle(
                        fontSize: AppStyles.fontCaption,
                        color: AppColors.slatePrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          _RevokeIconButton(
            themeColor: themeColor,
            onTap: () => onRevokeRecord(record.id),
          ),
        ],
      ),
    );
  }

  Widget _buildExpandButtonSlot() {
    return ClipRect(
      child: AnimatedAlign(
        duration: _rowAnimDuration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        heightFactor: hasOverflow ? 1.0 : 0.0,
        child: AnimatedOpacity(
          duration: _rowAnimDuration,
          curve: Curves.easeOutCubic,
          opacity: hasOverflow ? 1.0 : 0.0,
          child: IgnorePointer(
            ignoring: !hasOverflow,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ProfileExpandButton(
                isExpanded: isExpanded,
                hiddenCount: hiddenCount,
                accentColor: themeColor,
                onTap: onToggleExpand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RevokeIconButton extends StatefulWidget {
  final Color themeColor;
  final VoidCallback onTap;

  const _RevokeIconButton({required this.themeColor, required this.onTap});

  @override
  State<_RevokeIconButton> createState() => _RevokeIconButtonState();
}

class _RevokeIconButtonState extends State<_RevokeIconButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final Color pressBg = Color.alphaBlend(
      widget.themeColor.withValues(alpha: 0.12),
      AppColors.subSurfaceBg,
    );
    final Color pressBorder = Color.alphaBlend(
      widget.themeColor.withValues(alpha: 0.28),
      AppColors.subSurfaceBg,
    );

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _isPressed ? pressBg : AppColors.subSurfaceBg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _isPressed ? pressBorder : Colors.transparent,
            ),
          ),
          child: Icon(
            Icons.remove_circle_outline_rounded,
            color: _isPressed ? widget.themeColor : AppColors.slatePrimary,
            size: 22,
          ),
        ),
      ),
    );
  }
}