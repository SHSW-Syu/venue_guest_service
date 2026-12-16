import 'package:sqflite/sqflite.dart';

import 'package:venue_guest_service/data/services/local_db/app_database.dart';
import 'package:venue_guest_service/data/services/local_db/venue_database_reader.dart';
import 'package:venue_guest_service/data/services/local_db/venue_database_seeder.dart';
import 'package:venue_guest_service/data/services/local_db/venue_schema.dart';
import 'package:venue_guest_service/data/services/seed_venue_data.dart';
import 'package:venue_guest_service/data/services/venue_data_source.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';

/// SQLite 永続化データソース実装（初回自動シード＆全更新操作のACIDトランザクション保証）
class SqliteVenueService implements VenueDataSource {
  final AppDatabase _appDatabase;

  SqliteVenueService({AppDatabase? appDatabase})
    : _appDatabase = appDatabase ?? AppDatabase();

  @override
  Future<VenueSnapshot> loadSnapshot() async {
    final Database db = await _appDatabase.database;
    await _ensureColumnsMigrated(db);
    await _ensureSeededIfEmpty(db);
    await _normalizeLegacyTimestamps(db);
    return VenueDatabaseReader.readSnapshot(db);
  }

  /// 既存ローカルDBに loss_count / is_override 列が無い場合のみ無停止で自動追加
  Future<void> _ensureColumnsMigrated(Database db) async {
    final catalogCols = await db.rawQuery(
      'PRAGMA table_info(${VenueSchema.tableServiceCatalog});',
    );
    final bool hasLossCol = catalogCols.any((c) => c['name'] == 'loss_count');
    if (!hasLossCol) {
      await db.execute(
        'ALTER TABLE ${VenueSchema.tableServiceCatalog} '
        'ADD COLUMN loss_count INTEGER NOT NULL DEFAULT 0;',
      );
    }

    final logCols = await db.rawQuery(
      'PRAGMA table_info(${VenueSchema.tableServiceLogs});',
    );
    final bool hasOverrideCol = logCols.any((c) => c['name'] == 'is_override');
    if (!hasOverrideCol) {
      await db.execute(
        'ALTER TABLE ${VenueSchema.tableServiceLogs} '
        'ADD COLUMN is_override INTEGER NOT NULL DEFAULT 0;',
      );
    }
  }

  Future<void> _ensureSeededIfEmpty(Database db) async {
    final countRows = await db.rawQuery(
      'SELECT COUNT(*) AS cnt FROM ${VenueSchema.tableVenueSeats};',
    );
    final int seatCount = (countRows.first['cnt'] as int?) ?? 0;
    if (seatCount == 0) {
      await db.transaction((txn) async {
        await VenueDatabaseSeeder.seedAll(txn);
      });
    }
  }

  /// 既存の時刻のみ（HH:mm）レコードをすべて YYYY/MM/DD HH:mm 形式へ冪等マイグレーション
  Future<void> _normalizeLegacyTimestamps(Database db) async {
    const String prefix = '${SeedVenueData.seedEventDate} ';
    await db.rawUpdate(
      "UPDATE ${VenueSchema.tableCustomers} "
      "SET check_in_time = ? || TRIM(check_in_time) "
      "WHERE check_in_time IS NOT NULL AND check_in_time NOT LIKE '%/%';",
      [prefix],
    );
    await db.rawUpdate(
      "UPDATE ${VenueSchema.tableServiceLogs} "
      "SET distributed_at = ? || TRIM(distributed_at) "
      "WHERE distributed_at NOT LIKE '%/%';",
      [prefix],
    );
  }

  @override
  Future<void> updateCheckInStatus({
    required String customerCode,
    required String? checkInTime,
  }) async {
    final Database db = await _appDatabase.database;
    await db.update(
      VenueSchema.tableCustomers,
      {'check_in_time': checkInTime},
      where: 'customer_code = ?',
      whereArgs: [customerCode],
    );
  }

