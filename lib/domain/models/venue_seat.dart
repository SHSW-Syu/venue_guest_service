/// 物理座席の規格種別（UI側でピクセル幅・間隔へマッピングするための純粋な意味コード）
enum SeatType {
  standard('STANDARD'),
  wideVvip('WIDE_VVIP');

  final String code;

  const SeatType(this.code);

  static SeatType fromCode(String rawCode) {
    return switch (rawCode.trim().toUpperCase()) {
      'WIDE_VVIP' => SeatType.wideVvip,
      _ => SeatType.standard,
    };
  }
}

/// 会場の物理座席トポロジーモデル（100% 純粋 Dart：列 → 横ブロック → ブロック内席順）
class VenueSeat {
  final String seatId;
  final String displayLabel;
  final String rowCode;
  final int rowOrder;
  final int blockOrder;
  final int seatOrder;
  final String zoneCode;
  final SeatType seatType;

  const VenueSeat({
    required this.seatId,
    required this.displayLabel,
    required this.rowCode,
    required this.rowOrder,
    required this.blockOrder,
    required this.seatOrder,
    required this.zoneCode,
    required this.seatType,
  });

  bool get isWideVvip => seatType == SeatType.wideVvip;

  /// seatId（例: 'VVIP-A-1' / 'VIP-B2'）からゾーン接頭辞を除いた座席番号を抽出
  static String extractSeatNumber(String seatId) {
    final int dashIndex = seatId.indexOf('-');
    if (dashIndex == -1 || dashIndex + 1 >= seatId.length) {
      return seatId;
    }
    return seatId.substring(dashIndex + 1);
  }
}