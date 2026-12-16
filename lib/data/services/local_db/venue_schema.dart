/// 会場コンシェルジュDBのスキーマ定義（SQLite / PostgreSQL 双方と親和性の高い標準SQL構成）
abstract final class VenueSchema {
  static const String databaseFileName = 'venue_concierge.db';
  static const int schemaVersion = 1;

  // テーブル名定数
  static const String tableServiceCatalog = 'service_catalog';
  static const String tableZoneServiceRules = 'zone_service_rules';
  static const String tableVenueSeats = 'venue_seats';
  static const String tableCustomers = 'customers';
  static const String tableCustomerArrangements = 'customer_arrangements';
  static const String tableServiceLogs = 'service_logs';
  static const String tableCustomerNotes = 'customer_notes';
  static const String tableAttendanceHistories = 'attendance_histories';

  /// 外部キー依存順（親 → 子）に並べた CREATE TABLE 文一覧
  static const List<String> createTableStatements = [
    // 1. サービス品目・在庫マスタ（負在庫・ロス整合性をDB制約で防止）
    '''
    CREATE TABLE $tableServiceCatalog (
      service_code TEXT PRIMARY KEY,
      label TEXT NOT NULL,
      total_stock INTEGER NOT NULL CHECK (total_stock >= 0),
      remaining_stock INTEGER NOT NULL CHECK (remaining_stock >= 0),
      loss_count INTEGER NOT NULL DEFAULT 0 CHECK (
        loss_count >= 0 AND remaining_stock + loss_count <= total_stock
      ),
      max_per_guest INTEGER NOT NULL CHECK (max_per_guest >= 1),
      sort_order INTEGER NOT NULL
    );
    ''',

    // 2. エリア別サービス提供権限マスタ
    '''
    CREATE TABLE $tableZoneServiceRules (
      zone_code TEXT NOT NULL CHECK (zone_code IN ('VVIP', 'VIP', 'General')),
      service_code TEXT NOT NULL REFERENCES $tableServiceCatalog(service_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
      PRIMARY KEY (zone_code, service_code)
    );
    ''',

    // 3. 物理座席トポロジー（row -> block -> seat の3階層座標で横広会場の拡張にも対応）
    '''
    CREATE TABLE $tableVenueSeats (
      seat_id TEXT PRIMARY KEY,
      display_label TEXT NOT NULL,
      row_code TEXT NOT NULL,
      row_order INTEGER NOT NULL,
      block_order INTEGER NOT NULL CHECK (block_order >= 1),
      seat_order INTEGER NOT NULL CHECK (seat_order >= 1),
      zone_code TEXT NOT NULL CHECK (zone_code IN ('VVIP', 'VIP', 'General')),
      seat_type TEXT NOT NULL CHECK (seat_type IN ('STANDARD', 'WIDE_VVIP')),
      UNIQUE (row_code, block_order, seat_order)
    );
    ''',

    // 4. 顧客台帳・チェックイン状態（vip_tier は顧客固有ステータス、座席変更時は current_seat_id のみ更新）
    '''
    CREATE TABLE $tableCustomers (
      customer_code TEXT PRIMARY KEY,
      current_seat_id TEXT UNIQUE REFERENCES $tableVenueSeats(seat_id)
        ON UPDATE CASCADE ON DELETE SET NULL,
      name TEXT NOT NULL,
      furigana TEXT NOT NULL,
      gender TEXT NOT NULL CHECK (gender IN ('male', 'female', 'unknown')),
      vip_tier TEXT NOT NULL CHECK (
        vip_tier IN ('ロイヤル会員', 'プレミアム会員', 'スタンダード会員')
      ),
      organization TEXT NOT NULL,
      language TEXT NOT NULL,
      check_in_time TEXT
    );
    ''',

    // 5. 個別手配・配慮事項（事前Webフォーム連携：同一顧客の同一小項目重複をUNIQUE制約で防止）
    '''
    CREATE TABLE $tableCustomerArrangements (
      id TEXT PRIMARY KEY,
      customer_code TEXT NOT NULL REFERENCES $tableCustomers(customer_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
      category_code TEXT NOT NULL,
      sub_item_code TEXT NOT NULL,
      note TEXT,
      sort_order INTEGER NOT NULL,
      UNIQUE (customer_code, sub_item_code)
    );
    ''',

    // 6. サービス配布履歴ログ（is_override で上限外・特例配布を識別）
    '''
    CREATE TABLE $tableServiceLogs (
      id TEXT PRIMARY KEY,
      customer_code TEXT NOT NULL REFERENCES $tableCustomers(customer_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
      service_code TEXT NOT NULL REFERENCES $tableServiceCatalog(service_code)
        ON UPDATE CASCADE ON DELETE RESTRICT,
      distributed_at TEXT NOT NULL,
      is_override INTEGER NOT NULL DEFAULT 0 CHECK (is_override IN (0, 1)),
      sort_order INTEGER NOT NULL
    );
    ''',

    // 7. 特別要望・フィードバック統合テーブル（当日iPad追記対応）
    '''
    CREATE TABLE $tableCustomerNotes (
      id TEXT PRIMARY KEY,
      customer_code TEXT NOT NULL REFERENCES $tableCustomers(customer_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
      note_type TEXT NOT NULL CHECK (note_type IN ('requirement', 'feedback')),
      target_service TEXT REFERENCES $tableServiceCatalog(service_code)
        ON UPDATE CASCADE ON DELETE SET NULL,
      content TEXT NOT NULL,
      created_at TEXT NOT NULL,
      sort_order INTEGER NOT NULL
    );
    ''',

    // 8. 過去の参加履歴（事前CRM連携・閲覧専用）
    '''
    CREATE TABLE $tableAttendanceHistories (
      id TEXT PRIMARY KEY,
      customer_code TEXT NOT NULL REFERENCES $tableCustomers(customer_code)
        ON UPDATE CASCADE ON DELETE CASCADE,
      event_date TEXT NOT NULL,
      event_name TEXT NOT NULL,
      seat_tier TEXT NOT NULL,
      sort_order INTEGER NOT NULL
    );
    ''',
  ];

  /// 検索・描画順序の高速化インデックス
  static const List<String> createIndexStatements = [
    'CREATE INDEX idx_venue_seats_layout ON $tableVenueSeats (row_order, block_order, seat_order);',
    'CREATE INDEX idx_customers_seat ON $tableCustomers (current_seat_id);',
    'CREATE INDEX idx_arrangements_customer ON $tableCustomerArrangements (customer_code, sort_order);',
    'CREATE INDEX idx_service_logs_customer ON $tableServiceLogs (customer_code, sort_order);',
    'CREATE INDEX idx_notes_customer_type ON $tableCustomerNotes (customer_code, note_type, sort_order);',
    'CREATE INDEX idx_attendance_customer ON $tableAttendanceHistories (customer_code, sort_order);',
  ];

  /// デモデータ初期化時の DROP 順序（子 → 親）
  static const List<String> dropTableOrder = [
    tableAttendanceHistories,
    tableCustomerNotes,
    tableServiceLogs,
    tableCustomerArrangements,
    tableCustomers,
    tableVenueSeats,
    tableZoneServiceRules,
    tableServiceCatalog,
  ];
}