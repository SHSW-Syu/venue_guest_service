# データベース定義書

| 項目 | 内容 |
| :--- | :--- |
| プロジェクト名 | 会場サービス管理システム |
| ドキュメント版数 | v1.1 |
| 作成日 | 2026-12-16 |
| 最終更新日 | 2026-12-16 |
| 関連ドキュメント | `docs/01_requirements.md` v1.3, `docs/02_basic_design/screen_flow.md` v1.3, `docs/02_basic_design/architecture.md` v1.2 |

---

## 1. データベース基本仕様

| 項目 | 仕様・設定内容 |
| :--- | :--- |
| **DBMS** | SQLite 3。PostgreSQL 等の標準 RDBMS への移行も意識した標準 SQL 構成 |
| **データベースファイル名** | `venue_concierge.db` |
| **スキーマバージョン** | `1` |
| **外部キー制約** | 接続時の `onConfigure` にて `PRAGMA foreign_keys = ON;` を必須実行 |
| **ドライバ構成** | iPadOS、iOS、macOS は標準 `sqflite` ネイティブ駆動。Windows および Linux 実行時のみ `sqflite_common_ffi` へ自動切替 |
| **初回シード・初期化** | 初回起動時に `venue_seats` が 0 件の場合、トランザクション内で全席満席のデモデータを自動投入。リセット時は子から親の順で全テーブルを `DROP` 後に再構築 |
| **無停止マイグレーション** | 起動時スナップショット読込前に、`loss_count` 列と `is_override` 列の自動補完および旧時刻形式 `HH:mm` から `YYYY/MM/DD HH:mm` への冪等変換を実行 |

---

## 2. ER 図

```mermaid
erDiagram
    service_catalog ||--o{ zone_service_rules : "提供権限"
    service_catalog ||--o{ service_logs : "配布対象"
    service_catalog ||--o{ customer_notes : "要望対象"
    venue_seats ||--o| customers : "現在着席"
    customers ||--o{ customer_arrangements : "個別手配"
    customers ||--o{ service_logs : "配布履歴"
    customers ||--o{ customer_notes : "要望・FB"
    customers ||--o{ attendance_histories : "過去参加履歴"

    service_catalog {
        TEXT service_code PK
        TEXT label
        INTEGER total_stock
        INTEGER remaining_stock
        INTEGER loss_count
        INTEGER max_per_guest
        INTEGER sort_order
    }

    zone_service_rules {
        TEXT zone_code PK
        TEXT service_code PK, FK
    }

    venue_seats {
        TEXT seat_id PK
        TEXT display_label
        TEXT row_code
        INTEGER row_order
        INTEGER block_order
        INTEGER seat_order
        TEXT zone_code
        TEXT seat_type
    }

    customers {
        TEXT customer_code PK
        TEXT current_seat_id UK, FK
        TEXT name
        TEXT furigana
        TEXT gender
        TEXT vip_tier
        TEXT organization
        TEXT language
        TEXT check_in_time
    }

    customer_arrangements {
        TEXT id PK
        TEXT customer_code FK
        TEXT category_code
        TEXT sub_item_code
        TEXT note
        INTEGER sort_order
    }

    service_logs {
        TEXT id PK
        TEXT customer_code FK
        TEXT service_code FK
        TEXT distributed_at
        INTEGER is_override
        INTEGER sort_order
    }

    customer_notes {
        TEXT id PK
        TEXT customer_code FK
        TEXT note_type
        TEXT target_service FK
        TEXT content
        TEXT created_at
        INTEGER sort_order
    }

    attendance_histories {
        TEXT id PK
        TEXT customer_code FK
        TEXT event_date
        TEXT event_name
        TEXT seat_tier
        INTEGER sort_order
    }
```

---

## 3. テーブル一覧

