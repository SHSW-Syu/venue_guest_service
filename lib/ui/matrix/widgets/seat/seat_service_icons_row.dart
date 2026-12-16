import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

import 'seat_service_slot_layout.dart';

/// 座席セル下部の配布アイコン列（座標補間による左移動・右復原アニメーション＋溢れ時「…」＋特例「EX」）
class SeatServiceIconsRow extends StatefulWidget {
  final String customerCode;
  final List<ServiceRecord> serviceLogs;
  final String? activeServiceKey;
  final bool isDistributing;
  final bool isCanceling;
  final bool isAnyActionMode;
  final bool isWideVvip;
  final Color zoneThemeColor;

  const SeatServiceIconsRow({
    super.key,
    required this.customerCode,
    required this.serviceLogs,
    required this.activeServiceKey,
    required this.isDistributing,
    required this.isCanceling,
    required this.isAnyActionMode,
    required this.isWideVvip,
    required this.zoneThemeColor,
  });

  @override
  State<SeatServiceIconsRow> createState() => _SeatServiceIconsRowState();
}

class _SeatServiceIconsRowState extends State<SeatServiceIconsRow> {
  static const Duration _slideDuration = Duration(milliseconds: 320);
  static const Duration _entryExitDuration = Duration(milliseconds: 280);
  static const Duration _colorAnimDuration = Duration(milliseconds: 420);

  late List<SeatAnimatedLogEntry> _normalEntries;
  double _lastEllipsisLeft = 0.0;
  double _lastExLeft = 0.0;

  @override
  void initState() {
    super.initState();
    _normalEntries = _buildInitialEntries();
  }

  @override
  void didUpdateWidget(covariant SeatServiceIconsRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customerCode != widget.customerCode) {
      _normalEntries = _buildInitialEntries();
      return;
    }

    final List<ServiceRecord> incomingNormals = [
      for (final record in widget.serviceLogs)
        if (!record.isOverride) record,
    ];
    final Set<String> incomingIds = {for (final r in incomingNormals) r.id};

    for (final entry in _normalEntries) {
      if (!incomingIds.contains(entry.record.id)) entry.isRemoving = true;
    }

