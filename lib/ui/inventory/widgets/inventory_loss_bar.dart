import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';

/// ロス・破損数の計上バー（0件時は白背景、1件以上で注意色へ滑らかに遷移・下部ボタンで一括確定）
class InventoryLossBar extends StatefulWidget {
  final int lossCount;
  final int remainingStock;
  final ValueChanged<int> onAdjustDelta;

  const InventoryLossBar({
    super.key,
    required this.lossCount,
    required this.remainingStock,
    required this.onAdjustDelta,
  });

  @override
  State<InventoryLossBar> createState() => _InventoryLossBarState();
}

class _InventoryLossBarState extends State<InventoryLossBar> {
  static const double _controlHeight = 32.0;
  static const double _inputWidth = 64.0;
  static const Duration _colorAnimDuration = Duration(milliseconds: 240);

  late final TextEditingController _textController;
  final FocusNode _focusNode = FocusNode();
  bool _isFocused = false;

  int get _maxAllowableLoss => widget.lossCount + widget.remainingStock;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController(text: '${widget.lossCount}');
    _focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant InventoryLossBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus && oldWidget.lossCount != widget.lossCount) {
      _textController.text = '${widget.lossCount}';
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocusChange);
    _focusNode.dispose();
    _textController.dispose();
    super.dispose();
  }

  void _handleFocusChange() {
    if (!mounted) return;
    final bool hasFocus = _focusNode.hasFocus;
    setState(() => _isFocused = hasFocus);

    if (hasFocus) {
      final String current = _textController.text;
      _textController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: current.length,
      );
    } else {
      _commitTypedValue();
    }
  }

  void _commitTypedValue() {
    final String raw = _textController.text.trim();
    if (raw.isEmpty) {
      _textController.text = '${widget.lossCount}';
      return;
    }

    final int? parsed = int.tryParse(raw);
    if (parsed == null || parsed < 0) {
      _textController.text = '${widget.lossCount}';
      return;
    }

    final int maxLoss = _maxAllowableLoss;
    if (parsed > maxLoss) {
      _textController.text = '${widget.lossCount}';
      AppAlertPrompts.showLossLimitNotice(
        context,
        maxAllowableLoss: maxLoss,
      );
      return;
    }

    final int delta = parsed - widget.lossCount;
    _textController.text = '$parsed';
    if (delta != 0) {
      widget.onAdjustDelta(delta);
    }
  }

  void _handleSubmitted(String _) {
    _commitTypedValue();
    _focusNode.unfocus();
  }

  void _handleOutsideTap(PointerDownEvent _) {
    if (_focusNode.hasFocus) {
      _commitTypedValue();
      _focusNode.unfocus();
    }
  }

  void _handleStepTap(int stepDelta) {
    if (_focusNode.hasFocus) {
      _commitTypedValue();
      _focusNode.unfocus();
    }
    widget.onAdjustDelta(stepDelta);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasLoss = widget.lossCount > 0;
    final bool canDecrease = widget.lossCount > 0;
    final bool canIncrease = widget.remainingStock > 0;

    final Color targetIconColor =
        hasLoss ? AppColors.cautionAccent : AppColors.slatePrimary;
    final Color targetTitleColor =
        hasLoss ? AppColors.cautionText : AppColors.primaryDark;

    return AnimatedContainer(
      duration: _colorAnimDuration,
      curve: Curves.easeInOutSine,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: hasLoss ? AppColors.cautionBg : AppColors.cardBg,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: hasLoss ? AppColors.cautionBorder : AppColors.borderLight,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              TweenAnimationBuilder<Color?>(
                duration: _colorAnimDuration,
                curve: Curves.easeInOutSine,
                tween: ColorTween(end: targetIconColor),
                builder: (_, animColor, _) => Icon(
                  Icons.error_outline_rounded,
                  size: 18,
                  color: animColor ?? targetIconColor,
                ),
              ),
              const SizedBox(width: 8),
              AnimatedDefaultTextStyle(
                duration: _colorAnimDuration,
                curve: Curves.easeInOutSine,
                style: TextStyle(
                  fontSize: AppStyles.fontSub,
                  fontWeight: FontWeight.w700,
                  color: targetTitleColor,
                ),
                child: const Text('ロス・破損数の計上'),
              ),
              const SizedBox(width: 8),
              const Text(
                '（数値タップで直接入力・下部ボタンで確定）',
                style: TextStyle(
                  fontSize: AppStyles.fontCaption,
                  color: AppColors.slatePrimary,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildStepButton(
                icon: Icons.remove_rounded,
                enabled: canDecrease,
                onTap: () => _handleStepTap(-1),
              ),
              const SizedBox(width: 6),
              _buildDirectInputBox(hasLoss: hasLoss),
              const SizedBox(width: 6),
              _buildStepButton(
                icon: Icons.add_rounded,
                enabled: canIncrease,
                onTap: () => _handleStepTap(1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDirectInputBox({required bool hasLoss}) {
    final Color borderColor = _isFocused
        ? AppColors.cautionAccent
        : (hasLoss ? AppColors.cautionBorder : AppColors.borderLight);
    final Color digitColor =
        hasLoss ? AppColors.cautionText : AppColors.primaryDark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      width: _inputWidth,
      height: _controlHeight,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor, width: _isFocused ? 1.5 : 1.0),
        boxShadow: _isFocused
            ? [
                BoxShadow(
                  color: AppColors.cautionAccent.withValues(alpha: 0.16),
                  blurRadius: 6,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: TweenAnimationBuilder<Color?>(
        duration: _colorAnimDuration,
        curve: Curves.easeInOutSine,
        tween: ColorTween(end: digitColor),
        builder: (_, animDigitColor, _) {
          return TextField(
            controller: _textController,
            focusNode: _focusNode,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.done,
            textAlign: TextAlign.center,
            maxLines: 1,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            onSubmitted: _handleSubmitted,
            onTapOutside: _handleOutsideTap,
            cursorColor: AppColors.cautionText,
            cursorHeight: 15,
            style: TextStyle(
              fontSize: AppStyles.fontBody,
              fontWeight: FontWeight.w800,
              height: 1.1,
              color: animDigitColor ?? digitColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            decoration: const InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: _controlHeight,
          height: _controlHeight,
          decoration: BoxDecoration(
            color: enabled ? AppColors.cardBg : AppColors.controlIdleBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.borderLight),
          ),
          child: Icon(
            icon,
            size: _controlHeight * 0.54,
            color: enabled ? AppColors.primaryDark : AppColors.slateSecondary,
          ),
        ),
      ),
    );
  }
}