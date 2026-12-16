import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// コントロールバー共通の弾性展開ピルボタン（ツリー構造固定による完全スムーズ遷移）
class ControlModePill extends StatelessWidget {
  final IconData iconData;
  final String label;
  final bool isExpanded;
  final bool isEnabled;
  final bool showLockBadge;
  final Color pillBgColor;
  final Color iconColor;
  final Color innerCircleColor;
  final Color shadowColor;
  final VoidCallback? onTap;

  const ControlModePill({
    super.key,
    required this.iconData,
    required this.label,
    required this.isExpanded,
    this.isEnabled = true,
    this.showLockBadge = false,
    required this.pillBgColor,
    required this.iconColor,
    required this.innerCircleColor,
    required this.shadowColor,
    required this.onTap,
  });

  static const double pillHeight = 48.0;
  static const double _innerCircleSize = 38.0;
  static const double _circleInset = (pillHeight - _innerCircleSize) / 2;

  static const Duration _pillExpandDuration = Duration(milliseconds: 500);
  static const Duration _colorFadeDuration = Duration(milliseconds: 380);
  static const Duration _labelFadeDuration = Duration(milliseconds: 280);

  static const TextStyle _labelTextStyle = TextStyle(
    color: Colors.white,
    fontWeight: FontWeight.w700,
    fontSize: AppStyles.fontSub,
    height: 1.0,
    letterSpacing: 0.3,
  );

  static const TextHeightBehavior _centeredTextBehavior = TextHeightBehavior(
    applyHeightToFirstAscent: false,
    applyHeightToLastDescent: false,
  );

  double _measureExpandedWidth(BuildContext context) {
    final TextPainter textPainter = TextPainter(
      text: TextSpan(text: label, style: _labelTextStyle),
      textHeightBehavior: _centeredTextBehavior,
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();

    return _circleInset + _innerCircleSize + 9.0 + textPainter.width + 16.0;
  }

  @override
  Widget build(BuildContext context) {
    final double expandedWidth = _measureExpandedWidth(context);

    final List<BoxShadow> resolvedShadow = [
      if (!isEnabled)
        const BoxShadow(
          color: Colors.transparent,
          blurRadius: 3,
          offset: Offset(0, 1.5),
        )
      else if (isExpanded)
        BoxShadow(
          color: shadowColor.withValues(alpha: 0.32),
          blurRadius: 8,
          offset: const Offset(0, 3),
        )
      else
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.12),
          blurRadius: 3,
          offset: const Offset(0, 1.5),
        ),
    ];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        MouseRegion(
          cursor: isEnabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: GestureDetector(
            onTap: isEnabled ? onTap : null,
            child: AnimatedContainer(
              duration: _pillExpandDuration,
              curve: Curves.easeOutBack,
              width: isExpanded ? expandedWidth : pillHeight,
              height: pillHeight,
              child: AnimatedContainer(
                duration: _colorFadeDuration,
                curve: Curves.easeInOutSine,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: pillBgColor,
                  borderRadius: BorderRadius.circular(pillHeight / 2),
                  boxShadow: resolvedShadow,
                ),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  child: SizedBox(
                    width: expandedWidth,
                    height: pillHeight,
                    child: Row(
                      children: [
                        const SizedBox(width: _circleInset),
                        AnimatedContainer(
                          duration: _colorFadeDuration,
                          curve: Curves.easeInOutSine,
                          width: _innerCircleSize,
                          height: _innerCircleSize,
                          decoration: BoxDecoration(
                            color: innerCircleColor,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: TweenAnimationBuilder<Color?>(
                              duration: _colorFadeDuration,
                              curve: Curves.easeInOutSine,
                              tween: ColorTween(end: iconColor),
                              builder: (_, animatedColor, _) => Icon(
                                iconData,
                                size: 22,
                                color: animatedColor ?? iconColor,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        AnimatedOpacity(
                          duration: _labelFadeDuration,
                          curve: Curves.easeInOutSine,
                          opacity: isExpanded ? 1.0 : 0.0,
                          child: Center(
                            child: Text(
                              label,
                              maxLines: 1,
                              softWrap: false,
                              style: _labelTextStyle,
                              textHeightBehavior: _centeredTextBehavior,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          right: -6,
          bottom: 0,
          child: IgnorePointer(
            child: AnimatedScale(
              scale: showLockBadge ? 1.0 : 0.5,
              duration: _colorFadeDuration,
              curve: Curves.easeOutCubic,
              child: AnimatedOpacity(
                opacity: showLockBadge ? 1.0 : 0.0,
                duration: _colorFadeDuration,
                curve: Curves.easeInOutSine,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: AppColors.borderMedium,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.controlIdleBg,
                      width: 1.5,
                    ),
                  ),
                  child: const Icon(
                    Icons.lock_outline_rounded,
                    size: 12.5,
                    color: AppColors.slatePrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}