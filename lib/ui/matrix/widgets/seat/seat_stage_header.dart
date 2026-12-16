import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/venue_seat.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// ビューポート幅に応じた座席・通路・ステージの等比スケール寸法（最小基準幅保証＋右端整列）
class SeatTheaterMetrics {
  final double scale;
  final double stageWidth;
  final double stdSeatWidth;
  final double stdSeatGap;
  final double vvipSeatWidth;
  final double vvipTableGap;
  final double aisleWidth;
  final bool needsHorizontalScroll;

  const SeatTheaterMetrics({
    required this.scale,
    required this.stageWidth,
    required this.stdSeatWidth,
    required this.stdSeatGap,
    required this.vvipSeatWidth,
    required this.vvipTableGap,
    required this.aisleWidth,
    required this.needsHorizontalScroll,
  });
}

/// 1列分の座席ブロック構造を保持するシアター行レイアウト集約モデル
class SeatTheaterRowLayout {
  final String rowCode;
  final int rowOrder;
  final Map<int, List<VenueSeat>> _blocks = {};

  SeatTheaterRowLayout({required this.rowCode, required this.rowOrder});

  static const double rowBadgeWidth = 28.0;
  static const double rowBadgeGap = 12.0;
  static const double prefixWidth = rowBadgeWidth + rowBadgeGap;
  static const double defaultStageWidth = 656.0;
  static const double stdSeatWidth = 80.0;
  static const double stdSeatGap = 8.0;
  static const double vvipSeatWidth = 114.0;
  static const double vvipTableGap = 28.0;
  static const double aisleWidth = 32.0;

  void addSeat(VenueSeat seat) {
    _blocks.putIfAbsent(seat.blockOrder, () => []).add(seat);
  }

  bool containsZone(String zoneCode) {
    for (final block in _blocks.values) {
      for (final seat in block) {
        if (seat.zoneCode == zoneCode) return true;
      }
    }
    return false;
  }

  List<List<VenueSeat>> get orderedBlocks {
    final List<int> keys = _blocks.keys.toList()..sort();
    return [for (final k in keys) _blocks[k]!];
  }

  /// DBの物理座席リストを `rowOrder -> blockOrder -> seatOrder` の階層構造へ変換
  static List<SeatTheaterRowLayout> buildRows(List<VenueSeat> seats) {
    final List<VenueSeat> sorted = List<VenueSeat>.of(seats)
      ..sort((a, b) {
        final int r = a.rowOrder.compareTo(b.rowOrder);
        if (r != 0) return r;
        final int bl = a.blockOrder.compareTo(b.blockOrder);
        if (bl != 0) return bl;
        return a.seatOrder.compareTo(b.seatOrder);
      });

    final List<SeatTheaterRowLayout> rows = [];
    for (final seat in sorted) {
      if (rows.isEmpty || rows.last.rowCode != seat.rowCode) {
        rows.add(
          SeatTheaterRowLayout(rowCode: seat.rowCode, rowOrder: seat.rowOrder),
        );
      }
      rows.last.addSeat(seat);
    }
    return rows;
  }

  /// 全列の最小基準ピクセル幅（scale = 1.0 時）からステージバー基準幅を自動算出（標準82席では 656.0px）
  static double measureStageWidth(List<SeatTheaterRowLayout> allRows) {
    if (allRows.isEmpty) return defaultStageWidth;
    double maxWidth = 0.0;

    for (final row in allRows) {
      double rowWidth = 0.0;
      final List<List<VenueSeat>> blocks = row.orderedBlocks;
      for (int b = 0; b < blocks.length; b++) {
        if (b > 0) rowWidth += aisleWidth;
        final List<VenueSeat> blockSeats = blocks[b];
        for (int s = 0; s < blockSeats.length; s++) {
          final VenueSeat seat = blockSeats[s];
          if (s > 0) {
            final bool bothWide =
                blockSeats[s - 1].isWideVvip && seat.isWideVvip;
            rowWidth += bothWide ? vvipTableGap : stdSeatGap;
          }
          rowWidth += seat.isWideVvip ? vvipSeatWidth : stdSeatWidth;
        }
      }
      maxWidth = math.max(maxWidth, rowWidth);
    }
    return maxWidth > 0 ? maxWidth : defaultStageWidth;
  }