| No. | 物理テーブル名 | 論理名 | 種別 | 概要 |
| :--- | :--- | :--- | :--- | :--- |
| 1 | `service_catalog` | サービス品目・在庫マスタ | マスタ・在庫 | 提供サービス 3 種の総数、残数、ロス数、個人上限を管理 |
| 2 | `zone_service_rules` | エリア別提供権限マスタ | マスタ | VVIP、VIP、General の座席エリアごとの提供可能サービスを定義 |
| 3 | `venue_seats` | 物理座席トポロジー | マスタ | 行、ブロック、席順の 3 階層座標で会場の物理座席を定義 |
| 4 | `customers` | 顧客台帳・チェックイン状態 | トランザクション | 来賓の基本属性、会員ランク、現在着席 ID、来場時刻を管理 |
| 5 | `customer_arrangements` | 個別手配・配慮事項 | トランザクション | 事前登録された 4 大分類・15 小項目と備考の配慮事項を管理 |
| 6 | `service_logs` | サービス配布履歴ログ | トランザクション | 通常配布および特例配布の提供履歴を記録 |
| 7 | `customer_notes` | 特別要望・フィードバック | トランザクション | 当日追記される特別要望とフィードバックを統合管理 |
| 8 | `attendance_histories` | 過去参加履歴 | 参照専用 | 過去のイベント参加履歴を閲覧専用で保持 |

---

## 4. テーブル詳細定義

### 4.1 `service_catalog`：サービス品目・在庫マスタ

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `service_code` | TEXT | NO | `PRIMARY KEY` | サービス識別子。`Champagne`, `Snack`, `Gift` |
| `label` | TEXT | NO | — | 画面表示名称 |
| `total_stock` | INTEGER | NO | `CHECK (total_stock >= 0)` | 初期総在庫数 |
| `remaining_stock` | INTEGER | NO | `CHECK (remaining_stock >= 0)` | 現在の利用可能残数 |
| `loss_count` | INTEGER | NO | `DEFAULT 0`, `CHECK (loss_count >= 0 AND remaining_stock + loss_count <= total_stock)` | 破損・廃棄等によるロス累計数 |
| `max_per_guest` | INTEGER | NO | `CHECK (max_per_guest >= 1)` | 1 名あたり通常配布上限。3、2、1 点 |
| `sort_order` | INTEGER | NO | — | 画面表示順 |

### 4.2 `zone_service_rules`：エリア別提供権限マスタ

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `zone_code` | TEXT | NO | `PRIMARY KEY`, `CHECK (zone_code IN ('VVIP', 'VIP', 'General'))` | 座席エリアコード |
| `service_code` | TEXT | NO | `PRIMARY KEY`, `FK -> service_catalog(service_code) ON UPDATE CASCADE ON DELETE CASCADE` | 提供対象サービスコード |

### 4.3 `venue_seats`：物理座席トポロジー

複合一意制約として `UNIQUE (row_code, block_order, seat_order)` を設定する。

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `seat_id` | TEXT | NO | `PRIMARY KEY` | 物理座席 ID。例：`VVIP-A1` |
| `display_label` | TEXT | NO | — | 画面表示用の座席ラベル。例：`A1` |
| `row_code` | TEXT | NO | — | 行コード。例：`A`, `B`, `C` |
| `row_order` | INTEGER | NO | — | ステージ側から昇順の行並び順 |
| `block_order` | INTEGER | NO | `CHECK (block_order >= 1)` | 通路で区切られたブロック番号 |
| `seat_order` | INTEGER | NO | `CHECK (seat_order >= 1)` | ブロック内の座席順 |
| `zone_code` | TEXT | NO | `CHECK (zone_code IN ('VVIP', 'VIP', 'General'))` | 所属座席エリア |
| `seat_type` | TEXT | NO | `CHECK (seat_type IN ('STANDARD', 'WIDE_VVIP'))` | 標準または VVIP ワイド席の座席幅種別 |

