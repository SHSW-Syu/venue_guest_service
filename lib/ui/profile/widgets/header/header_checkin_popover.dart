import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// フェード＆スケール展開アニメーション付きの受付・入場ステータス編集 Popover
class HeaderCheckInPopover extends StatefulWidget {
  final LayerLink anchorLink;
  final Animation<double> fadeAnimation;
  final Animation<double> scaleAnimation;
  final bool isCheckedIn;
  final String displayTime;
  final Color themeColor;
  final VoidCallback onClose;
  final ValueChanged<bool> onSelectStatus;
  final ValueChanged<String> onSelectTime;

  const HeaderCheckInPopover({
    super.key,
    required this.anchorLink,
    required this.fadeAnimation,
    required this.scaleAnimation,
    required this.isCheckedIn,
    required this.displayTime,
    required this.themeColor,
    required this.onClose,
    required this.onSelectStatus,
    required this.onSelectTime,
  });

  @override
  State<HeaderCheckInPopover> createState() => _HeaderCheckInPopoverState();
}

class _HeaderCheckInPopoverState extends State<HeaderCheckInPopover> {
  static const double _popoverWidth = 232.0;
  static const Duration _transitionDuration = Duration(milliseconds: 220);
  static const Curve _transitionCurve = Curves.easeOutCubic;

  bool _isTimeRowHovered = false;

  Future<void> _openTimePicker() async {
    final List<String> parts = widget.displayTime.split(':');
    final int initialHour = parts.length == 2
        ? (int.tryParse(parts[0]) ?? 18)
        : 18;
    final int initialMinute = parts.length == 2
        ? (int.tryParse(parts[1]) ?? 0)
        : 0;

    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initialHour, minute: initialMinute),
      helpText: '入場時刻の調整',
      cancelText: 'キャンセル',
      confirmText: '設定',
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );

    if (picked != null && mounted) {
      final String formatted =
          '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      widget.onSelectTime(formatted);
    }
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = widget.themeColor;
    final Color popoverBorder = Color.alphaBlend(
      themeColor.withValues(alpha: 0.24),
      AppColors.cardBg,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: widget.onClose,
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
        CompositedTransformFollower(
          link: widget.anchorLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 8),
          child: FadeTransition(
            opacity: widget.fadeAnimation,
            child: ScaleTransition(
              scale: widget.scaleAnimation,
              alignment: Alignment.topLeft,
              child: Material(
                color: AppColors.cardBg,
                elevation: 8,
                shadowColor: Colors.black.withValues(alpha: 0.16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: popoverBorder, width: 1),
                ),
                child: Container(
                  width: _popoverWidth,
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(left: 2),
                        child: Text(
                          '受付・入場ステータスの編集',
                          textAlign: TextAlign.left,
                          style: TextStyle(
                            fontSize: AppStyles.fontCaption,
                            fontWeight: FontWeight.w700,
                            color: AppColors.slatePrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _SmoothPopoverStatusBtn(
                              label: '入場済',
                              isSelected: widget.isCheckedIn,
                              activeBg: themeColor,
                              onTap: () => widget.onSelectStatus(true),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SmoothPopoverStatusBtn(
                              label: '未入場',
                              isSelected: !widget.isCheckedIn,
                              activeBg: AppColors.primaryDark,
                              onTap: () => widget.onSelectStatus(false),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _buildTimeSelectorBar(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTimeSelectorBar() {
    final Color themeColor = widget.themeColor;
    final Color activeBorder = Color.alphaBlend(
      themeColor.withValues(alpha: _isTimeRowHovered ? 0.42 : 0.26),
      AppColors.subSurfaceBg,
    );

    return AnimatedOpacity(
      duration: _transitionDuration,
      curve: _transitionCurve,
      opacity: widget.isCheckedIn ? 1.0 : 0.48,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isTimeRowHovered = true),
        onExit: (_) => setState(() => _isTimeRowHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _openTimePicker,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: _isTimeRowHovered
                  ? Color.alphaBlend(
                      themeColor.withValues(alpha: 0.06),
                      AppColors.subSurfaceBg,
                    )
                  : AppColors.subSurfaceBg,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(
                color: widget.isCheckedIn
                    ? activeBorder
                    : AppColors.borderLight,
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.access_time_rounded, size: 15, color: themeColor),
                const SizedBox(width: 6),
                Text(
                  '時刻：${widget.displayTime}',
                  style: const TextStyle(
                    fontSize: AppStyles.fontSub,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const Spacer(),
                Text(
                  '変更',
                  style: TextStyle(
                    fontSize: AppStyles.fontCaption,
                    fontWeight: FontWeight.w700,
                    color: themeColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SmoothPopoverStatusBtn extends StatefulWidget {
  final String label;
  final bool isSelected;
  final Color activeBg;
  final VoidCallback onTap;

  const _SmoothPopoverStatusBtn({
    required this.label,
    required this.isSelected,
    required this.activeBg,
    required this.onTap,
  });

  @override
  State<_SmoothPopoverStatusBtn> createState() =>
      _SmoothPopoverStatusBtnState();
}

class _SmoothPopoverStatusBtnState extends State<_SmoothPopoverStatusBtn> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final Color bgColor = widget.isSelected
        ? widget.activeBg
        : (_isHovered ? AppColors.controlIdleBg : AppColors.subSurfaceBg);

    final Color borderColor = widget.isSelected
        ? widget.activeBg
        : (_isHovered ? AppColors.borderMedium : AppColors.borderLight);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: borderColor),
          ),
          child: AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            style: TextStyle(
              fontSize: AppStyles.fontCaption,
              fontWeight: FontWeight.w700,
              color: widget.isSelected ? Colors.white : AppColors.slatePrimary,
            ),
            child: Text(widget.label),
          ),
        ),
      ),
    );
  }
}