import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 詳細プロフィール各セクション共通の折りたたみ展開・収納トグルボタン
class ProfileExpandButton extends StatefulWidget {
  final bool isExpanded;
  final int hiddenCount;
  final Color accentColor;
  final VoidCallback onTap;

  const ProfileExpandButton({
    super.key,
    required this.isExpanded,
    required this.hiddenCount,
    required this.accentColor,
    required this.onTap,
  });

  @override
  State<ProfileExpandButton> createState() => _ProfileExpandButtonState();
}

class _ProfileExpandButtonState extends State<ProfileExpandButton> {
  static const Duration _bgAnimDuration = Duration(milliseconds: 150);
  static const Duration _layoutAnimDuration = Duration(milliseconds: 200);
  static const Duration _dissolveDuration = Duration(milliseconds: 160);
  static const double _buttonRadius = 10.0;

  bool _isHovered = false;
  bool _isPressed = false;
  int _lastPositiveHiddenCount = 1;

  @override
  void initState() {
    super.initState();
    if (widget.hiddenCount > 0) {
      _lastPositiveHiddenCount = widget.hiddenCount;
    }
  }

  @override
  void didUpdateWidget(covariant ProfileExpandButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hiddenCount > 0) {
      _lastPositiveHiddenCount = widget.hiddenCount;
    }
  }

  void _handleHover(bool isHovered) => setState(() => _isHovered = isHovered);

  void _handlePress(bool isPressed) => setState(() => _isPressed = isPressed);

  Color _resolveBackgroundColor() {
    if (_isPressed) {
      return Color.alphaBlend(
        widget.accentColor.withValues(alpha: 0.12),
        AppColors.subSurfaceBg,
      );
    }
    if (_isHovered) {
      return Color.alphaBlend(
        widget.accentColor.withValues(alpha: 0.06),
        AppColors.subSurfaceBg,
      );
    }
    return AppColors.subSurfaceBg;
  }

  @override
  Widget build(BuildContext context) {
    final int displayCount = widget.hiddenCount > 0
        ? widget.hiddenCount
        : _lastPositiveHiddenCount;
    final String labelText = widget.isExpanded
        ? '閉じる'
        : '他 $displayCount 件を表示';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => _handleHover(true),
      onExit: (_) => _handleHover(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _handlePress(true),
        onTapUp: (_) => _handlePress(false),
        onTapCancel: () => _handlePress(false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: _bgAnimDuration,
          curve: Curves.easeOut,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 8.5, horizontal: 14),
          decoration: BoxDecoration(
            color: _resolveBackgroundColor(),
            borderRadius: BorderRadius.circular(_buttonRadius),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedRotation(
                turns: widget.isExpanded ? 0.5 : 0.0,
                duration: _layoutAnimDuration,
                curve: Curves.easeOutCubic,
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: widget.accentColor,
                ),
              ),
              const SizedBox(width: 4),
              ClipRect(
                child: AnimatedSize(
                  duration: _layoutAnimDuration,
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.centerLeft,
                  child: AnimatedSwitcher(
                    duration: _dissolveDuration,
                    switchInCurve: Curves.easeOutQuad,
                    switchOutCurve: Curves.easeOutQuad,
                    layoutBuilder: (currentChild, previousChildren) => Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        if (previousChildren.isNotEmpty)
                          Positioned(left: 0, child: previousChildren.last),
                        ?currentChild,
                      ],
                    ),
                    transitionBuilder: (child, animation) =>
                        FadeTransition(opacity: animation, child: child),
                    child: Text(
                      labelText,
                      key: ValueKey<String>(labelText),
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontSize: AppStyles.fontSub,
                        fontWeight: FontWeight.w600,
                        color: widget.accentColor,
                        letterSpacing: 0.2,
                      ),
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