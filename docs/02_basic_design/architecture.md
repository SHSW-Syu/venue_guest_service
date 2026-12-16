# システムアーキテクチャ・構成設計書

| 項目 | 内容 |
| :--- | :--- |
| プロジェクト名 | 会場サービス管理システム |
| ドキュメント版数 | v1.2 |
| 作成日 | 2026-12-15 |
| 最終更新日 | 2026-12-16 |
| 関連ドキュメント | `docs/01_requirements.md` v1.3, `docs/02_basic_design/screen_flow.md` v1.3, `docs/02_basic_design/database.md` v1.0 |

---

## 1. 技術スタック・動作環境構成

`pubspec.yaml` および実装コードに基づく採用技術は以下の通り。

| 区分 | 採用技術・ライブラリ | バージョン | 用途・選定理由 |
| :--- | :--- | :--- | :--- |
| **フレームワーク / 言語** | Flutter / Dart SDK | Dart `^3.14.0` | iPadOS 向け高応答性 UI および単一コードベース開発 |
| **状態管理・DI** | Flutter 標準 `ChangeNotifier` とコンストラクタ注入 | 標準組込 | 外部状態管理パッケージ非依存。`VenueRepository` と画面別 ViewModel を明示注入で軽量連携 |
| **ローカルデータ永続化** | `sqflite` / `sqflite_common_ffi` / `path` | `^2.4.6` / `^2.4.7` / `^1.9.1` | 完全オフライン環境での SQLite 永続化。Windows および Linux 実行時のみ FFI へ自動切替 |
| **UI・アイコン資産** | `material_ui` / `flutter_svg` / `cupertino_icons` | `^1.11.1` / `^2.5.1` / `^1.0.8` | Material 3 基盤、`assets/icons/` のカスタム SVG アイコン、iOS スタイルアイコン |
| **デザインシステム** | カスタム実色パレット `AppColors` / `AppStyles` | 独自実装 | 3 クラス × 5 モードの高密度 UI における視認性確保と誤操作防止 |
| **静的解析** | `flutter_lints` | `^6.0.0` | 静的解析によるコード品質維持 |
| **外部連携** | なし | — | 単一端末オフライン完結のため外部 API および BaaS 非依存 |

---

## 2. アーキテクチャ方針とレイヤー構成

### 2.1 アーキテクチャ全体像

UI 層を機能単位で凝集させる Feature-first と、データ・ドメイン領域を責務別に分離する Layer-first を組み合わせた実践的ハイブリッドレイヤードアーキテクチャを採用する。形骸化した UseCase 層や重複 DTO 変換などの過剰な抽象化を排しつつ、ビジネスロジック、永続化、UI 描画の疎結合を維持する。

エントリポイントの `main.dart` をコンポジションルートとし、ビルド時フラグ `--dart-define=USE_MOCK=true` によって `SqliteVenueService` と `InMemoryVenueDataSource` を透過的に切り替えられる構造としている。

```mermaid
flowchart TD
    Entry["Composition Root<br/>main.dart / app.dart"]

    subgraph UI_Layer["UI Layer : lib/ui/"]
        direction TB
        MatrixUI["Feature: 座席マトリクス SCR-01<br/>ui/matrix/"]
        ProfileUI["Feature: 顧客詳細 SCR-02<br/>ui/profile/"]
        InventoryUI["Feature: 特例・ロス管理 SCR-03<br/>ui/inventory/"]
        CoreUI["Shared UI & Theme<br/>ui/core/"]
    end

    subgraph Data_Layer["Data Layer : lib/data/"]
        Repo["VenueRepository SSOT<br/>VenueInventoryLedger"]
        DS["VenueDataSource 抽象インターフェース"]
        SQLite["SqliteVenueService<br/>data/services/local_db/"]
        InMem["InMemoryVenueDataSource<br/>SeedVenueData"]
    end

    subgraph Domain_Layer["Domain Layer : lib/domain/"]
        Model["Domain Models & Enums<br/>MembershipTier / CustomerArrangement / VenueSeat 等"]
    end

    Entry --> Repo
    Entry --> MatrixUI

    MatrixUI --> CoreUI
    ProfileUI --> CoreUI
    InventoryUI --> CoreUI

    MatrixUI --> Repo
    ProfileUI --> Repo
    InventoryUI --> Repo

    MatrixUI --> Model
    ProfileUI --> Model
    InventoryUI --> Model

    Repo --> DS
    Repo --> Model
    DS -.実装.-> SQLite
    DS -.実装.-> InMem
    SQLite --> Model
    InMem --> Model
```

