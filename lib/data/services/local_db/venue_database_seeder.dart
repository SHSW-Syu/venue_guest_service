import 'package:sqflite/sqflite.dart';

import 'package:venue_guest_service/data/services/local_db/venue_schema.dart';
import 'package:venue_guest_service/data/services/seed_venue_data.dart';
import 'package:venue_guest_service/data/services/venue_data_source.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';

/// 空のSQLiteデータベースへ初期デモデータ（82席＋顧客台帳＋在庫マスタ）を一括投入するシーダー
abstract final class VenueDatabaseSeeder {
  static const List<String> _orderedServiceKeys = [
    'Champagne',
    'Snack',
    'Gift',
  ];

  static Future<void> seedAll(DatabaseExecutor executor) async {
    final Batch batch = executor.batch();

    _seedServiceCatalogAndRules(batch);

    final List<VenueSeat> seats =
        DefaultVenueLayoutBuilder.buildDefaultSeats();
    _seedVenueSeats(batch, seats);

    final Map<String, CustomerProfile> customers =
        DefaultVenueLayoutBuilder.buildFullCustomerManifest(seats);
    _seedCustomersAndDetails(batch, customers);

    await batch.commit(noResult: true);
  }

  static void _seedServiceCatalogAndRules(Batch batch) {
    final Map<String, Map<String, dynamic>> initialInv =
        SeedVenueData.createInitialInventory();

    for (int i = 0; i < _orderedServiceKeys.length; i++) {
      final String key = _orderedServiceKeys[i];
      final Map<String, dynamic> item = initialInv[key]!;
      batch.insert(VenueSchema.tableServiceCatalog, {
        'service_code': key,
        'label': item['label'] as String,
        'total_stock': item['total'] as int,
        'remaining_stock': item['remaining'] as int,
        'loss_count': (item['loss'] as int?) ?? 0,
        'max_per_guest':
            DefaultVenueLayoutBuilder.defaultServiceLimits[key] ?? 1,
        'sort_order': i + 1,
      });
    }

    for (final tier in MembershipTier.values) {
      for (final serviceCode in tier.allowedServices) {
        batch.insert(VenueSchema.tableZoneServiceRules, {
          'zone_code': tier.zoneKey,
          'service_code': serviceCode,
        });
      }
    }
  }

  static void _seedVenueSeats(Batch batch, List<VenueSeat> seats) {
    for (final seat in seats) {
      batch.insert(VenueSchema.tableVenueSeats, {
        'seat_id': seat.seatId,
        'display_label': seat.displayLabel,
        'row_code': seat.rowCode,
        'row_order': seat.rowOrder,
        'block_order': seat.blockOrder,
        'seat_order': seat.seatOrder,
        'zone_code': seat.zoneCode,
        'seat_type': seat.seatType.code,
      });
    }
  }

  static void _seedCustomersAndDetails(
    Batch batch,
    Map<String, CustomerProfile> customersBySeat,
  ) {
    for (final entry in customersBySeat.entries) {
      final String seatId = entry.key;
      final CustomerProfile c = entry.value;

      batch.insert(VenueSchema.tableCustomers, {
        'customer_code': c.customerCode,
        'current_seat_id': seatId,
        'name': c.name,
        'furigana': c.furigana,
        'gender': c.gender.name,
        'vip_tier': c.vipTier,
        'organization': c.organization,
        'language': c.language,
        'check_in_time': c.checkInTime,
      });

      for (int i = 0; i < c.arrangements.length; i++) {
        final arr = c.arrangements[i];
        batch.insert(VenueSchema.tableCustomerArrangements, {
          'id': 'arr_${c.customerCode}_$i',
          'customer_code': c.customerCode,
          'category_code': arr.category.name,
          'sub_item_code': arr.subItem.name,
          'note': arr.trimmedNote,
          'sort_order': i + 1,
        });
      }

      for (int i = 0; i < c.serviceLogs.length; i++) {
        final log = c.serviceLogs[i];
        batch.insert(VenueSchema.tableServiceLogs, {
          'id': log.id,
          'customer_code': c.customerCode,
          'service_code': log.serviceKey,
          'distributed_at': log.timestamp,
          'is_override': log.isOverride ? 1 : 0,
          'sort_order': i + 1,
        });
      }

      _seedNotes(batch, c.customerCode, 'requirement', c.specialRequirements);
      _seedNotes(batch, c.customerCode, 'feedback', c.serviceFeedbacks);

      for (int i = 0; i < c.attendanceHistory.length; i++) {
        final att = c.attendanceHistory[i];
        batch.insert(VenueSchema.tableAttendanceHistories, {
          'id': 'att_${c.customerCode}_$i',
          'customer_code': c.customerCode,
          'event_date': att.date,
          'event_name': att.eventName,
          'seat_tier': att.seatTier,
          'sort_order': i + 1,
        });
      }
    }
  }

  static void _seedNotes(
    Batch batch,
    String customerCode,
    String noteType,
    List<GuestNote> items,
  ) {
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      batch.insert(VenueSchema.tableCustomerNotes, {
        'id': item.id,
        'customer_code': customerCode,
        'note_type': noteType,
        'target_service': item.targetService,
        'content': item.content,
        'created_at': item.createdAt,
        'sort_order': i + 1,
      });
    }
  }
}