import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';

import 'header_checkin_popover.dart';

/// リップル（水波紋）を完全廃止し、色・文字・アイコンが滑らかに補間遷移するCheck-in一体型カプセル
class HeaderCheckInPill extends StatefulWidget {
  final String seatId;
  final bool isCheckedIn;
  final String? checkInTime;
  final Color themeColor;
  final void Function({required bool isCheckedIn, String? customTime})
  onUpdateCheckIn;

  const HeaderCheckInPill({
    super.key,
    required this.seatId,
    required this.isCheckedIn,
    required this.checkInTime,
    required this.themeColor,
    required this.onUpdateCheckIn,
  });

  @override
  State<HeaderCheckInPill> createState() => _HeaderCheckInPillState();
}

class _HeaderCheckInPillState extends State<HeaderCheckInPill>
    with SingleTickerProviderStateMixin {
  static const double _controlHeight = 26.0;
  static const double _statusDotSize = 12.0;
  static const Duration _transitionDuration = Duration(milliseconds: 240);
  static const Curve _transitionCurve = Curves.easeOutCubic;

  static const StrutStyle _capsuleStrut = StrutStyle(
    fontSize: AppStyles.fontCaption,
    height: 1.15,
    forceStrutHeight: true,
  );

  final OverlayPortalController _popoverController = OverlayPortalController();
  final LayerLink _checkInAnchorLink = LayerLink();

  late final AnimationController _popoverAnimController;
  late final Animation<double> _popoverFade;
  late final Animation<double> _popoverScale;

  late String _draftTime;
  bool _isPillHovered = false;

  bool get _isPopoverActive =>
      _popoverController.isShowing &&
      _popoverAnimController.status != AnimationStatus.reverse &&
      _popoverAnimController.status != AnimationStatus.dismissed;

  String? get _resolvedCheckInHm {
    final String hm = AppAlertPrompts.extractTimeHm(widget.checkInTime);
    return hm.isNotEmpty ? hm : null;
  }

  @override
  void initState() {
    super.initState();
    _syncDraftTime();
    _popoverAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
      reverseDuration: const Duration(milliseconds: 160),
    );
    _popoverFade = CurvedAnimation(
      parent: _popoverAnimController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _popoverScale = Tween<double>(begin: 0.96, end: 1.0).animate(_popoverFade);
  }

  @override
  void didUpdateWidget(covariant HeaderCheckInPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seatId != widget.seatId) {
      if (_popoverController.isShowing) {
        _popoverAnimController.value = 0.0;
        _popoverController.hide();
      }
      _syncDraftTime();
    } else if (oldWidget.checkInTime != widget.checkInTime &&
        _resolvedCheckInHm != null) {
      _draftTime = _resolvedCheckInHm!;
    }
  }

  @override
  void dispose() {
    _popoverAnimController.dispose();
    super.dispose();
  }

  void _syncDraftTime() {
    _draftTime = _resolvedCheckInHm ?? VenueRepository.formatCurrentTimeHm();
  }

  void _togglePopover() {
    if (!_popoverController.isShowing) {
      _syncDraftTime();
      setState(() => _popoverController.show());
      _popoverAnimController.forward(from: 0.0);
    } else {
      _closePopover();
    }
  }

  void _closePopover() {
    if (!_popoverController.isShowing) return;
    setState(() {});
    _popoverAnimController.reverse().then((_) {
      if (mounted &&
          _popoverAnimController.isDismissed &&
          _popoverController.isShowing) {
        setState(() => _popoverController.hide());
      }
    });
  }

  Future<void> _applyStatus(bool checkedIn) async {
    if (!checkedIn) {
      if (!widget.isCheckedIn) return;
      _closePopover();
      final bool confirmed = await AppAlertPrompts.confirmCancelCheckIn(
        context,
        rawCheckInTime: widget.checkInTime ?? _draftTime,
      );
      if (confirmed && mounted) {
        widget.onUpdateCheckIn(isCheckedIn: false, customTime: null);
      }
      return;
    }

    final String effectiveTime = _resolvedCheckInHm ?? _draftTime;
    setState(() => _draftTime = effectiveTime);
    widget.onUpdateCheckIn(isCheckedIn: true, customTime: effectiveTime);
  }

  void _applyPickedTime(String formatted) {
    setState(() => _draftTime = formatted);
    widget.onUpdateCheckIn(isCheckedIn: true, customTime: formatted);
  }

  @override
  Widget build(BuildContext context) {
    final bool isPopoverOpen = _isPopoverActive;
    final String displayTime = _resolvedCheckInHm ?? _draftTime;

    return OverlayPortal(
      controller: _popoverController,
      overlayChildBuilder: (_) => HeaderCheckInPopover(
        anchorLink: _checkInAnchorLink,
        fadeAnimation: _popoverFade,
        scaleAnimation: _popoverScale,
        isCheckedIn: widget.isCheckedIn,
        displayTime: displayTime,
        themeColor: widget.themeColor,
        onClose: _closePopover,
        onSelectStatus: _applyStatus,
        onSelectTime: _applyPickedTime,
      ),
      child: CompositedTransformTarget(
        link: _checkInAnchorLink,
        child: _buildPillBody(isPopoverOpen, displayTime),
      ),
    );
  }

  Widget _buildPillBody(bool isPopoverOpen, String displayTime) {
    final bool isCheckedIn = widget.isCheckedIn;
    final Color themeColor = widget.themeColor;
    final Color outerBorderColor = isCheckedIn
        ? themeColor
        : (isPopoverOpen
              ? Color.alphaBlend(
                  themeColor.withValues(alpha: 0.55),
                  AppColors.cardBg,
                )
              : (_isPillHovered
                    ? AppColors.slateSecondary
                    : AppColors.borderMedium));
    final Color pillBg = isCheckedIn
        ? (isPopoverOpen
              ? Color.alphaBlend(
                  Colors.black.withValues(alpha: 0.14),
                  themeColor,
                )
              : (_isPillHovered
                    ? Color.alphaBlend(
                        themeColor.withValues(alpha: 0.92),
                        AppColors.cardBg,
                      )
                    : themeColor))
        : (isPopoverOpen
              ? Color.alphaBlend(
                  themeColor.withValues(alpha: 0.10),
                  AppColors.cardBg,
                )
              : (_isPillHovered
                    ? AppColors.disabledBg
                    : AppColors.controlIdleBg));
    final Color dividerColor = isCheckedIn
        ? Color.alphaBlend(themeColor.withValues(alpha: 0.55), AppColors.cardBg)
        : AppColors.borderMedium;
    final Color editIconColor = isCheckedIn
        ? Colors.white
        : (isPopoverOpen ? themeColor : AppColors.slatePrimary);
    final String statusText = isCheckedIn ? '$displayTime 入場済' : '未入場';

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isPillHovered = true),
      onExit: (_) => setState(() => _isPillHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _togglePopover,
        child: AnimatedContainer(
          duration: _transitionDuration,
          curve: _transitionCurve,
          height: _controlHeight,
          decoration: BoxDecoration(
            color: pillBg,
            borderRadius: BorderRadius.circular(_controlHeight / 2),
            border: Border.all(color: outerBorderColor),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 7, right: 8.5),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedContainer(
                      duration: _transitionDuration,
                      curve: _transitionCurve,
                      width: _statusDotSize,
                      height: _statusDotSize,
                      decoration: BoxDecoration(
                        color: isCheckedIn
                            ? Colors.white
                            : AppColors.slateSecondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6.5),
                    AnimatedSize(
                      duration: _transitionDuration,
                      curve: _transitionCurve,
                      alignment: Alignment.centerLeft,
                      clipBehavior: Clip.hardEdge,
                      child: _buildStatusTextSwitcher(statusText, isCheckedIn),
                    ),
                  ],
                ),
              ),
              AnimatedContainer(
                duration: _transitionDuration,
                curve: _transitionCurve,
                width: 2,
                height: 12,
                decoration: BoxDecoration(
                  color: dividerColor,
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
              SizedBox(
                width: 27,
                height: double.infinity,
                child: Center(
                  child: Transform.translate(
                    offset: const Offset(-1.0, -0.5),
                    child: AnimatedSwitcher(
                      duration: _transitionDuration,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: ScaleTransition(
                          scale: Tween<double>(
                            begin: 0.76,
                            end: 1.0,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: Icon(
                        isPopoverOpen ? Icons.close_rounded : Icons.edit_rounded,
                        key: ValueKey(isPopoverOpen),
                        size: isPopoverOpen ? 15.5 : 14.5,
                        weight: isPopoverOpen ? 700 : null,
                        color: editIconColor,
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

  Widget _buildStatusTextSwitcher(String statusText, bool isCheckedIn) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.centerLeft,
        children: [
          for (final prev in previousChildren)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Align(alignment: Alignment.centerLeft, child: prev),
            ),
          ?currentChild,
        ],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: CurvedAnimation(
          parent: animation,
          curve: const Interval(0.30, 1.0, curve: Curves.easeOut),
        ),
        child: child,
      ),
      child: Text(
        statusText,
        key: ValueKey<String>(statusText),
        maxLines: 1,
        softWrap: false,
        strutStyle: _capsuleStrut,
        style: TextStyle(
          fontSize: AppStyles.fontCaption,
          fontWeight: FontWeight.w700,
          color: isCheckedIn ? Colors.white : AppColors.slatePrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}