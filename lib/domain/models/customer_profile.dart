import 'customer_arrangement.dart';
import 'guest_note.dart';
import 'service_record.dart';

enum CustomerGender { male, female, unknown }

class AttendanceRecord {
  final String date;
  final String eventName;
  final String seatTier;

  const AttendanceRecord({
    required this.date,
    required this.eventName,
    required this.seatTier,
  });
}

class CustomerProfile {
  final String seatId;
  final String customerCode;
  final String name;
  final String furigana;
  final CustomerGender gender;
  final String vipTier;
  final String organization;
  final String language;

  String? checkInTime;

  final List<CustomerArrangement> arrangements;
  final List<ServiceRecord> serviceLogs;
  final List<GuestNote> specialRequirements;
  final List<GuestNote> serviceFeedbacks;
  final List<AttendanceRecord> attendanceHistory;

  CustomerProfile({
    required this.seatId,
    required this.customerCode,
    required this.name,
    required this.furigana,
    required this.gender,
    required this.vipTier,
    required this.organization,
    required this.language,
    this.checkInTime,
    List<CustomerArrangement>? arrangements,
    List<ServiceRecord>? serviceLogs,
    List<GuestNote>? specialRequirements,
    List<GuestNote>? serviceFeedbacks,
    List<AttendanceRecord>? attendanceHistory,
  }) : arrangements = arrangements ?? [],
       serviceLogs = serviceLogs ?? [],
       specialRequirements = specialRequirements ?? [],
       serviceFeedbacks = serviceFeedbacks ?? [],
       attendanceHistory = attendanceHistory ?? [];

  bool get isCheckedIn => checkInTime != null && checkInTime!.trim().isNotEmpty;

  bool get hasSpecialArrangements => arrangements.isNotEmpty;

  /// 座席セルおよびヘッダーの「！」警告バッジ表示判定（ハイヤー手配のみ等の通常手配では発火しない）
  bool get hasCautionAlert => derivedAlerts.isNotEmpty;

  /// 重複を除いた簡潔な「〇〇注意」タグ一覧を生成
  List<String> get derivedAlerts {
    final seen = <String>{};
    final result = <String>[];
    for (final item in arrangements) {
      final tag = item.derivedAlertTag;
      if (tag != null && seen.add(tag)) {
        result.add(tag);
      }
    }
    return result;
  }

  /// 座席変更時に全接遇データ・固有会員ランク・入場時刻を引き継いだまま新しい seatId へ付け替える
  CustomerProfile copyWithSeatId(String newSeatId) {
    return CustomerProfile(
      seatId: newSeatId,
      customerCode: customerCode,
      name: name,
      furigana: furigana,
      gender: gender,
      vipTier: vipTier,
      organization: organization,
      language: language,
      checkInTime: checkInTime,
      arrangements: List<CustomerArrangement>.of(arrangements),
      serviceLogs: List<ServiceRecord>.of(serviceLogs),
      specialRequirements: List<GuestNote>.of(specialRequirements),
      serviceFeedbacks: List<GuestNote>.of(serviceFeedbacks),
      attendanceHistory: List<AttendanceRecord>.of(attendanceHistory),
    );
  }
}