### 2.2 レイヤー責務および依存ルール

| ルール ID | 対象レイヤー | 責務と制約事項 |
| :--- | :--- | :--- |
| **ARC-01** | Domain Layer `lib/domain/` | 会員ランクと座席エリア権限を扱う `MembershipTier`、個別手配 3 層モデルと注意事項タグ抽出を担う `CustomerArrangement`、来賓・座席・履歴等の純粋 Dart 業務モデルを定義する。Flutter UI パッケージへの依存を一切禁止する。 |
| **ARC-02** | Data Layer `lib/data/` | `VenueRepository` をシステム全体の単一真源とし、メモリ直読キャッシュと `_writeChain` による非同期直列 DB 永続化で高応答性と整合性を両立する。在庫計算と配布資格検証は `VenueInventoryLedger` へ委譲し、UI Layer への逆依存を禁止する。 |
| **ARC-03** | UI Layer `lib/ui/` | `matrix/`、`profile/`、`inventory/` の機能モジュールごとに画面骨格、専用部品、一時的 UI 状態の ViewModel を凝集させる。操作モード、座席変更 1 人目選択、特例・ロスの未確定プレビュー値、スクロール追従状態といった画面固有の瞬態状態は各 ViewModel 内に隔離し、共通部品と確認プロンプトは `ui/core/` へ集約する。 |

---

## 3. ディレクトリ構成とモジュール分割基準

### 3.1 `lib/` ディレクトリ構成

```text
lib/
├── main.dart                                   # エントリポイント（DataSource / Repository / MatrixViewModel 組立）
├── app.dart                                    # VenueApp（ライトモード固定テーマ・IPadDeviceFrame 適用）
├── domain/
│   └── models/                                 # 純粋 Dart ビジネスモデル・列挙型
│       ├── customer_arrangement.dart           # 個別手配（4大分類・15小項目）と注意事項タグ抽出
│       ├── customer_profile.dart               # 来賓プロフィール集約モデル
│       ├── guest_note.dart                     # 特別要望・フィードバック共通モデル
│       ├── membership_tier.dart                # 会員ランク・座席エリア・提供サービス権限マスタ
│       ├── service_record.dart                 # サービス配布履歴（通常 / 特例 EX フラグ）
│       └── venue_seat.dart                     # 物理座席・行/ブロック座標・デフォルト配置構築
├── data/
│   ├── repositories/
│   │   ├── venue_repository.dart               # SSOT リポジトリ（ChangeNotifier・メモリキャッシュ・DB直列書込）
│   │   └── venue_inventory_ledger.dart         # 在庫残数・サービス別上限・エリア権限台帳
│   └── services/
│       ├── venue_data_source.dart              # 永続化データソース抽象 ＋ InMemory 実装
│       ├── seed_customer_roster.dart           # 満席デモ用顧客名簿データ
│       ├── seed_venue_data.dart                # 初期デモデータ・フォールバック生成
│       └── local_db/                           # SQLite 永続化実装群（8テーブル）
│           ├── app_database.dart               # DB接続・FFI切替・PRAGMA foreign_keys 設定
│           ├── venue_schema.dart               # テーブル定義 DDL・インデックス・DROP 順序
│           ├── venue_database_seeder.dart      # 初回起動時自動シード投入
│           ├── venue_database_reader.dart      # スナップショット全量読込
│           └── sqlite_venue_service.dart       # VenueDataSource の SQLite トランザクション実装
└── ui/
    ├── core/
    │   ├── theme/                              # app_colors.dart（実色パレット）, app_styles.dart
    │   └── widgets/                            # app_alert_dialog.dart, app_alert_prompts.dart,
    │                                           # gender_avatar.dart, ipad_device_frame.dart
    ├── matrix/                                 # SCR-01: 座席マトリクス画面
    │   ├── view_models/matrix_view_model.dart  # 操作モード・選択クラス・座席変更1人目選択状態
    │   └── widgets/                            # matrix_screen.dart, matrix_zone_header.dart ＋ 領域別サブディレクトリ
    │       ├── control/                        # 操作バー（弾性展開アニメーション・モードピル）
    │       ├── overview/                       # 在庫サマリーカード・縦スライド式クラス切替
    │       └── seat/                           # 座席グリッド・セル・ゴーストセル・サービスアイコン配置
    ├── profile/                                # SCR-02: 顧客詳細画面
    │   ├── view_models/profile_view_model.dart # スクロール連動ジャンプバー・下書きコントローラ統括
    │   └── widgets/                            # profile_screen.dart, profile_expand_button.dart ＋ セクション別
    │       ├── header/                         # 固定ヘッダー・来場カプセル・時刻編集ポップオーバー
    │       ├── info/                           # 基本情報・過去参加履歴セクション
    │       ├── note/                           # 特別要望/フィードバック（表示・インライン編集カード・制御）
    │       └── service/                        # サービス利用状況・クイック追加パネル
    └── inventory/                              # SCR-03: 特例・ロス管理ダイアログ
        ├── view_models/
        │   └── inventory_adjust_view_model.dart # クラス跨ぎ未確定特例数・ロス差分プレビュー管理
        └── widgets/                            # inventory_adjust_dialog.dart, inventory_stat_cell.dart 等
```

