import 'package:venue_guest_service/domain/models/service_record.dart';

/// 座席セル下部の通常配布アイコンのアニメーション追跡状態
class SeatAnimatedLogEntry {
  final ServiceRecord record;
  bool animateEntry;
  bool isRemoving = false;
  double? lastLeft;

  SeatAnimatedLogEntry({required this.record, required this.animateEntry});
}

/// 座席セル下部アイコン列のX座標補間計算結果および算出エンジン
class SeatServiceSlotLayout {
  static const double rowHeight = 16.0;
  static const double stdCanvasWidth = 72.0;
  static const double vvipCanvasWidth = 106.0;
  static const double iconSize = 15.5;
  static const double ellipsisWidth = 11.0;
  static const double exBadgeWidth = 18.5;
  static const double exBadgeHeight = 13.0;

  final Map<String, double> iconLefts;
  final Set<String> visibleIds;
  final bool hasHidden;
  final double ellipsisLeft;
  final double exLeft;

  const SeatServiceSlotLayout({
    required this.iconLefts,
    required this.visibleIds,
    required this.hasHidden,
    required this.ellipsisLeft,
    required this.exLeft,
  });

  /// 全スロットの目標 X 座標を算出し、モード切替時の左集約・右復原を連続補間する
  static SeatServiceSlotLayout compute({
    required List<SeatAnimatedLogEntry> entries,
    required double canvasWidth,
    required double gap,
    required bool isWideVvip,
    required bool hasOverride,
    required String? focusedServiceKey,
    required double previousEllipsisLeft,
    required double previousExLeft,
  }) {
    final List<SeatAnimatedLogEntry> liveEntries = [
      for (final e in entries)
        if (!e.isRemoving) e,
    ];

    final List<SeatAnimatedLogEntry> orderedLive = focusedServiceKey == null
        ? liveEntries
        : [
            for (final e in liveEntries)
              if (e.record.serviceKey == focusedServiceKey) e,
            for (final e in liveEntries)
              if (e.record.serviceKey != focusedServiceKey) e,
          ];

    final int maxKeepCount = isWideVvip
        ? (hasOverride ? 4 : 6)
        : (hasOverride ? 2 : 4);

    final bool hasHidden = orderedLive.length > maxKeepCount;
    final List<SeatAnimatedLogEntry> visibleLive = hasHidden
        ? orderedLive.sublist(0, maxKeepCount)
        : orderedLive;
    final Set<String> visibleIds = {
      for (final e in visibleLive) e.record.id,
    };

    final List<double> blockWidths = [
      for (int i = 0; i < visibleLive.length; i++) iconSize,
      if (hasHidden) ellipsisWidth,
      if (hasOverride) exBadgeWidth,
    ];

    final double totalWidth = blockWidths.isEmpty
        ? 0.0
        : blockWidths.fold<double>(0.0, (sum, w) => sum + w) +
              gap * (blockWidths.length - 1);

    double cursorX = (canvasWidth - totalWidth) / 2.0;
    final Map<String, double> iconLefts = {};

    for (final entry in visibleLive) {
      iconLefts[entry.record.id] = cursorX;
      entry.lastLeft = cursorX;
      cursorX += iconSize + gap;
    }

    double ellipsisLeft = previousEllipsisLeft;
    if (hasHidden) {
      ellipsisLeft = cursorX;
      cursorX += ellipsisWidth + gap;
    } else if (visibleLive.isNotEmpty) {
      ellipsisLeft = cursorX;
    }

    final double exLeft = hasOverride
        ? cursorX
        : (blockWidths.isEmpty
              ? (canvasWidth - exBadgeWidth) / 2.0
              : cursorX);

    for (final entry in orderedLive) {
      if (!visibleIds.contains(entry.record.id)) {
        iconLefts[entry.record.id] = ellipsisLeft;
        entry.lastLeft = ellipsisLeft;
      }
    }

    for (final entry in entries) {
      if (entry.isRemoving) {
        iconLefts[entry.record.id] =
            entry.lastLeft ?? ((canvasWidth - iconSize) / 2.0);
      }
    }

    return SeatServiceSlotLayout(
      iconLefts: iconLefts,
      visibleIds: visibleIds,
      hasHidden: hasHidden,
      ellipsisLeft: ellipsisLeft,
      exLeft: exLeft,
    );
  }
}