  @override
  Future<void> swapCustomerSeats({
    required String firstCustomerCode,
    required String firstNewSeatId,
    required String secondCustomerCode,
    required String secondNewSeatId,
  }) async {
    final Database db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.update(
        VenueSchema.tableCustomers,
        {'current_seat_id': null},
        where: 'customer_code = ?',
        whereArgs: [firstCustomerCode],
      );
      await txn.update(
        VenueSchema.tableCustomers,
        {'current_seat_id': secondNewSeatId},
        where: 'customer_code = ?',
        whereArgs: [secondCustomerCode],
      );
      await txn.update(
        VenueSchema.tableCustomers,
        {'current_seat_id': firstNewSeatId},
        where: 'customer_code = ?',
        whereArgs: [firstCustomerCode],
      );
    });
  }

  @override
  Future<void> insertServiceLog({
    required String customerCode,
    required ServiceRecord record,
  }) async {
    final Database db = await _appDatabase.database;
    await db.transaction((txn) async {
      final maxRows = await txn.rawQuery(
        'SELECT COALESCE(MAX(sort_order), 0) AS max_ord '
        'FROM ${VenueSchema.tableServiceLogs} WHERE customer_code = ?;',
        [customerCode],
      );
      final int nextOrder = ((maxRows.first['max_ord'] as int?) ?? 0) + 1;

      await txn.insert(VenueSchema.tableServiceLogs, {
        'id': record.id,
        'customer_code': customerCode,
        'service_code': record.serviceKey,
        'distributed_at': record.timestamp,
        'is_override': record.isOverride ? 1 : 0,
        'sort_order': nextOrder,
      });

      await txn.rawUpdate(
        'UPDATE ${VenueSchema.tableServiceCatalog} '
        'SET remaining_stock = remaining_stock - 1 '
        'WHERE service_code = ? AND remaining_stock > 0;',
        [record.serviceKey],
      );
    });
  }

  @override
  Future<void> deleteServiceLog({
    required String recordId,
    required String serviceCode,
  }) async {
    final Database db = await _appDatabase.database;
    await db.transaction((txn) async {
      final int deleted = await txn.delete(
        VenueSchema.tableServiceLogs,
        where: 'id = ?',
        whereArgs: [recordId],
      );
      if (deleted > 0) {
        await txn.rawUpdate(
          'UPDATE ${VenueSchema.tableServiceCatalog} '
          'SET remaining_stock = MIN(total_stock - loss_count, remaining_stock + 1) '
          'WHERE service_code = ?;',
          [serviceCode],
        );
      }
    });
  }

  @override
  Future<void> updateServiceLoss({
    required String serviceCode,
    required int delta,
  }) async {
    if (delta == 0) return;
    final Database db = await _appDatabase.database;
    await db.transaction((txn) async {
      if (delta > 0) {
        await txn.rawUpdate(
          'UPDATE ${VenueSchema.tableServiceCatalog} '
          'SET loss_count = loss_count + ?, remaining_stock = remaining_stock - ? '
          'WHERE service_code = ? AND remaining_stock >= ?;',
          [delta, delta, serviceCode, delta],
        );
      } else {
        final int absDelta = -delta;
        await txn.rawUpdate(
          'UPDATE ${VenueSchema.tableServiceCatalog} '
          'SET loss_count = loss_count - ?, remaining_stock = remaining_stock + ? '
          'WHERE service_code = ? AND loss_count >= ?;',
          [absDelta, absDelta, serviceCode, absDelta],
        );
      }
    });
  }

  @override
  Future<void> replaceCustomerNotes({
    required String customerCode,
    required String noteType,
    required List<GuestNote> notes,
  }) async {
    final Database db = await _appDatabase.database;
    await db.transaction((txn) async {
      await txn.delete(
        VenueSchema.tableCustomerNotes,
        where: 'customer_code = ? AND note_type = ?',
        whereArgs: [customerCode, noteType],
      );
      for (int i = 0; i < notes.length; i++) {
        final item = notes[i];
        await txn.insert(VenueSchema.tableCustomerNotes, {
          'id': item.id,
          'customer_code': customerCode,
          'note_type': noteType,
          'target_service': item.targetService,
          'content': item.content,
          'created_at': item.createdAt,
          'sort_order': i + 1,
        });
      }
    });
  }

  @override
  Future<VenueSnapshot> resetToDemoData() async {
    await _appDatabase.resetAllTables();
    return loadSnapshot();
  }
}