### 3.2 ファイル分割および凝集の設計基準

1. **画面領域・セクション単位のサブディレクトリ化**：`matrix/widgets/` 配下の `control/`、`overview/`、`seat/` や、`profile/widgets/` 配下の `header/`、`info/`、`note/`、`service/` のように視覚・業務責務ごとにディレクトリを区切り、探索性と保守性を高める。
2. **独立コントローラ・浮層・プロンプトの分離**：独立したアニメーション制御を担う `control_elastic_board.dart`、ポップオーバーの `header_checkin_popover.dart`、フォーム制御の `note_section_controller.dart`、および全画面共通の確認ダイアログ文言を収めた `app_alert_prompts.dart` は独立ファイルへ分離する。
3. **過度な細分化の防止**：独立した状態コントローラを持たない純粋な静的部品や、親の文脈に強く依存する極小サブウィジェットは親ファイル内に凝集させる。

---

## 4. 画面間リアルタイム状態同期メカニズム

本システムでは、全画面共有の業務データを管理する `VenueRepository` と、画面固有の操作途中状態を保持する各 Feature ViewModel を厳密に分離している。`VenueRepository` はメモリ上の台帳を即時更新して `notifyListeners()` を発火するため、全 3 画面が遅延なく同期再描画され、SQLite への書き込みは内部の `_writeChain` により非同期直列実行される。

以下は、SCR-03 でロス変更とクラス跨ぎの特例配布をプレビュー調整・一括確定し、SCR-01 へ即時反映されるシーケンスである。

```mermaid
sequenceDiagram
    actor Staff as 会場スタッフ
    participant SCR03 as SCR-03 UI<br/>InventoryAdjustDialog
    participant VM03 as InventoryAdjustViewModel<br/>ChangeNotifier
    participant Repo as VenueRepository<br/>SSOT / ChangeNotifier
    participant DB as SqliteVenueService<br/>SQLite / _writeChain
    participant SCR01 as SCR-01 UI<br/>MatrixScreen

    Staff->>SCR03: ロス増減およびクラス跨ぎで特例対象顧客を選択
    SCR03->>VM03: stageLossDelta / tryStepSeat
    VM03->>VM03: プレビュー残数検証・未確定状態を更新
    VM03-->>SCR03: notifyListeners によりプレビューと確定ボタン文言を更新

    Staff->>SCR03: 確定ボタンをタップ
    SCR03->>VM03: commitChanges
    opt ロス変更あり
        VM03->>Repo: adjustServiceLoss
        Repo->>DB: _enqueueWrite により updateServiceLoss を直列実行
        Repo-->>SCR01: notifyListeners
    end
    loop 選択された全座席・件数分
        VM03->>Repo: distributeOverrideService
        Repo->>Repo: VenueInventoryLedger で残数減算・特例レコード追加
        Repo->>DB: _enqueueWrite により insertServiceLog を直列実行
        Repo-->>SCR01: notifyListeners
    end
    VM03-->>SCR03: 未確定状態をクリアしダイアログを閉じる
    SCR01->>SCR01: 在庫カードと対象座席セルの EX 表示を即時再描画
```