### 4.4 `customers`：顧客台帳・チェックイン状態

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `customer_code` | TEXT | NO | `PRIMARY KEY` | 顧客識別コード。例：`RYL-001` |
| `current_seat_id` | TEXT | YES | `UNIQUE`, `FK -> venue_seats(seat_id) ON UPDATE CASCADE ON DELETE SET NULL` | 現在割り当てられている座席 ID。座席変更時のみ更新 |
| `name` | TEXT | NO | — | 来賓氏名 |
| `furigana` | TEXT | NO | — | カタカナのフリガナ |
| `gender` | TEXT | NO | `CHECK (gender IN ('male', 'female', 'unknown'))` | 性別 |
| `vip_tier` | TEXT | NO | `CHECK (vip_tier IN ('ロイヤル会員', 'プレミアム会員', 'スタンダード会員'))` | 顧客固有の会員ランク |
| `organization` | TEXT | NO | — | 所属・役職 |
| `language` | TEXT | NO | — | 対応言語 |
| `check_in_time` | TEXT | YES | — | `YYYY/MM/DD HH:mm` 形式の来場時刻。`NULL` は未来場 |

### 4.5 `customer_arrangements`：個別手配・配慮事項

複合一意制約として `UNIQUE (customer_code, sub_item_code)` を設定する。

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | TEXT | NO | `PRIMARY KEY` | 個別手配レコード ID |
| `customer_code` | TEXT | NO | `FK -> customers(customer_code) ON UPDATE CASCADE ON DELETE CASCADE` | 対象顧客コード |
| `category_code` | TEXT | NO | — | `dietary`, `transport`, `companion`, `other` の大分類コード |
| `sub_item_code` | TEXT | NO | — | 15 種の小項目コード。注意事項タグの自動生成元 |
| `note` | TEXT | YES | — | 自由記述の補足備考 |
| `sort_order` | INTEGER | NO | — | 表示順 |

### 4.6 `service_logs`：サービス配布履歴ログ

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | TEXT | NO | `PRIMARY KEY` | 配布履歴 ID |
| `customer_code` | TEXT | NO | `FK -> customers(customer_code) ON UPDATE CASCADE ON DELETE CASCADE` | 対象顧客コード |
| `service_code` | TEXT | NO | `FK -> service_catalog(service_code) ON UPDATE CASCADE ON DELETE RESTRICT` | 配布サービスコード |
| `distributed_at` | TEXT | NO | — | `YYYY/MM/DD HH:mm` 形式の配布日時 |
| `is_override` | INTEGER | NO | `DEFAULT 0`, `CHECK (is_override IN (0, 1))` | 特例配布フラグ。`0` は通常配布、`1` は特例配布 EX |
| `sort_order` | INTEGER | NO | — | 顧客ごとの配布連番 |

### 4.7 `customer_notes`：特別要望・フィードバック統合テーブル

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | TEXT | NO | `PRIMARY KEY` | メモレコード ID |
| `customer_code` | TEXT | NO | `FK -> customers(customer_code) ON UPDATE CASCADE ON DELETE CASCADE` | 対象顧客コード |
| `note_type` | TEXT | NO | `CHECK (note_type IN ('requirement', 'feedback'))` | `requirement` は特別要望、`feedback` はフィードバック |
| `target_service` | TEXT | YES | `FK -> service_catalog(service_code) ON UPDATE CASCADE ON DELETE SET NULL` | 対象サービスコード。特別要望時のみ設定し、フィードバックは `NULL` |
| `content` | TEXT | NO | — | 要望・フィードバック本文 |
| `created_at` | TEXT | NO | — | 作成日時 |
| `sort_order` | INTEGER | NO | — | 表示順 |

### 4.8 `attendance_histories`：過去参加履歴

