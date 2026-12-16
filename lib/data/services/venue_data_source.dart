import 'package:venue_guest_service/data/services/seed_venue_data.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';

/// 起動時およびリセット時に Repository のメモリキャッシュへ一括展開する初期スナップショット
class VenueSnapshot {
  final List<VenueSeat> seats;
  final Map<String, Map<String, dynamic>> inventory;
  final Map<String, int> serviceMaxLimits;
  final Map<String, Set<String>> zoneAllowedServices;
  final Map<String, CustomerProfile> customersBySeat;

  const VenueSnapshot({
    required this.seats,
    required this.inventory,
    required this.serviceMaxLimits,
    required this.zoneAllowedServices,
    required this.customersBySeat,
  });
}

/// データソース抽象インターフェース（SQLite / InMemory Mock / 将来のクラウド同期を統一）
abstract interface class VenueDataSource {
  Future<VenueSnapshot> loadSnapshot();

  Future<void> updateCheckInStatus({
    required String customerCode,
    required String? checkInTime,
  });

  Future<void> swapCustomerSeats({
    required String firstCustomerCode,
    required String firstNewSeatId,
    required String secondCustomerCode,
    required String secondNewSeatId,
  });

  Future<void> insertServiceLog({
    required String customerCode,
    required ServiceRecord record,
  });

  Future<void> deleteServiceLog({
    required String recordId,
    required String serviceCode,
  });

  Future<void> updateServiceLoss({
    required String serviceCode,
    required int delta,
  });

  Future<void> replaceCustomerNotes({
    required String customerCode,
    required String noteType,
    required List<GuestNote> notes,
  });

  Future<VenueSnapshot> resetToDemoData();
}

/// 標準会場（全12列・82席：A/B列「2-2ワイド-2」、C〜M列「2-3-2」）の初期トポロジー生成
abstract final class DefaultVenueLayoutBuilder {
  static const List<String> _rowCodes = [
    'A',
    'B',
    'C',
    'D',
    'E',
    'F',
    'G',
    'H',
    'J',
    'K',
    'L',
    'M',
  ];

  static const Map<String, int> defaultServiceLimits = {
    'Champagne': 3,
    'Snack': 2,
    'Gift': 1,
  };

  static List<VenueSeat> buildDefaultSeats() {
    final List<VenueSeat> seats = [];

    for (int r = 0; r < _rowCodes.length; r++) {
      final String row = _rowCodes[r];
      final int rowOrder = r + 1;
      final bool isFrontMixed = row == 'A' || row == 'B';
      final bool isVipRow = isFrontMixed || row == 'C' || row == 'D';
      final String stdZone = isVipRow ? 'VIP' : 'General';

      // Block 1（左翼2席）
      for (int s = 1; s <= 2; s++) {
        seats.add(
          VenueSeat(
            seatId: '$stdZone-$row-$s',
            displayLabel: '$row-$s',
            rowCode: row,
            rowOrder: rowOrder,
            blockOrder: 1,
            seatOrder: s,
            zoneCode: stdZone,
            seatType: SeatType.standard,
          ),
        );
      }

      // Block 2（中央：A・B列はVVIPワイド2席、C列以降は標準3席）
      if (isFrontMixed) {
        for (int i = 0; i < 2; i++) {
          final int num = 3 + i;
          seats.add(
            VenueSeat(
              seatId: 'VVIP-$row-$num',
              displayLabel: '$row-$num',
              rowCode: row,
              rowOrder: rowOrder,
              blockOrder: 2,
              seatOrder: i + 1,
              zoneCode: 'VVIP',
              seatType: SeatType.wideVvip,
            ),
          );
        }
      } else {
        for (int i = 0; i < 3; i++) {
          final int num = 3 + i;
          seats.add(
            VenueSeat(
              seatId: '$stdZone-$row-$num',
              displayLabel: '$row-$num',
              rowCode: row,
              rowOrder: rowOrder,
              blockOrder: 2,
              seatOrder: i + 1,
              zoneCode: stdZone,
              seatType: SeatType.standard,
            ),
          );
        }
      }

      // Block 3（右翼2席：A・B列は5〜6番、C列以降は6〜7番）
      final int rightStart = isFrontMixed ? 5 : 6;
      for (int i = 0; i < 2; i++) {
        final int num = rightStart + i;
        seats.add(
          VenueSeat(
            seatId: '$stdZone-$row-$num',
            displayLabel: '$row-$num',
            rowCode: row,
            rowOrder: rowOrder,
            blockOrder: 3,
            seatOrder: i + 1,
            zoneCode: stdZone,
            seatType: SeatType.standard,
          ),
        );
      }
    }
    return seats;
  }