---

## 5. UI デザインシステム・色彩設計アーキテクチャ

3 座席クラス × 5 操作モードの高密度画面において視認性と誤操作防止を両立するため、`lib/ui/core/theme/app_colors.dart` に以下の制約を設けている。

1. **単一色彩真源と不透明ソリッドカラー原則**
   - 全画面の業務色と状態色を `AppColors` に集約し、コンポーネント側でのカラーコード直書きを禁止する。
   - 背景、枠線、テキスト、バッジはすべて不透明実色で定義し、影やモーダル遮蔽など一部例外を除き半透明アルファブレンドによる擬似的な薄色表現を排除する。
2. **2 段階ニュートラルグレースケール**
   - 無彩色テキストおよびアイコンの階調を可読な副次テキスト用の `slatePrimary` と、弱化・非活性ガイド用の `slateSecondary` の 2 段階に厳格制限し、ロック状態やモード切替時のコントラスト差を明確化する。
3. **同色異名によるセマンティック分離と領域隔離**
   - 同一色値であっても業務役割が異なる場合は独立定数として定義する。代表例として `cautionAccent` と `seatChangeMode`、および `controlIdleBg` と `borderLight` を分離し、片側の仕様変更による意図しない波及を防止する。
   - 全エリア横断の在庫サマリー色である `summaryBg`、`summaryBorder`、`summaryText` と、特定座席クラス色である `zoneVvip`、`zoneVip`、`zoneGeneral` を分離し、クラス切替時の視覚的混同を排除する。

---

## 6. 主要アーキテクチャ意思決定記録

| ADR ID | 決定事項 | 採用理由・トレードオフ |
| :--- | :--- | :--- |
| **ADR-001** | **軽量ハイブリッドレイヤード構成の採用** | 単一端末完結の業務アプリにおいて UseCase 層や重複 DTO 変換層を導入する費用対効果は低い。UI は機能単位で凝集し、業務検証は `VenueRepository` および `VenueInventoryLedger` に集約することで見通しと保守性を優先した。 |
| **ADR-002** | **メモリ直読キャッシュと `_writeChain` 非同期直列永続化** | 現場での連続タップ時に SQLite I/O で UI をブロックしないため、メモリ上の台帳を即時更新して 60fps 描画を維持しつつ、`Future` チェーンで DB 書き込み順序を直列保証した。 |
| **ADR-003** | **`VenueDataSource` 抽象化と `USE_MOCK` 切替** | `SqliteVenueService` と `InMemoryVenueDataSource` を共通インターフェースで抽象化し、`--dart-define=USE_MOCK=true` やデフォルト注入に対応させることで、実機オフライン運用と高速なデモ検証を両立した。 |
| **ADR-004** | **外部状態管理ライブラリ非採用** | 画面数が 3 画面かつ共有データ源が単一であるため、Flutter 標準の `ChangeNotifier` とコンストラクタ注入のみで依存関係が完全に透明になり、フレームワーク学習および保守コストを最小化できた。 |
| **ADR-005** | **不透明実色パレットおよび `AppAlertPrompts` 一元管理** | 3 クラス × 5 モードの重畳表示による色濁りと意味衝突を `AppColors` の実色・同色異名ルールで防ぎ、あわせて全確認ダイアログと警告通知の文言および時刻整形を `AppAlertPrompts` へ集約して操作体験の一貫性を担保した。 |
