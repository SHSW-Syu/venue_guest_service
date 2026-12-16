import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

import 'package:venue_guest_service/data/services/local_db/venue_schema.dart';

/// ローカルSQLite接続・FFI初期化・スキーマ生成を管理するデータベースエンジン
class AppDatabase {
  final String? customDbPath;

  Database? _database;
  static bool _ffiConfigured = false;

  AppDatabase({this.customDbPath});

  Future<Database> get database async {
    final Database? existing = _database;
    if (existing != null && existing.isOpen) {
      return existing;
    }
    _database = await _open();
    return _database!;
  }

  /// Windows / Linux のみ FFI ドライバへ切替（macOS / iPadOS / iOS は標準 sqflite ネイティブ駆動）
  static void _ensurePlatformDriverInitialized() {
    if (_ffiConfigured || kIsWeb) return;

    if (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux) {
      ffi.sqfliteFfiInit();
      databaseFactory = ffi.databaseFactoryFfi;
    }
    _ffiConfigured = true;
  }

  Future<Database> _open() async {
    _ensurePlatformDriverInitialized();

    final String resolvedPath =
        customDbPath ??
        p.join(await getDatabasesPath(), VenueSchema.databaseFileName);

    debugPrint('SQLite DB Path: $resolvedPath');

    if (!kIsWeb && customDbPath == null) {
      await Directory(p.dirname(resolvedPath)).create(recursive: true);
    }

    return openDatabase(
      resolvedPath,
      version: VenueSchema.schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON;');
      },
      onCreate: (db, version) async {
        await _createAllTables(db);
      },
    );
  }

  Future<void> _createAllTables(DatabaseExecutor executor) async {
    final Batch batch = executor.batch();
    for (final sql in VenueSchema.createTableStatements) {
      batch.execute(sql);
    }
    for (final sql in VenueSchema.createIndexStatements) {
      batch.execute(sql);
    }
    await batch.commit(noResult: true);
  }

  Future<void> resetAllTables() async {
    final Database db = await database;
    await db.transaction((txn) async {
      for (final table in VenueSchema.dropTableOrder) {
        await txn.execute('DROP TABLE IF EXISTS $table;');
      }
      await _createAllTables(txn);
    });
  }

  Future<void> close() async {
    final Database? db = _database;
    _database = null;
    if (db != null && db.isOpen) {
      await db.close();
    }
  }
}