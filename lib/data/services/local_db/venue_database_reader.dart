import 'package:sqflite/sqflite.dart';

import 'package:venue_guest_service/data/services/local_db/venue_schema.dart';
import 'package:venue_guest_service/data/services/venue_data_source.dart';
import 'package:venue_guest_service/domain/models/customer_arrangement.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';

/// SQLite 各テーブルから VenueSnapshot を一括復元する読み取り専用リーダー
abstract final class VenueDatabaseReader {
  static Future<VenueSnapshot> readSnapshot(Database db) async {
    final List<VenueSeat> seats = await _readSeats(db);
    final Map<String, Map<String, dynamic>> inventory = {};
    final Map<String, int> serviceMaxLimits = {};
    final Map<String, Set<String>> zoneAllowedServices = {};
    final Map<String, CustomerProfile> customersBySeat = {};

    await _loadServiceCatalog(db, inventory, serviceMaxLimits);
    await _loadZoneRules(db, zoneAllowedServices);
    await _loadCustomers(db, customersBySeat, inventory);

    return VenueSnapshot(
      seats: seats,
      inventory: inventory,
      serviceMaxLimits: serviceMaxLimits,
      zoneAllowedServices: zoneAllowedServices,
      customersBySeat: customersBySeat,
    );
  }

  static Future<List<VenueSeat>> _readSeats(Database db) async {
    final rows = await db.query(
      VenueSchema.tableVenueSeats,
      orderBy: 'row_order ASC, block_order ASC, seat_order ASC',
    );
    return [
      for (final row in rows)
        VenueSeat(
          seatId: row['seat_id'] as String,
          displayLabel: row['display_label'] as String,
          rowCode: row['row_code'] as String,
          rowOrder: row['row_order'] as int,
          blockOrder: row['block_order'] as int,
          seatOrder: row['seat_order'] as int,
          zoneCode: row['zone_code'] as String,
          seatType: SeatType.fromCode(row['seat_type'] as String),
        ),
    ];
  }

  static Future<void> _loadServiceCatalog(
    Database db,
    Map<String, Map<String, dynamic>> inventory,
    Map<String, int> limits,
  ) async {
    final rows = await db.query(
      VenueSchema.tableServiceCatalog,
      orderBy: 'sort_order ASC',
    );
    for (final row in rows) {
      final String code = row['service_code'] as String;
      final int total = row['total_stock'] as int;
      final int remaining = row['remaining_stock'] as int;
      final int loss = (row['loss_count'] as int?) ?? 0;
      inventory[code] = {
        'label': row['label'] as String,
        'total': total,
        'distributed': (total - remaining - loss).clamp(0, total),
        'override': 0,
        'loss': loss,
        'remaining': remaining,
      };
      limits[code] = row['max_per_guest'] as int;
    }
  }

  static Future<void> _loadZoneRules(
    Database db,
    Map<String, Set<String>> zoneRules,
  ) async {
    final rows = await db.query(VenueSchema.tableZoneServiceRules);
    for (final row in rows) {
      final String zone = row['zone_code'] as String;
      final String service = row['service_code'] as String;
      zoneRules.putIfAbsent(zone, () => <String>{}).add(service);
    }
  }

  static Future<void> _loadCustomers(
    Database db,
    Map<String, CustomerProfile> customersBySeat,
    Map<String, Map<String, dynamic>> inventory,
  ) async {
    final customerRows = await db.query(
      VenueSchema.tableCustomers,
      where: 'current_seat_id IS NOT NULL',
    );
    final arrangementRows = await db.query(
      VenueSchema.tableCustomerArrangements,
      orderBy: 'sort_order ASC',
    );
    final logRows = await db.query(
      VenueSchema.tableServiceLogs,
      orderBy: 'sort_order ASC',
    );
    final noteRows = await db.query(
      VenueSchema.tableCustomerNotes,
      orderBy: 'sort_order ASC',
    );
    final historyRows = await db.query(
      VenueSchema.tableAttendanceHistories,
      orderBy: 'sort_order ASC',
    );

    final Map<String, List<CustomerArrangement>> arrMap = {};
    for (final r in arrangementRows) {
      final String code = r['customer_code'] as String;
      final String subName = r['sub_item_code'] as String;
      final ArrangementSubItem subItem = ArrangementSubItem.values.firstWhere(
        (e) => e.name == subName,
        orElse: () => ArrangementSubItem.environmentCare,
      );
      arrMap
          .putIfAbsent(code, () => [])
          .add(
            CustomerArrangement(subItem: subItem, note: r['note'] as String?),
          );
    }

    final Map<String, List<ServiceRecord>> logMap = {};
    for (final r in logRows) {
      final String code = r['customer_code'] as String;
      final String serviceCode = r['service_code'] as String;
      final bool isOverride = ((r['is_override'] as int?) ?? 0) == 1;

      if (isOverride && inventory.containsKey(serviceCode)) {
        inventory[serviceCode]!['override'] =
            ((inventory[serviceCode]!['override'] as int?) ?? 0) + 1;
      }

      logMap.putIfAbsent(code, () => []).add(
        ServiceRecord(
          id: r['id'] as String,
          serviceKey: serviceCode,
          timestamp: r['distributed_at'] as String,
          isOverride: isOverride,
        ),
      );
    }

    final Map<String, List<GuestNote>> reqMap = {};
    final Map<String, List<GuestNote>> fbMap = {};
    for (final r in noteRows) {
      final String code = r['customer_code'] as String;
      final String type = r['note_type'] as String;
      final GuestNote item = GuestNote(
        id: r['id'] as String,
        targetService: r['target_service'] as String?,
        content: r['content'] as String,
        createdAt: r['created_at'] as String,
      );
      if (type == 'requirement') {
        reqMap.putIfAbsent(code, () => []).add(item);
      } else {
        fbMap.putIfAbsent(code, () => []).add(item);
      }
    }

    final Map<String, List<AttendanceRecord>> historyMap = {};
    for (final r in historyRows) {
      final String code = r['customer_code'] as String;
      historyMap.putIfAbsent(code, () => []).add(
        AttendanceRecord(
          date: r['event_date'] as String,
          eventName: r['event_name'] as String,
          seatTier: r['seat_tier'] as String,
        ),
      );
    }

    for (final r in customerRows) {
      final String seatId = r['current_seat_id'] as String;
      final String code = r['customer_code'] as String;
      final String genderName = r['gender'] as String;
      final CustomerGender gender = CustomerGender.values.firstWhere(
        (e) => e.name == genderName,
        orElse: () => CustomerGender.unknown,
      );

      customersBySeat[seatId] = CustomerProfile(
        seatId: seatId,
        customerCode: code,
        name: r['name'] as String,
        furigana: r['furigana'] as String,
        gender: gender,
        vipTier: r['vip_tier'] as String,
        organization: r['organization'] as String,
        language: r['language'] as String,
        checkInTime: r['check_in_time'] as String?,
        arrangements: arrMap[code],
        serviceLogs: logMap[code],
        specialRequirements: reqMap[code],
        serviceFeedbacks: fbMap[code],
        attendanceHistory: historyMap[code],
      );
    }
  }
}