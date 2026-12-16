import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 在庫ボード内の単品サービスカードおよび全エリア総計カード
class OverviewStockCard extends StatelessWidget {
  final double cardInnerWidth;
  final bool isSummary;
  final bool isLocked;
  final bool isTriggerable;
  final bool isActiveModeTarget;
  final Color? activeModeColor;
  final IconData icon;
  final String title;
  final int total;
  final int distributed;
  final int overrideCount;
  final int lossCount;
  final int remaining;
  final VoidCallback? onTap;

  const OverviewStockCard({
    super.key,
    required this.cardInnerWidth,
    this.isSummary = false,
    this.isLocked = false,
    this.isTriggerable = false,
    this.isActiveModeTarget = false,
    this.activeModeColor,
    required this.icon,
    required this.title,
    required this.total,
    required this.distributed,
    required this.overrideCount,
    required this.lossCount,
    required this.remaining,
    this.onTap,
  });

  static const double horizontalPadding = 12.0;
  static const double borderWidth = 1.5;
  static const Duration _cardAnimDuration = Duration(milliseconds: 360);
  static const Duration _badgePopDuration = Duration(milliseconds: 220);

  double _measureWidth(BuildContext context, String text, TextStyle style) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: text, style: style),
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return painter.width;
  }

  bool _canFitBadgePrefix(
    BuildContext context, {
    required String label,
    required TextStyle labelStyle,
    required String valueText,
    required TextStyle valueStyle,
    required String badgeFullText,
    required TextStyle badgeStyle,
  }) {
    final double used =
        _measureWidth(context, label, labelStyle) +
        _measureWidth(context, valueText, valueStyle) +
        _measureWidth(context, badgeFullText, badgeStyle) +
        17.6;
    return used <= cardInnerWidth;
  }

  @override
  Widget build(BuildContext context) {
    final Color modeColor = activeModeColor ?? AppColors.accentBlue;
    final Color cardBgColor = isLocked
        ? AppColors.disabledBg
        : (isSummary ? AppColors.summaryBg : AppColors.cardBg);
    final Color borderColor = isActiveModeTarget
        ? modeColor
        : (isLocked
              ? AppColors.borderMedium
              : (isSummary ? AppColors.summaryBorder : AppColors.borderLight));
    final Color titleColor = isLocked
        ? AppColors.slatePrimary
        : (isSummary ? AppColors.summaryText : AppColors.primaryDark);
    final Color iconColor = isActiveModeTarget
        ? modeColor
        : (isLocked
              ? AppColors.slateSecondary
              : (isSummary ? AppColors.summaryText : AppColors.slatePrimary));
    final Color remainingColor = isLocked
        ? AppColors.slatePrimary
        : (remaining <= 0
              ? AppColors.cautionText
              : (isSummary ? AppColors.summaryText : AppColors.primaryDark));
    final Color baseLabelColor = isLocked
        ? AppColors.slateSecondary
        : AppColors.slatePrimary;

    final BoxShadow shadow = isActiveModeTarget
        ? BoxShadow(
            color: modeColor.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 3),
          )
        : BoxShadow(
            color: Colors.black.withValues(alpha: isLocked ? 0.0 : 0.025),
            blurRadius: 8,
            offset: const Offset(0, 2),
          );

    return MouseRegion(
      cursor: onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: _cardAnimDuration,
          curve: Curves.easeInOutSine,
          padding: const EdgeInsets.symmetric(
            vertical: 11,
            horizontal: horizontalPadding,
          ),
          decoration: BoxDecoration(
            color: cardBgColor,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: borderColor, width: borderWidth),
            boxShadow: [shadow],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildHeaderRow(titleColor, iconColor, modeColor),
              const SizedBox(height: 8),
              _buildStatLine(
                context,
                label: '総数',
                value: total,
                labelColor: baseLabelColor,
                valueColor: isLocked
                    ? AppColors.slatePrimary
                    : AppColors.primaryDark,
                valueWeight: FontWeight.w600,
              ),
              const SizedBox(height: 4),
              _buildStatLine(
                context,
                label: '配布',
                value: distributed,
                badgePrefix: overrideCount > 0 ? '特例' : null,
                badgeCount: overrideCount > 0 ? overrideCount : null,
                badgeBg: isLocked
                    ? AppColors.controlIdleBg
                    : AppColors.accentBlueLight,
                badgeBorder: isLocked
                    ? AppColors.borderMedium
                    : AppColors.accentBlueBorder,
                badgeText: isLocked
                    ? AppColors.slatePrimary
                    : AppColors.accentBlue,
                labelColor: baseLabelColor,
                valueColor: isLocked
                    ? AppColors.slatePrimary
                    : AppColors.accentBlue,
                valueWeight: FontWeight.w700,
              ),
              const SizedBox(height: 4),
              _buildStatLine(
                context,
                label: '残数',
                value: remaining,
                badgePrefix: lossCount > 0 ? 'ロス' : null,
                badgeCount: lossCount > 0 ? lossCount : null,
                badgeBg: isLocked
                    ? AppColors.controlIdleBg
                    : AppColors.cautionBg,
                badgeBorder: isLocked
                    ? AppColors.borderMedium
                    : AppColors.cautionBorder,
                badgeText: isLocked
                    ? AppColors.slatePrimary
                    : AppColors.cautionText,
                labelColor: isLocked
                    ? AppColors.slatePrimary
                    : (isSummary
                          ? AppColors.summaryText
                          : AppColors.primaryDark),
                valueColor: remainingColor,
                valueWeight: FontWeight.w800,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderRow(Color titleColor, Color iconColor, Color modeColor) {
    return SizedBox(
      height: 20,
      child: Row(
        children: [
          TweenAnimationBuilder<Color?>(
            duration: _cardAnimDuration,
            curve: Curves.easeInOutSine,
            tween: ColorTween(end: iconColor),
            builder: (_, animColor, _) =>
                Icon(icon, size: 15, color: animColor ?? iconColor),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: _cardAnimDuration,
              curve: Curves.easeInOutSine,
              style: TextStyle(
                fontSize: AppStyles.fontCaption,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.2,
                color: titleColor,
              ),
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          _buildTrailingStatusSlot(modeColor),
        ],
      ),
    );
  }

  Widget _buildTrailingStatusSlot(Color modeColor) {
    final Color tuneColor = isActiveModeTarget
        ? modeColor
        : (isLocked ? AppColors.slatePrimary : AppColors.slateSecondary);
    return AnimatedSwitcher(
      duration: _badgePopDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.78, end: 1.0).animate(anim),
          child: child,
        ),
      ),
      child: !isTriggerable
          ? const SizedBox.shrink(key: ValueKey('slot_none'))
          : TweenAnimationBuilder<Color?>(
              key: const ValueKey('slot_tune'),
              duration: _cardAnimDuration,
              curve: Curves.easeInOutSine,
              tween: ColorTween(end: tuneColor),
              builder: (_, animColor, _) => Icon(
                Icons.tune_rounded,
                size: 16.5,
                color: animColor ?? tuneColor,
              ),
            ),
    );
  }

  Widget _buildStatLine(
    BuildContext context, {
    required String label,
    required int value,
    String? badgePrefix,
    int? badgeCount,
    Color? badgeBg,
    Color? badgeBorder,
    Color? badgeText,
    required Color labelColor,
    required Color valueColor,
    required FontWeight valueWeight,
  }) {
    final bool hasBadge = badgePrefix != null && badgeCount != null;
    final String valueStr = '$value';
    final TextStyle labelStyle = TextStyle(
      fontSize: AppStyles.fontCaption,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: labelColor,
    );
    final TextStyle valueStyle = TextStyle(
      fontSize: AppStyles.fontBody,
      fontWeight: valueWeight,
      color: valueColor,
      height: 1.15,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final TextStyle badgeStyle = TextStyle(
      fontSize: AppStyles.fontMicro,
      fontWeight: FontWeight.w700,
      height: 1.15,
      color: badgeText,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final String fullBadge = hasBadge ? '$badgePrefix $badgeCount' : '';
    final bool showPrefix =
        hasBadge &&
        _canFitBadgePrefix(
          context,
          label: label,
          labelStyle: labelStyle,
          valueText: valueStr,
          valueStyle: valueStyle,
          badgeFullText: fullBadge,
          badgeStyle: badgeStyle,
        );

    return Row(
      children: [
        AnimatedDefaultTextStyle(
          duration: _cardAnimDuration,
          curve: Curves.easeInOutSine,
          style: labelStyle,
          child: Text(label),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: AnimatedSwitcher(
              duration: _badgePopDuration,
              transitionBuilder: (child, animation) {
                final Animation<double> fade = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: fade,
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.82, end: 1.0).animate(fade),
                    alignment: Alignment.centerLeft,
                    child: child,
                  ),
                );
              },
              child: !hasBadge
                  ? const SizedBox.shrink(key: ValueKey('badge_empty'))
                  : Padding(
                      key: const ValueKey('badge_visible'),
                      padding: const EdgeInsets.only(left: 5, right: 4),
                      child: AnimatedContainer(
                        duration: _cardAnimDuration,
                        curve: Curves.easeInOutSine,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 3,
                          vertical: 1.2,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(4.5),
                          border: Border.all(
                            color: badgeBorder ?? Colors.transparent,
                            width: 0.8,
                          ),
                        ),
                        child: Text(
                          showPrefix ? fullBadge : '$badgeCount',
                          maxLines: 1,
                          softWrap: false,
                          style: badgeStyle,
                        ),
                      ),
                    ),
            ),
          ),
        ),
        AnimatedDefaultTextStyle(
          duration: _cardAnimDuration,
          curve: Curves.easeInOutSine,
          style: valueStyle,
          child: Text(valueStr),
        ),
      ],
    );
  }
}