  /// 全82席分の初期顧客マップを構築（customerCode の一意性を100%保証）
  static Map<String, CustomerProfile> buildFullCustomerManifest(
    List<VenueSeat> seats,
  ) {
    final Map<String, CustomerProfile> seeded =
        SeedVenueData.createInitialCustomers();
    final Set<String> usedCodes = {
      for (final c in seeded.values) c.customerCode,
    };
    final Map<String, CustomerProfile> manifest = {};

    for (int i = 0; i < seats.length; i++) {
      final String seatId = seats[i].seatId;
      final CustomerProfile? predefined = seeded[seatId];
      if (predefined != null) {
        manifest[seatId] = predefined;
        continue;
      }

      CustomerProfile generated = SeedVenueData.generateFallbackCustomer(
        seatId,
      );
      if (!usedCodes.add(generated.customerCode)) {
        final MembershipTier tier = MembershipTier.fromSeatId(seatId);
        final String uniqueCode =
            '${tier.idPrefix}-2026-${(1000 + i).toString().padLeft(4, '0')}';
        usedCodes.add(uniqueCode);
        generated = CustomerProfile(
          seatId: generated.seatId,
          customerCode: uniqueCode,
          name: generated.name,
          furigana: generated.furigana,
          gender: generated.gender,
          vipTier: generated.vipTier,
          organization: generated.organization,
          language: generated.language,
          checkInTime: generated.checkInTime,
          arrangements: generated.arrangements,
          serviceLogs: generated.serviceLogs,
          specialRequirements: generated.specialRequirements,
          serviceFeedbacks: generated.serviceFeedbacks,
          attendanceHistory: generated.attendanceHistory,
        );
      }
      manifest[seatId] = generated;
    }
    return manifest;
  }
}

/// テスト・Webプレビュー用のオンメモリ Mock データソース実装
class InMemoryVenueDataSource implements VenueDataSource {
  @override
  Future<VenueSnapshot> loadSnapshot() async {
    final List<VenueSeat> seats =
        DefaultVenueLayoutBuilder.buildDefaultSeats();
    return VenueSnapshot(
      seats: seats,
      inventory: SeedVenueData.createInitialInventory(),
      serviceMaxLimits: Map<String, int>.of(
        DefaultVenueLayoutBuilder.defaultServiceLimits,
      ),
      zoneAllowedServices: {
        for (final tier in MembershipTier.values)
          tier.zoneKey: Set<String>.of(tier.allowedServices),
      },
      customersBySeat: DefaultVenueLayoutBuilder.buildFullCustomerManifest(
        seats,
      ),
    );
  }

  @override
  Future<void> updateCheckInStatus({
    required String customerCode,
    required String? checkInTime,
  }) async {}

  @override
  Future<void> swapCustomerSeats({
    required String firstCustomerCode,
    required String firstNewSeatId,
    required String secondCustomerCode,
    required String secondNewSeatId,
  }) async {}

  @override
  Future<void> insertServiceLog({
    required String customerCode,
    required ServiceRecord record,
  }) async {}

  @override
  Future<void> deleteServiceLog({
    required String recordId,
    required String serviceCode,
  }) async {}

  @override
  Future<void> updateServiceLoss({
    required String serviceCode,
    required int delta,
  }) async {}

  @override
  Future<void> replaceCustomerNotes({
    required String customerCode,
    required String noteType,
    required List<GuestNote> notes,
  }) async {}

  @override
  Future<VenueSnapshot> resetToDemoData() => loadSnapshot();
}