  /// 基準幅を超える大規模会場では固定最小寸法＋横スクロールを維持し、余白がある場合は右端マージンへ等比整列
  static SeatTheaterMetrics resolveMetrics({
    required List<SeatTheaterRowLayout> allRows,
    required double availableWidth,
  }) {
    final double baseStageWidth = measureStageWidth(allRows);
    final double baseTotalWidth = prefixWidth + baseStageWidth;

    if (!availableWidth.isFinite || availableWidth <= baseTotalWidth) {
      return SeatTheaterMetrics(
        scale: 1.0,
        stageWidth: baseStageWidth,
        stdSeatWidth: stdSeatWidth,
        stdSeatGap: stdSeatGap,
        vvipSeatWidth: vvipSeatWidth,
        vvipTableGap: vvipTableGap,
        aisleWidth: aisleWidth,
        needsHorizontalScroll:
            availableWidth.isFinite && availableWidth < baseTotalWidth,
      );
    }

    final double targetStageWidth = math.max(
      baseStageWidth,
      availableWidth - prefixWidth - 0.01,
    );
    final double scale = targetStageWidth / baseStageWidth;

    return SeatTheaterMetrics(
      scale: scale,
      stageWidth: targetStageWidth,
      stdSeatWidth: stdSeatWidth * scale,
      stdSeatGap: stdSeatGap * scale,
      vvipSeatWidth: vvipSeatWidth * scale,
      vvipTableGap: vvipTableGap * scale,
      aisleWidth: aisleWidth * scale,
      needsHorizontalScroll: false,
    );
  }
}

/// 座席マトリクス最上部のステージバー／前方列ガイド表示ヘッダー
class SeatStageHeader extends StatelessWidget {
  final double stageWidth;
  final double wingLineWidth;
  final List<SeatTheaterRowLayout> precedingRows;

  const SeatStageHeader({
    super.key,
    required this.stageWidth,
    this.wingLineWidth = 48.0,
    required this.precedingRows,
  });

  @override
  Widget build(BuildContext context) {
    final bool isAdjacentToStage = precedingRows.isEmpty;
    final String frontRangeText = isAdjacentToStage
        ? ''
        : (precedingRows.length == 1
              ? '前方 ${precedingRows.first.rowCode}列'
              : '前方 ${precedingRows.first.rowCode}〜${precedingRows.last.rowCode}列');

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(width: SeatTheaterRowLayout.prefixWidth),
        if (isAdjacentToStage)
          Container(
            width: stageWidth,
            height: 26,
            decoration: BoxDecoration(
              color: AppColors.controlIdleBg,
              borderRadius: BorderRadius.circular(6),
            ),
            alignment: Alignment.center,
            child: const Text(
              'ステージ',
              style: TextStyle(
                fontSize: AppStyles.fontCaption,
                fontWeight: FontWeight.w700,
                letterSpacing: 4.0,
                color: AppColors.slatePrimary,
              ),
            ),
          )
        else
          SizedBox(
            width: stageWidth,
            height: 26,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: wingLineWidth,
                  height: 1,
                  color: AppColors.borderLight,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    '▲ ステージ方向（$frontRangeText）',
                    style: const TextStyle(
                      fontSize: AppStyles.fontCaption,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.0,
                      color: AppColors.slateSecondary,
                    ),
                  ),
                ),
                Container(
                  width: wingLineWidth,
                  height: 1,
                  color: AppColors.borderLight,
                ),
              ],
            ),
          ),
      ],
    );
  }
}