import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

import 'control_gradient_backdrop.dart';
import 'control_mode_pill.dart';

/// 弾性コントロールパネル（左：配布3種［左→右展開］／ 右：受付・席替 ⇄ 取消［双方向弾性トラック遷移］）
class ControlElasticBoard extends StatefulWidget {
  final String? activeServiceMode;
  final bool isCancelMode;
  final bool isCheckInMode;
  final bool isSeatChangeMode;
  final bool Function(String serviceKey) isServiceAllowed;
  final ValueChanged<String> onToggleMode;
  final VoidCallback onToggleCancelMode;
  final VoidCallback onToggleCheckInMode;
  final VoidCallback onToggleSeatChangeMode;

  const ControlElasticBoard({
    super.key,
    required this.activeServiceMode,
    required this.isCancelMode,
    required this.isCheckInMode,
    required this.isSeatChangeMode,
    required this.isServiceAllowed,
    required this.onToggleMode,
    required this.onToggleCancelMode,
    required this.onToggleCheckInMode,
    required this.onToggleSeatChangeMode,
  });

  @override
  State<ControlElasticBoard> createState() => _ControlElasticBoardState();
}

class _ControlElasticBoardState extends State<ControlElasticBoard>
    with SingleTickerProviderStateMixin {
  static const double _buttonSpacing = 12.0;
  static const double _carriageTravelDistance =
      (ControlModePill.pillHeight + _buttonSpacing) * 2;
  static const double _minElasticScale = 0.92;

  // 左側ピルの展開（500ms / easeOutBack）と同調する弾性スライド時間
  static const Duration _trackSlideDuration = Duration(milliseconds: 520);

  static const List<({String key, IconData icon, String label})>
  _serviceButtons = [
    (key: 'Champagne', icon: Icons.wine_bar_outlined, label: 'シャンパン配布'),
    (key: 'Snack', icon: Icons.local_cafe_outlined, label: 'スイーツ配布'),
    (key: 'Gift', icon: Icons.card_giftcard_outlined, label: 'ギフト配布'),
  ];

  late final AnimationController _trackController;
  late final Animation<double> _elasticSlideAnimation;
  bool _lastRightIsSeatChange = false;

  @override
  void initState() {
    super.initState();
    _lastRightIsSeatChange = widget.isSeatChangeMode;
    _trackController = AnimationController(
      vsync: this,
      duration: _trackSlideDuration,
      value: widget.activeServiceMode != null ? 1.0 : 0.0,
    );
    _elasticSlideAnimation = CurvedAnimation(
      parent: _trackController,
      curve: Curves.easeOutBack,
      reverseCurve: Curves.easeOutBack.flipped,
    );
  }

  @override
  void didUpdateWidget(covariant ControlElasticBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSeatChangeMode) {
      _lastRightIsSeatChange = true;
    } else if (widget.isCheckInMode) {
      _lastRightIsSeatChange = false;
    }

    final bool wasDistributing = oldWidget.activeServiceMode != null;
    final bool isDistributing = widget.activeServiceMode != null;
    if (wasDistributing != isDistributing) {
      if (isDistributing) {
        _trackController.forward();
      } else {
        _trackController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _trackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isDistributing = widget.activeServiceMode != null;
    final bool isRightUtilityActive =
        widget.isCheckInMode || widget.isSeatChangeMode;

    final List<Color> rightBgGradient = _lastRightIsSeatChange
        ? AppColors.controlSeatChangeBgGradient
        : AppColors.controlCheckInBgGradient;

    final List<Color> rightBorderGradient = _lastRightIsSeatChange
        ? AppColors.controlSeatChangeBorderGradient
        : AppColors.controlCheckInBorderGradient;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.hardEdge,
      decoration: const BoxDecoration(
        color: AppColors.controlIdleBg,
        border: Border(
          bottom: BorderSide(color: AppColors.borderLight, width: 1),
        ),
      ),
      child: Stack(
        children: [
          ControlGradientBackdrop(
            isActive: isDistributing,
            fromRight: false,
            bgGradient: AppColors.controlActiveBgGradient,
            borderGradient: AppColors.controlActiveBorderGradient,
          ),
          ControlGradientBackdrop(
            isActive: isRightUtilityActive,
            fromRight: true,
            bgGradient: rightBgGradient,
            borderGradient: rightBorderGradient,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (int i = 0; i < _serviceButtons.length; i++) ...[
                      if (i > 0) const SizedBox(width: _buttonSpacing),
                      _buildServiceButton(_serviceButtons[i]),
                    ],
                  ],
                ),
                _buildRightThreeButtonTrack(isDistributing: isDistributing),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceButton(
    ({String key, IconData icon, String label}) item,
  ) {
    final bool isAllowed = widget.isServiceAllowed(item.key);
    final bool isSelected = isAllowed && widget.activeServiceMode == item.key;
    final bool hasAnyActiveMode =
        widget.activeServiceMode != null ||
        widget.isCheckInMode ||
        widget.isSeatChangeMode;
    final bool isDimmed = !isAllowed || (hasAnyActiveMode && !isSelected);

    final Color activeBgColor = widget.isCancelMode
        ? AppColors.alertText
        : AppColors.accentBlue;

    final Color pillBgColor = !isAllowed
        ? AppColors.disabledBg
        : (isSelected
              ? activeBgColor
              : (isDimmed ? AppColors.subSurfaceBg : AppColors.cardBg));

    final Color iconColor = !isAllowed
        ? AppColors.slateSecondary
        : (isSelected
              ? Colors.white
              : (isDimmed ? AppColors.slatePrimary : AppColors.primaryDark));

    return ControlModePill(
      iconData: item.icon,
      label: item.label,
      isExpanded: isSelected,
      isEnabled: isAllowed,
      showLockBadge: !isAllowed,
      pillBgColor: pillBgColor,
      iconColor: iconColor,
      innerCircleColor: isSelected
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.transparent,
      shadowColor: isSelected ? activeBgColor : Colors.black,
      onTap: () => widget.onToggleMode(item.key),
    );
  }

  Widget _buildRightThreeButtonTrack({required bool isDistributing}) {
    return AnimatedBuilder(
      animation: _trackController,
      builder: (context, _) {
        final double rawT = _trackController.value;
        final double elasticT = _elasticSlideAnimation.value;

        final double dx = _carriageTravelDistance * elasticT;
        final double cancelOpacity = Curves.easeInOutSine
            .transform(rawT)
            .clamp(0.0, 1.0);
        final double utilityOpacity = (1.0 - cancelOpacity).clamp(0.0, 1.0);

        final double cancelScale =
            _minElasticScale + (1.0 - _minElasticScale) * elasticT;
        final double utilityScale =
            _minElasticScale + (1.0 - _minElasticScale) * (1.0 - elasticT);

        return Transform.translate(
          offset: Offset(dx, 0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IgnorePointer(
                ignoring: !isDistributing,
                child: Opacity(
                  opacity: cancelOpacity,
                  child: Transform.scale(
                    scale: cancelScale,
                    child: _buildCancelButton(),
                  ),
                ),
              ),
              const SizedBox(width: _buttonSpacing),
              IgnorePointer(
                ignoring: isDistributing,
                child: Opacity(
                  opacity: utilityOpacity,
                  child: Transform.scale(
                    scale: utilityScale,
                    child: _buildUtilityButtonGroup(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildUtilityButtonGroup() {
    final bool hasUtilityMode = widget.isCheckInMode || widget.isSeatChangeMode;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildUtilityPill(
          iconData: Icons.how_to_reg_outlined,
          label: '入場受付',
          isSelected: widget.isCheckInMode,
          isDimmed: hasUtilityMode && !widget.isCheckInMode,
          activeColor: AppColors.checkInMode,
          onTap: widget.onToggleCheckInMode,
        ),
        const SizedBox(width: _buttonSpacing),
        _buildUtilityPill(
          iconData: Icons.swap_horiz_rounded,
          label: '座席変更',
          isSelected: widget.isSeatChangeMode,
          isDimmed: hasUtilityMode && !widget.isSeatChangeMode,
          activeColor: AppColors.seatChangeMode,
          onTap: widget.onToggleSeatChangeMode,
        ),
      ],
    );
  }

  Widget _buildUtilityPill({
    required IconData iconData,
    required String label,
    required bool isSelected,
    required bool isDimmed,
    required Color activeColor,
    required VoidCallback onTap,
  }) {
    return ControlModePill(
      iconData: iconData,
      label: label,
      isExpanded: isSelected,
      pillBgColor: isSelected
          ? activeColor
          : (isDimmed ? AppColors.subSurfaceBg : AppColors.cardBg),
      iconColor: isSelected
          ? Colors.white
          : (isDimmed ? AppColors.slatePrimary : AppColors.primaryDark),
      innerCircleColor: isSelected
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.transparent,
      shadowColor: isSelected ? activeColor : Colors.black,
      onTap: onTap,
    );
  }

  Widget _buildCancelButton() {
    final bool isSelected = widget.isCancelMode;

    return ControlModePill(
      iconData: Icons.remove_circle_outline_rounded,
      label: '配布取消',
      isExpanded: isSelected,
      pillBgColor: isSelected ? AppColors.alertText : AppColors.cardBg,
      iconColor: isSelected ? Colors.white : AppColors.slatePrimary,
      innerCircleColor: isSelected
          ? Colors.white.withValues(alpha: 0.22)
          : Colors.transparent,
      shadowColor: isSelected ? AppColors.alertText : Colors.black,
      onTap: widget.onToggleCancelMode,
    );
  }
}