import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 在庫調整・特例配布ダイアログ下部のリセット＆一括確定アクションバー（等濃度クロスディゾルブ仕様）
class InventoryOverrideConfirmBar extends StatelessWidget {
  final bool hasStaged;
  final String confirmLabel;
  final VoidCallback onClear;
  final VoidCallback onConfirm;

  const InventoryOverrideConfirmBar({
    super.key,
    required this.hasStaged,
    required this.confirmLabel,
    required this.onClear,
    required this.onConfirm,
  });

  static const double _barHeight = 46.0;
  static const Duration _barAnimDuration = Duration(milliseconds: 220);
  static const Duration _dissolveDuration = Duration(milliseconds: 160);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _barHeight,
      child: Row(
        children: [
          ClipRect(
            child: AnimatedAlign(
              duration: _barAnimDuration,
              curve: Curves.easeInOutCubic,
              alignment: Alignment.centerLeft,
              widthFactor: hasStaged ? 1.0 : 0.0,
              child: AnimatedOpacity(
                duration: _dissolveDuration,
                curve: Curves.easeInOutSine,
                opacity: hasStaged ? 1.0 : 0.0,
                child: IgnorePointer(
                  ignoring: !hasStaged,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: _buildClearButton(),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _buildConfirmButton()),
        ],
      ),
    );
  }

  Widget _buildClearButton() {
    return _HoverButtonShell(
      enabled: hasStaged,
      onTap: onClear,
      builder: (isHovered) => AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: _barHeight,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isHovered ? AppColors.controlIdleBg : AppColors.subSurfaceBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isHovered ? AppColors.borderMedium : AppColors.borderLight,
          ),
        ),
        child: const Text(
          'リセット',
          style: TextStyle(
            fontSize: AppStyles.fontSub,
            fontWeight: FontWeight.w700,
            color: AppColors.slatePrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildConfirmButton() {
    final Color fgColor = hasStaged ? Colors.white : AppColors.slateSecondary;

    return _HoverButtonShell(
      enabled: hasStaged,
      onTap: onConfirm,
      builder: (isHovered) => AnimatedContainer(
        duration: _barAnimDuration,
        curve: Curves.easeOutCubic,
        height: _barHeight,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: hasStaged ? AppColors.accentBlue : AppColors.controlIdleBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hasStaged ? AppColors.accentBlue : AppColors.borderLight,
          ),
          boxShadow: hasStaged
              ? [
                  BoxShadow(
                    color: AppColors.accentBlue.withValues(
                      alpha: isHovered ? 0.28 : 0.20,
                    ),
                    blurRadius: isHovered ? 12 : 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: AnimatedSwitcher(
          duration: _dissolveDuration,
          switchInCurve: Curves.easeOutQuad,
          switchOutCurve: Curves.easeOutQuad,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            alignment: Alignment.center,
            children: [
              if (previousChildren.isNotEmpty) previousChildren.last,
              ?currentChild,
            ],
          ),
          transitionBuilder: (child, animation) =>
              FadeTransition(opacity: animation, child: child),
          child: Text(
            confirmLabel,
            key: ValueKey<String>(confirmLabel),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: AppStyles.fontBody,
              fontWeight: FontWeight.w700,
              color: fgColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }
}

class _HoverButtonShell extends StatefulWidget {
  final bool enabled;
  final VoidCallback onTap;
  final Widget Function(bool isHovered) builder;

  const _HoverButtonShell({
    required this.enabled,
    required this.onTap,
    required this.builder,
  });

  @override
  State<_HoverButtonShell> createState() => _HoverButtonShellState();
}

class _HoverButtonShellState extends State<_HoverButtonShell> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: widget.enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? widget.onTap : null,
        child: widget.builder(_isHovered && widget.enabled),
      ),
    );
  }
}