| カラム名 | 型 | NULL | 制約・デフォルト | 説明 |
| :--- | :--- | :--- | :--- | :--- |
| `id` | TEXT | NO | `PRIMARY KEY` | 参加履歴 ID |
| `customer_code` | TEXT | NO | `FK -> customers(customer_code) ON UPDATE CASCADE ON DELETE CASCADE` | 対象顧客コード |
| `event_date` | TEXT | NO | — | 開催日 |
| `event_name` | TEXT | NO | — | 過去イベント名 |
| `seat_tier` | TEXT | NO | — | 参加時の座席ランク |
| `sort_order` | INTEGER | NO | — | 表示順 |

---

## 5. インデックス定義一覧

| インデックス名 | 対象テーブル | 対象カラム | 目的 |
| :--- | :--- | :--- | :--- |
| `idx_venue_seats_layout` | `venue_seats` | `(row_order, block_order, seat_order)` | 座席マトリクス描画順の高速ソート |
| `idx_customers_seat` | `customers` | `(current_seat_id)` | 座席 ID からの顧客検索および座席変更更新の高速化 |
| `idx_arrangements_customer` | `customer_arrangements` | `(customer_code, sort_order)` | 顧客別個別手配の順序取得 |
| `idx_service_logs_customer` | `service_logs` | `(customer_code, sort_order)` | 顧客別配布履歴の順序取得 |
| `idx_notes_customer_type` | `customer_notes` | `(customer_code, note_type, sort_order)` | 顧客別・種別メモの取得および置換 |
| `idx_attendance_customer` | `attendance_histories` | `(customer_code, sort_order)` | 顧客別過去参加履歴の順序取得 |

---

## 6. トランザクションおよび整合性制御仕様

1. **座席変更時の `UNIQUE` 制約回避**：`customers.current_seat_id` に `UNIQUE` 制約があるため、`swapCustomerSeats` は単一トランザクション内で 1 人目を一時的に `NULL` へ退避し、2 人目を 1 人目の席へ更新した後に、1 人目を 2 人目の席へ更新する 3 段階で安全に入れ替える。
2. **配布・取消・ロスの原子性保証**：`insertServiceLog`、`deleteServiceLog`、`updateServiceLoss` はすべて SQLite トランザクション内で履歴操作と `service_catalog` の `remaining_stock` および `loss_count` 更新を同時実行し、在庫不整合と負在庫を DB 制約と併せて二重防止する。
3. **メモ一括置換**：`replaceCustomerNotes` はトランザクション内で対象 `customer_code` および `note_type` の既存行を削除し、最新の配列順序 `sort_order` で一括再挿入する Delete-Insert 方式を採用する。

---

## 7. 機能 × テーブル CRUD マトリクス

凡例：`C` は登録、`R` は参照、`U` は更新、`D` は削除を示す。

| 要件 ID | 機能名 | `service_catalog` | `zone_service_rules` | `venue_seats` | `customers` | `customer_arrangements` | `service_logs` | `customer_notes` | `attendance_histories` |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| **F-01-01 / 07 / 08** | 初期読込・座席マトリクス表示 | R | R | R | R | R | R | R | R |
| **F-01-03 / F-02-04** | サービス配布 | U | R | — | — | — | C | — | — |
| **F-01-04 / F-02-04** | 配布記録の取消 | U | — | — | — | — | D | — | — |
| **F-01-05 / F-02-01** | 入場受付・取消・時刻調整 | — | — | — | U | — | — | — | — |
| **F-01-06** | 座席変更 | — | — | — | U | — | — | — | — |
| **F-01-10** | デモデータ初期化 | C/D | C/D | C/D | C/D | C/D | C/D | C/D | C/D |
| **F-02-02 / 03** | 顧客詳細・注意事項・参加履歴閲覧 | — | — | R | R | R | R | R | R |
| **F-02-05 / 06** | 特別要望・フィードバック管理 | — | — | — | — | — | — | C/R/D | — |
| **F-03-02** | ロスの増減確定 | U | — | — | — | — | — | — | — |
| **F-03-03** | 特例配布の一括確定 | U | R | — | — | — | C | — | — |