    final Set<String> trackedIds = {
      for (final e in _normalEntries) e.record.id,
    };
    for (int i = 0; i < incomingNormals.length; i++) {
      final ServiceRecord record = incomingNormals[i];
      if (trackedIds.add(record.id)) {
        _normalEntries.insert(
          i.clamp(0, _normalEntries.length),
          SeatAnimatedLogEntry(record: record, animateEntry: true),
        );
      }
    }
  }

  List<SeatAnimatedLogEntry> _buildInitialEntries() => [
    for (final record in widget.serviceLogs)
      if (!record.isOverride)
        SeatAnimatedLogEntry(record: record, animateEntry: false),
  ];

  void _pruneRemovedEntry(String recordId) {
    if (!mounted) return;
    setState(() {
      _normalEntries.removeWhere(
        (e) => e.isRemoving && e.record.id == recordId,
      );
    });
  }

  IconData _getServiceIcon(String key) => switch (key) {
    'Champagne' => Icons.wine_bar_outlined,
    'Snack' => Icons.local_cafe_outlined,
    'Gift' => Icons.card_giftcard_outlined,
    _ => Icons.inventory_2_outlined,
  };

  Color _resolveAmbientZoneColor({
    required bool isServiceFocus,
    double normalAlpha = 0.85,
  }) {
    final double alpha = isServiceFocus
        ? 0.22
        : (widget.isAnyActionMode ? 0.38 : normalAlpha);
    return widget.zoneThemeColor.withValues(alpha: alpha);
  }

  @override
  Widget build(BuildContext context) {
    final bool isServiceFocus =
        (widget.isDistributing || widget.isCanceling) &&
        widget.activeServiceKey != null;
    final double canvasWidth = widget.isWideVvip
        ? SeatServiceSlotLayout.vvipCanvasWidth
        : SeatServiceSlotLayout.stdCanvasWidth;

    final List<ServiceRecord> overrideRecords = [
      for (final r in widget.serviceLogs)
        if (r.isOverride) r,
    ];
    final bool hasOverride = overrideRecords.isNotEmpty;
    final bool overrideMatchesActive =
        isServiceFocus &&
        overrideRecords.any((r) => r.serviceKey == widget.activeServiceKey);

    final SeatServiceSlotLayout layout = SeatServiceSlotLayout.compute(
      entries: _normalEntries,
      canvasWidth: canvasWidth,
      gap: widget.isWideVvip ? 1.8 : 2.0,
      isWideVvip: widget.isWideVvip,
      hasOverride: hasOverride,
      focusedServiceKey: isServiceFocus ? widget.activeServiceKey : null,
      previousEllipsisLeft: _lastEllipsisLeft,
      previousExLeft: _lastExLeft,
    );
    _lastEllipsisLeft = layout.ellipsisLeft;
    _lastExLeft = layout.exLeft;

    return AnimatedSwitcher(
      duration: _entryExitDuration,
      child: SizedBox(
        key: ValueKey<String>(widget.customerCode),
        width: canvasWidth,
        height: SeatServiceSlotLayout.rowHeight,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final entry in _normalEntries)
              _buildSlidingIconItem(
                entry: entry,
                targetLeft: layout.iconLefts[entry.record.id] ?? 0.0,
                isVisibleInSlot: layout.visibleIds.contains(entry.record.id),
                isServiceFocus: isServiceFocus,
              ),
            _buildSlidingEllipsis(
              targetLeft: layout.ellipsisLeft,
              isVisible: layout.hasHidden,
              isServiceFocus: isServiceFocus,
            ),
            _buildSlidingExBadge(
              targetLeft: layout.exLeft,
              isVisible: hasOverride,
              isTargetHighlighted: overrideMatchesActive,
              isServiceFocus: isServiceFocus,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSlidingIconItem({
    required SeatAnimatedLogEntry entry,
    required double targetLeft,
    required bool isVisibleInSlot,
    required bool isServiceFocus,
  }) {
    final String serviceKey = entry.record.serviceKey;
    final bool isTargetService =
        isServiceFocus && serviceKey == widget.activeServiceKey;
    final Color targetColor = isTargetService
        ? (widget.isCanceling ? AppColors.alertText : AppColors.accentBlue)
        : _resolveAmbientZoneColor(isServiceFocus: isServiceFocus);

    final double beginT = entry.animateEntry ? 0.0 : 1.0;
    final double endT = (entry.isRemoving || !isVisibleInSlot) ? 0.0 : 1.0;

    return AnimatedPositioned(
      key: ValueKey<String>(entry.record.id),
      duration: _slideDuration,
      curve: Curves.easeInOutCubic,
      left: targetLeft,
      top: 0,
      bottom: 0,
      width: SeatServiceSlotLayout.iconSize,
      child: TweenAnimationBuilder<double>(
        duration: _entryExitDuration,
        curve: Curves.easeOutCubic,
        tween: Tween<double>(begin: beginT, end: endT),
        onEnd: () {
          entry.animateEntry = false;
          if (entry.isRemoving) _pruneRemovedEntry(entry.record.id);
        },
        builder: (_, t, child) {
          final double clamped = t.clamp(0.0, 1.0);
          return Opacity(
            opacity: clamped,
            child: Transform.scale(scale: 0.55 + 0.45 * clamped, child: child),
          );
        },
        child: Center(
          child: TweenAnimationBuilder<Color?>(
            duration: _colorAnimDuration,
            curve: Curves.easeInOutSine,
            tween: ColorTween(end: targetColor),
            builder: (_, animColor, _) => AnimatedScale(
              duration: _entryExitDuration,
              curve: Curves.easeOutCubic,
              scale: isTargetService ? 1.06 : 1.0,
              child: Icon(
                _getServiceIcon(serviceKey),
                size: SeatServiceSlotLayout.iconSize,
                color: animColor ?? targetColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlidingEllipsis({
    required double targetLeft,
    required bool isVisible,
    required bool isServiceFocus,
  }) {
    final Color ellipsisColor = _resolveAmbientZoneColor(
      isServiceFocus: isServiceFocus,
      normalAlpha: 0.72,
    );

    return AnimatedPositioned(
      key: const ValueKey<String>('slot_ellipsis'),
      duration: _slideDuration,
      curve: Curves.easeInOutCubic,
      left: targetLeft,
      top: 0,
      bottom: 0,
      width: SeatServiceSlotLayout.ellipsisWidth,
      child: IgnorePointer(
        child: AnimatedOpacity(
          duration: _entryExitDuration,
          curve: Curves.easeOutCubic,
          opacity: isVisible ? 1.0 : 0.0,
          child: Center(
            child: TweenAnimationBuilder<Color?>(
              duration: _colorAnimDuration,
              curve: Curves.easeInOutSine,
              tween: ColorTween(end: ellipsisColor),
              builder: (_, animColor, _) => Icon(
                Icons.more_horiz_rounded,
                size: 11.0,
                color: animColor ?? ellipsisColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlidingExBadge({
    required double targetLeft,
    required bool isVisible,
    required bool isTargetHighlighted,
    required bool isServiceFocus,
  }) {
    final Color targetColor = isTargetHighlighted
        ? (widget.isCanceling ? AppColors.alertText : AppColors.accentBlue)
        : _resolveAmbientZoneColor(isServiceFocus: isServiceFocus);
    final Color highlightedFill = widget.isCanceling
        ? AppColors.alertBg
        : AppColors.accentBlueLight;

    return AnimatedPositioned(
      key: const ValueKey<String>('slot_ex_badge'),
      duration: _slideDuration,
      curve: Curves.easeInOutCubic,
      left: targetLeft,
      top:
          (SeatServiceSlotLayout.rowHeight -
              SeatServiceSlotLayout.exBadgeHeight) /
          2.0,
      width: SeatServiceSlotLayout.exBadgeWidth,
      height: SeatServiceSlotLayout.exBadgeHeight,
      child: IgnorePointer(
        child: AnimatedScale(
          duration: _entryExitDuration,
          curve: Curves.easeOutCubic,
          scale: isVisible ? 1.0 : 0.6,
          child: AnimatedOpacity(
            duration: _entryExitDuration,
            curve: Curves.easeOutCubic,
            opacity: isVisible ? 1.0 : 0.0,
            child: TweenAnimationBuilder<Color?>(
              duration: _colorAnimDuration,
              curve: Curves.easeInOutSine,
              tween: ColorTween(end: targetColor),
              builder: (_, animColor, _) {
                final Color effective = animColor ?? targetColor;
                return Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isTargetHighlighted
                        ? highlightedFill
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(3.2),
                    border: Border.all(color: effective, width: 1.1),
                  ),
                  child: Text(
                    'EX',
                    style: TextStyle(
                      fontSize: 8.4,
                      fontWeight: FontWeight.w800,
                      height: 1.0,
                      letterSpacing: 0.1,
                      color: effective,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}