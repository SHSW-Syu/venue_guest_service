import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 在庫調整ヘッダー内の個別統計セル（輝度落ちのない等濃度クロスディゾルブ対応）
class InventoryStatCell extends StatelessWidget {
  final String label;
  final int baseValue;
  final int previewValue;
  final Color valueColor;
  final String? badgeText;
  final bool isCautionBadge;

  const InventoryStatCell({
    super.key,
    required this.label,
    required this.baseValue,
    required this.previewValue,
    required this.valueColor,
    this.badgeText,
    this.isCautionBadge = false,
  });

  static const Duration _dissolveDuration = Duration(milliseconds: 160);
  static const Duration _resizeDuration = Duration(milliseconds: 200);
  static const Duration _slideDuration = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final bool hasDiff = previewValue != baseValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        SizedBox(
          height: 20,
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: AppStyles.fontCaption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.slatePrimary,
                ),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _buildAnimatedBadge(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 24,
          child: Row(
            children: [
              _buildBasePrefix(hasDiff),
              _buildPreviewNumber(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBasePrefix(bool visible) {
    return ClipRect(
      child: AnimatedAlign(
        duration: _slideDuration,
        curve: Curves.easeInOutCubic,
        alignment: Alignment.centerLeft,
        widthFactor: visible ? 1.0 : 0.0,
        child: AnimatedOpacity(
          duration: _dissolveDuration,
          curve: Curves.easeInOutSine,
          opacity: visible ? 1.0 : 0.0,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$baseValue',
                style: const TextStyle(
                  fontSize: AppStyles.fontSub,
                  fontWeight: FontWeight.w700,
                  color: AppColors.slateSecondary,
                  height: 1.1,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.arrow_forward_rounded,
                  size: 13,
                  color: AppColors.slateSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPreviewNumber() {
    return AnimatedDefaultTextStyle(
      duration: _slideDuration,
      curve: Curves.easeInOutSine,
      style: TextStyle(
        fontSize: 20.0,
        fontWeight: FontWeight.w800,
        color: valueColor,
        height: 1.1,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      child: AnimatedSize(
        duration: _resizeDuration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.centerLeft,
        child: AnimatedSwitcher(
          duration: _dissolveDuration,
          switchInCurve: Curves.easeOutQuad,
          switchOutCurve: Curves.easeOutQuad,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.centerLeft,
            children: [
              if (previous.isNotEmpty)
                Positioned(left: 0, child: previous.last),
              ?current,
            ],
          ),
          transitionBuilder: (child, anim) =>
              FadeTransition(opacity: anim, child: child),
          child: Text(
            '$previewValue',
            key: ValueKey<int>(previewValue),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedBadge() {
    final String? text = badgeText;
    final Color bg = isCautionBadge
        ? AppColors.cautionBg
        : AppColors.accentBlueLight;
    final Color border = isCautionBadge
        ? AppColors.cautionBorder
        : AppColors.accentBlueBorder;
    final Color fg = isCautionBadge
        ? AppColors.cautionText
        : AppColors.accentBlue;

    return AnimatedSwitcher(
      duration: _dissolveDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (previous.isNotEmpty) previous.last,
          ?current,
        ],
      ),
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(anim),
          alignment: Alignment.centerLeft,
          child: child,
        ),
      ),
      child: text == null
          ? const SizedBox.shrink(key: ValueKey('badge_empty'))
          : Padding(
              key: const ValueKey('badge_visible'),
              padding: const EdgeInsets.only(left: 6),
              child: AnimatedContainer(
                duration: _resizeDuration,
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.symmetric(
                  horizontal: 5.5,
                  vertical: 1.5,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(5),
                  border: Border.all(color: border, width: 0.8),
                ),
                child: ClipRect(
                  child: AnimatedSize(
                    duration: _resizeDuration,
                    curve: Curves.easeOutCubic,
                    alignment: Alignment.centerLeft,
                    child: AnimatedSwitcher(
                      duration: _dissolveDuration,
                      switchInCurve: Curves.easeOutQuad,
                      switchOutCurve: Curves.easeOutQuad,
                      layoutBuilder: (current, previous) => Stack(
                        alignment: Alignment.centerLeft,
                        children: [
                          if (previous.isNotEmpty)
                            Positioned(left: 0, child: previous.last),
                          ?current,
                        ],
                      ),
                      transitionBuilder: (child, anim) =>
                          FadeTransition(opacity: anim, child: child),
                      child: Text(
                        text,
                        key: ValueKey<String>(text),
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: AppStyles.fontMicro,
                          fontWeight: FontWeight.w700,
                          color: fg,
                          height: 1.1,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}