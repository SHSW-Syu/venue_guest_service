# 状態管理・コア業務ロジック詳細設計書

| 項目 | 内容 |
| :--- | :--- |
| プロジェクト名 | 会場サービス管理システム |
| ドキュメント版数 | v1.0 |
| 作成日 | 2026-12-17 |
| 最終更新日 | 2026-12-17 |
| 関連ドキュメント | `docs/01_requirements.md` v1.3, `docs/02_basic_design/screen_flow.md` v1.3, `docs/02_basic_design/architecture.md` v1.2, `docs/02_basic_design/database.md` v1.1 |

---

## 1. 状態管理スコープと所有権マトリクス

### 1.1 状態コンテナ一覧と責務

各状態コンテナが保持する単一責任、主な更新エントリ、派生データ、およびライフサイクルを以下に定義する。

| 状態 ID | クラス名 / 配置 | 種別 | 保持状態・派生データ（代表） | 主な更新メソッド | ライフサイクル・破棄 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **STT-01** | `VenueRepository`<br/>`data/repositories/venue_repository.dart` | SSOT（永続共有キャッシュ / `ChangeNotifier`） | `_seats`（82 席一覧）、`_customers`（`seatId` キーの顧客マップ）、`_inventoryLedger`、`_writeChain`（直列書込 `Future`） | `initialize`, `resetToDemoData`, `updateCheckInStatus`, `swapSeats`, `distributeSpecificService`, `distributeOverrideService`, `adjustServiceLoss`, `cancelLastServiceByKey`, `revokeServiceRecord`, `updateSpecialRequirements`, `updateServiceFeedbacks` | `main.dart` で生成し `VenueApp` へ注入（アプリ生存期間中保持）。未注入時は `_VenueAppState` が自前生成し `dispose()` で解放 |
| **STT-02** | `VenueInventoryLedger`<br/>`data/repositories/venue_inventory_ledger.dart` | ドメイン台帳（純粋 Dart） | `items`（サービス別 `total` / `distributed` / `remaining` / `override` / `loss` / `label`）、`_serviceMaxLimits`、`_zoneAllowedServices` | `applySnapshot`, `tryConsumeStock`, `tryAdjustLoss`, `restoreRevokedStock`（すべて `VenueRepository` 経由のみ） | `VenueRepository` に内包され同一ライフサイクル |
| **STT-03** | `MatrixViewModel`<br/>`ui/matrix/view_models/matrix_view_model.dart` | 画面瞬態（SCR-01 / `ChangeNotifier`） | `selectedZone`（初期値 `'VVIP'`）、`activeServiceMode`、`isCancelMode`、`isCheckInMode`、`isSeatChangeMode`、`selectedSwapSeatId` | `setZone`, `toggleServiceMode`, `toggleCancelMode`, `toggleCheckInMode`, `toggleSeatChangeMode`, `toggleSwapSourceSeat`, `confirmSeatSwap`, `resetDemoData` | `main.dart` で生成し `VenueApp` へ注入（アプリ生存期間中保持）。未注入時は `_VenueAppState.dispose()` で解放 |
| **STT-04** | `ProfileViewModel`<br/>`ui/profile/view_models/profile_view_model.dart` | 画面瞬態（SCR-02 / `ChangeNotifier`） | `_activeSectionIndex`（0〜4）、`_isProgrammaticScroll`、`_measuredHistoryHeight`、`scrollController`、`sectionKeys`、両 `NoteSectionController` | `scrollToSection`, `resolveBottomTrailingSpace`, `_onScrollUpdateJumpBar` | SCR-02 表示中に生成。画面破棄時 `dispose()` で `_isDisposed = true` を設定し `scrollController` と配下コントローラを解放 |
| **STT-05** | `InventoryAdjustViewModel`<br/>`ui/inventory/view_models/inventory_adjust_view_model.dart` | 画面瞬態（SCR-03 / `ChangeNotifier`） | 固定 `serviceKey`、`filterZone`、`_stagedLossDelta`、`_stagedOverrides`、`_lastDisplayCounts`、各種 `preview*` 派生値 | `selectZone`, `stageLossDelta`, `tryStepSeat`, `distributeNormal`, `commitChanges`, `clearAll` | `_InventoryAdjustDialogState.initState()` で生成し、ダイアログ閉鎖時 `dispose()` で解放 |
| **STT-06** | `NoteSectionController`<br/>`ui/profile/widgets/note/note_section_controller.dart` | 局所フォーム制御（SCR-02 / `ChangeNotifier`） | `items`（`List<GuestNote>`）、`isCreating`、`editingItemId`（特別要望・FB で各 1 インスタンス） | `startCreate`, `cancelCreate`, `commitCreate`, `startEdit`, `cancelEdit`, `commitEdit`, `deleteItem` | `ProfileViewModel` 生成時に生成され、`ProfileViewModel.dispose()` で解放 |

### 1.2 画面 × 状態・ロジック 逆引きマップ

各画面（`screen_flow.md` 定義）から参照・関与する状態コンテナ、業務ロジック、およびエラー定義の対応関係は以下の通り。

| 画面 | 参照する状態（STT） | 関与するロジック（LOG） | 関与するエラー（ERR） |
| :--- | :--- | :--- | :--- |
| **SCR-01 座席マトリクス** | STT-01, 02, 03 | LOG-01〜06 | ERR-01〜04, 07, 08 |
| **SCR-02 顧客詳細** | STT-01, 02, 04, 06 | LOG-01〜03, 06, 08 | ERR-02, 06, 07 |
| **SCR-03 特例・ロス管理** | STT-01, 02, 05 | LOG-01, 02, 07 | ERR-02, 05, 07 |

---

## 2. コア業務ロジック・不変条件仕様

### 2.1 在庫不変条件と上限・配布・取消ルール

#### LOG-01：在庫整合性の不変条件と `max_per_guest` 判定口径

- **在庫台帳（`VenueInventoryLedger`）の基本不変式**
  - 各サービス（`Champagne` / `Snack` / `Gift`）について、以下の等式および境界制約を常に維持する。
    - `total == distributed + loss + remaining`
    - `distributed == normal_distributed + override`（`override` は `distributed` の内数であり、`0 <= override <= distributed`）
    - `remaining >= 0`、`loss >= 0`、`remaining + loss <= total`
  - DB 側の `service_catalog` 制約 `CHECK (loss_count >= 0 AND remaining_stock + loss_count <= total_stock)` と整合する。
- **通常配布上限（`max_per_guest`）の判定口径**
  - 上限は座席エリア別ではなく **サービス品目別** に 1 名あたり固定値で定義される（`VenueInventoryLedger.defaultMaxLimits`）。未定義キーに対するフォールバック上限は `1` 点とする。
    - `Champagne`（表示名：シャンパン）：**3 点**
    - `Snack`（表示名：スイーツ）：**2 点**
    - `Gift`（表示名：ギフト）：**1 点**
  - 既配布数の算出対象は `customer.serviceLogs.where((e) => e.serviceKey == serviceKey).length` とし、通常配布と特例配布（`isOverride == true`）の合計件数で上限到達を判定する。
- **エリア別提供権限（`MembershipTier` / `zone_service_rules`）**
  - `VVIP`（特別貴賓席 / ロイヤル会員）：`Champagne`, `Snack`, `Gift`
  - `VIP`（優待来賓席 / プレミアム会員）：`Snack`, `Gift`
  - `General`（一般招待席 / スタンダード会員）：`Gift`

#### LOG-02：配布資格判定フロー

- **通常配布（`VenueRepository.distributeSpecificService`）**
  - `VenueInventoryLedger.validateNormalEligibility` による資格検証を先に行い、通過後に `_commitDistribution` 内の在庫残数検証を行う。したがって **個人上限到達（`limitReached`）は在庫不足（`outOfStock`）より先に判定される**。

| 判定順 | 条件 | 返却結果（`DistributeResult`） | 関連エラー ID |
| :---: | :--- | :--- | :---: |
| 1 | `!isServiceAllowedInZone(serviceKey, seatZone)`（提供対象外エリア） | `DistributeResult.zoneNotAllowed` | ERR-01 |
| 2 | `currentCount >= getServiceLimit(serviceKey)`（対象サービス既配布数が上限以上） | `DistributeResult.limitReached` | ERR-03 |
| 3 | `item == null \|\| item['remaining'] <= 0`（在庫残数 0 以下） | `DistributeResult.outOfStock` | ERR-02 |
| 4 | 上記すべて通過 | `distributed + 1`, `remaining - 1`、履歴末尾追加、DB 直列書込投入、`notifyListeners()` → `DistributeResult.success` | — |

- **特例配布（`VenueRepository.distributeOverrideService`）**
  - エリア提供権限および個人上限の判定をバイパスし、上表の判定順 3（`remaining > 0`）のみを検証する。通過時は `distributed + 1`, `override + 1`, `remaining - 1` とし、`isOverride: true` の `ServiceRecord` を生成・永続化する。
- **配布レコード ID・時刻生成規則**
  - `id` は `'srv_${DateTime.now().microsecondsSinceEpoch}'`、`timestamp` は `YYYY/MM/DD HH:mm` 形式で採番する。

#### LOG-03：配布取消・優先順位ルール

- **SCR-01 取消モード（`cancelLastServiceByKey`）**
  1. `_inventoryLedger.hasDistributedStock(serviceKey)` が `false`（全体配布数 `0`）の場合は無操作。
  2. `customer.serviceLogs.lastIndexWhere((e) => e.serviceKey == serviceKey)` により、該当顧客の **対象サービス配布履歴のうち配列末尾（最新 1 件）** を特定し、`revokeServiceRecord` へ委譲する。
  3. **現実装仕様**：特例レコード（`isOverride == true`）を優先探索する分岐は持たず、通常・特例を区別せず純粋に末尾の最新レコードを取り消す。該当履歴が無い場合（配布数 0）は無操作となる。
- **SCR-02 個別履歴取消（`revokeServiceRecord`）**
  1. `customer.serviceLogs.indexWhere((e) => e.id == recordId)` が `-1` の場合は無操作。
  2. 該当要素を `removeAt(idx)` で削除し、`VenueInventoryLedger.restoreRevokedStock` により以下へ更新する。
     - `distributed = (currentDist - 1).clamp(0, total)`
     - `removed.isOverride == true` の場合のみ `override = (currentOverride - 1).clamp(0, total)`
     - `remaining = (currentRem + 1).clamp(0, total - currentLoss)`
  3. DB 側 `deleteServiceLog` はトランザクション内で該当 `id` を削除し、削除件数 `> 0` の場合のみ `remaining_stock = MIN(total_stock - loss_count, remaining_stock + 1)` を実行する。既存レコードの `sort_order` 詰め直しは行わない（新規追加時は `COALESCE(MAX(sort_order), 0) + 1` を採番）。

---

### 2.2 席替・操作モード連動ルール

#### LOG-04：席替実行（`swapSeats` / `swapCustomerSeats`）

- **前提チェック**
  - `MatrixViewModel.toggleSwapSourceSeat`：`isSeatChangeMode == false` の場合は無操作。選択中の同一 `seatId` を再タップした場合は `selectedSwapSeatId = null` として選択解除する。
  - `MatrixViewModel.confirmSeatSwap`：`selectedSwapSeatId == null` または `sourceSeatId == targetSeatId` の場合は無操作。
  - `VenueRepository.swapSeats`：`firstSeatId == secondSeatId` の場合は無操作。満席前提のため空席判定は行わず、未登録キー参照時は `SeedVenueData.generateFallbackCustomer` で補完する。
- **メモリ更新と DB 更新**
  - メモリ上では `_customers[firstSeatId]` と `_customers[secondSeatId]` を `copyWithSeatId(...)` で相互置換し、氏名・会員ランク・来場時刻・配布履歴・メモ等を全保持したまま `seatId` のみ付け替える。
  - DB 側 `SqliteVenueService.swapCustomerSeats` は `customers.current_seat_id` の `UNIQUE` 制約違反を防ぐため、単一トランザクション内で **(1) 1 人目を `NULL` へ退避 → (2) 2 人目を 1 人目の旧席へ移動 → (3) 1 人目を 2 人目の旧席へ移動** の 3 段階更新を実行する。
- **確定後の選択状態**
  - `confirmSeatSwap` 実行後に `selectedSwapSeatId = null` へクリアして `notifyListeners()` を発火する。`isSeatChangeMode` 自体は `true` のまま維持し、連続での座席変更を許容する。

#### LOG-05：クラス切替・モード切替状態遷移ルール（`MatrixViewModel`）

| 操作前状態 | ユーザー操作（メソッド） | 条件 | 操作後状態 | 付随処理 |
| :--- | :--- | :--- | :--- | :--- |
| `MOD-02` / `MOD-03` | `setZone(zone)` | 新エリアでも `activeServiceMode` 提供可 | モード・サービス維持 | `selectedZone` 更新のみ |
| `MOD-02` / `MOD-03` | `setZone(zone)` | 新エリアで `activeServiceMode` 対象外 | `MOD-01`（閲覧）へ自動収納 | `activeServiceMode = null`, `isCancelMode = false` |
| `MOD-05`（1 人目選択済） | `setZone(zone)` | 任意 | `MOD-05`・`selectedSwapSeatId` 維持 | エリア跨ぎ席替を許可 |
| 任意 | `toggleServiceMode(mode)` | 現エリアで `mode` 対象外 | 状態変化なし（無操作） | `notifyListeners()` 未発火 |
| 任意 | `toggleServiceMode(mode)` | 現エリアで提供可・別サービスまたは非配布中 | `MOD-02`（`activeServiceMode = mode`） | `isCancelMode / isCheckInMode / isSeatChangeMode = false`, `selectedSwapSeatId = null` |
| `MOD-02` / `MOD-03` | `toggleServiceMode(mode)` | 選択中と同一サービスを再タップ | `MOD-01`（閲覧） | `activeServiceMode = null`, `isCancelMode = false` |
| `MOD-02` / `MOD-03` | `toggleCancelMode()` | `activeServiceMode != null` | `MOD-02` ⇄ `MOD-03` 反転 | `activeServiceMode == null` 時は無操作 |
| 任意 | `toggleCheckInMode()` | OFF → ON | `MOD-04`（入場受付） | `activeServiceMode = null`, `isCancelMode / isSeatChangeMode = false`, `selectedSwapSeatId = null` |
| 任意 | `toggleSeatChangeMode()` | OFF → ON | `MOD-05`（座席変更） | `activeServiceMode = null`, `isCancelMode / isCheckInMode = false`, `selectedSwapSeatId = null` |
| 任意 | `resetDemoData()` | 任意 | `MOD-01`（閲覧）・全モード解除 | `selectedZone` は維持し `await repository.resetToDemoData()` 後に通知 |

---

### 2.3 注意事項自動生成・特例プレビュー・メモ下書きルール

#### LOG-06：個別手配からの注意事項タグ抽出（`CustomerArrangement` / `CustomerProfile`）

- **4 大分類 × 15 小項目マッピング一覧**

| 大分類（`category_code`） | 小項目（`sub_item_code`） | 画面表示ラベル | 警告発火（`triggersAlert`） | 生成タグ（`shortAlertTag`） |
| :--- | :--- | :--- | :---: | :--- |
| `dietary`<br/>飲食・アレルギー配慮 | `allergy` | アレルギーあり | 発火 | アレルギー注意 |
| `dietary` | `dietaryRestriction` | 苦手食材・制限 | 発火 | 飲食配慮注意 |
| `dietary` | `alcoholRestricted` | アルコール不可 | 発火 | アルコール提供注意 |
| `transport`<br/>お車・送迎手配 | `selfDrive` | ご自身で運転 | 発火 | お車運転・飲酒注意 |
| `transport` | `chauffeur` | ハイヤー手配 | 非発火 | — |
| `transport` | `companyCar` | 社用車（運転手付） | 非発火 | — |
| `transport` | `taxi` | タクシー手配 | 非発火 | — |
| `companion`<br/>同伴者・隣席関係 | `spouseOrFamily` | 配偶者・ご家族 | 発火 | 同伴者注意 |
| `companion` | `coAttendee` | 共同出席・役員 | 発火 | 同伴者注意 |
| `companion` | `secretaryOrInterpreter` | 秘書・通訳帯同 | 発火 | 同伴者注意 |
| `other`<br/>その他 | `wheelchair` | 車椅子・歩行配慮 | 発火 | 車椅子・動線注意 |
| `other` | `photoNg` | 撮影・掲載NG | 発火 | 撮影・映り込み注意 |
| `other` | `giftLaterShipping` | ギフト後日郵送 | 発火 | ギフト手配注意 |
| `other` | `environmentCare` | 会場環境・空調配慮 | 非発火 | — |
| `other` | `escortCare` | 動線・誘導配慮 | 発火 | 誘導・動線注意 |

- **抽出・重複排除・備考の扱い**
  - `CustomerProfile.derivedAlerts` は `arrangements` の格納順（DB `sort_order` 昇順）に `derivedAlertTag` を走査し、`Set<String>` により完全一致タグを重複排除する（例：`companion` 配下の複数小項目が存在しても「同伴者注意」は 1 件のみ出力）。独自の優先度再ソートは行わない。
  - `hasCautionAlert` は `derivedAlerts.isNotEmpty` で判定するため、ハイヤー手配や空調配慮のみでは座席セルの「！」バッジは点灯しない。
  - 自由備考 `note` は `trimmedNote` にて前後空白トリム（空文字は `null` 化）され、警告タグには結合せず基本情報セクション内でのみ表示する。

#### LOG-07：特例・ロス管理プレビュー計算と一括確定（`InventoryAdjustViewModel`）

- **仮想残数（プレビュー指標）計算式**
  - `totalStagedOverrides = _stagedOverrides.values.fold(0, (sum, count) => sum + count)`
  - `previewDistributedCount = baseDistributedCount + totalStagedOverrides`
  - `previewOverrideCount = baseOverrideCount + totalStagedOverrides`
  - `previewLossCount = baseLossCount + _stagedLossDelta`
  - `previewRemainingStock = baseRemainingStock - _stagedLossDelta - totalStagedOverrides`
- **ロス増減制約（`stageLossDelta(delta)`）**
  - `delta == 0` は無操作。
  - 更新値は `(_stagedLossDelta + delta).clamp(-baseLossCount, baseRemainingStock - totalStagedOverrides)` に制限し、変化がない場合は `notifyListeners()` を発火しない。
- **顧客タップ時分岐**
  1. **通常配布上限未達かつ提供対象エリアの顧客タップ（`_handleNonEligibleTap`）**：
     - `previewRemainingStock <= 0` → `AppAlertPrompts.showPreviewOutOfStockNotice`（DLG-10）を表示して中断。
     - `baseRemainingStock <= 0`（未確定ロス減少分に依存する残数のみ）→ `AppAlertPrompts.showUncommittedLossNotice`（DLG-10）を表示して中断。
     - 上記通過時 → `AppAlertPrompts.confirmNormalDistributionFromDialog`（DLG-04）を表示し、承認時のみ `distributeNormal(seatId)` を通じて **ステージングせず即時通常配布としてコミット** する。
  2. **上限到達済または提供対象外エリアの顧客タップ（`tryStepSeat(seatId, delta)`）**：
     - `next = current + delta < 0` → 無操作で `true` を返却。
     - `delta > 0 && previewRemainingStock <= 0` → `false` を返却し、呼び出し元が `AppAlertPrompts.showPreviewStockLimitNotice`（DLG-10）を表示。
     - `next == 0` → `_stagedOverrides.remove(seatId)`（UI 縮小アニメ用に `_lastDisplayCounts[seatId]` を保持）。`next > 0` → `_stagedOverrides[seatId] = next`。いずれも `notifyListeners()` を発火し `true` を返却。
- **一括確定処理（`commitChanges`）および通知粒度**
  - `hasPendingChanges == false` の場合は無操作。
  - 確定開始時に `_stagedLossDelta = 0`・`_stagedOverrides.clear()` を先に実行した上で、以下の順でリポジトリへ適用する。
    1. `lossDeltaToCommit != 0` の場合、`repository.adjustServiceLoss(serviceKey, lossDeltaToCommit)` を実行（`VenueRepository.notifyListeners()` が 1 回発火）。
    2. `overrideEntries` の各座席・各件数分だけ `repository.distributeOverrideService(seatId, serviceKey)` をループ実行（**現実装では 1 件ごとに `VenueRepository.notifyListeners()` が逐次発火する**）。
    3. 最後に `InventoryAdjustViewModel.notifyListeners()` を 1 回発火し、ダイアログを閉じる。
- **リセット（`clearAll`）**
  - 確認ダイアログを挟まず、全クラスの `_stagedOverrides` と `_stagedLossDelta` を一括クリアし `notifyListeners()` を発火する。

#### LOG-08：メモ並び順・折りたたみ・下書き（Draft）制御

- **並び順と折りたたみ**
  - 新規追加（`NoteSectionController.commitCreate`）は `items.insert(0, ...)` で先頭へ挿入し、最新登録が先頭に来る降順を維持する（`id` は `'draft_${DateTime.now().microsecondsSinceEpoch}'`、`createdAt` は `YYYY/MM/DD HH:mm`）。なお、`serviceLogs` は座席マトリクス側の配布順アイコン表示のためメモリ上では末尾追加（昇順）で保持し、顧客詳細画面のサービス利用状況セクション描画時に逆順（日時降順）へ変換して表示する。
  - 顧客詳細画面のサービス利用状況・特別要望・フィードバックはすべて日時降順で表示し、**3 件を超える場合**は自動的に折りたたむ。
- **インライン下書きライフサイクル（`NoteSectionController`）**

```mermaid
stateDiagram-v2
    [*] --> 閲覧表示
    閲覧表示 --> 新規作成編集 : startCreate()（editingItemId = null, isCreating = true）
    閲覧表示 --> 既存カード編集 : startEdit(id)（isCreating = false, editingItemId = id）
    新規作成編集 --> 既存カード編集 : startEdit(id)（排他切替）
    既存カード編集 --> 新規作成編集 : startCreate()（排他切替）
    新規作成編集 --> 閲覧表示 : cancelCreate()
    既存カード編集 --> 閲覧表示 : cancelEdit()
    新規作成編集 --> 保存実行 : commitCreate()（trim 後非空）
    既存カード編集 --> 保存実行 : commitEdit()（trim 後非空）
    保存実行 --> 閲覧表示 : onCommitToParent() → Delete-Insert 同期完了
```

- **排他制御・検証・削除ガード**
  - `startCreate()` は `editingItemId = null`、`startEdit(id)` は `isCreating = false` を同時に設定するため、同一セクション内で同時に編集可能となるカードは常に最大 1 件に制限される。
  - `commitCreate` / `commitEdit` は `content.trim().isEmpty` の場合、状態変更・親通知を行わず早期リターンする。
  - `deleteItem(id)` は対象要素を削除し、`editingItemId == id` だった場合は `editingItemId = null` へクリアした上で `onCommitToParent(items)` を呼び出す。
  - 親コールバックは `VenueRepository._replaceCustomerNotes` を経由し、メモリ配列を全置換した上で SQLite の `replaceCustomerNotes`（トランザクション内 Delete-Insert、`sort_order = i + 1`）を `_writeChain` へ投入する。

---

## 3. 永続化同期・非同期直列制御と起動マイグレーション

### 3.1 `_writeChain` による非同期直列化

現場での連続タップによる DB ロック競合と 60fps 描画ブロックを防ぐため、`VenueRepository` はすべての更新操作を **「メモリキャッシュ即時更新 → `_enqueueWrite` 投入 → `notifyListeners()`」** の順で処理する。

```mermaid
sequenceDiagram
    actor Staff as 会場スタッフ
    participant UI as UI / ViewModel
    participant Repo as VenueRepository<br/>メモリキャッシュ + _writeChain
    participant DB as SqliteVenueService<br/>SQLite トランザクション

    Staff->>UI: 連続タップ A（配布など）
    UI->>Repo: distributeSpecificService
    Repo->>Repo: メモリ台帳・履歴を即時更新
    Repo->>DB: _enqueueWrite(Task A) を _writeChain へ連結
    Repo-->>UI: notifyListeners()（即座に再描画）

    Staff->>UI: 直後に連続タップ B（配布/ロス更新など）
    UI->>Repo: adjustServiceLoss
    Repo->>Repo: メモリ台帳を即時更新
    Repo->>Repo: _enqueueWrite(Task B) を Task A の後に連結
    Repo-->>UI: notifyListeners()（即座に再描画）

    Note over Repo,DB: Task A が失敗しても .catchError() で捕捉し debugPrint のみ行うため<br/>_writeChain は切断されず Task B が直列実行される
    DB--xRepo: Task A 例外発生（catchError で吸収・ログ出力）
    Repo->>DB: Task B 開始（Task A 完了/エラー吸収後）
    DB-->>Repo: Task B コミット完了
```

- **エラー時のチェーン継続性と整合性の扱い（現実装）**
  - `_enqueueWrite` は `_writeChain = _writeChain.then((_) => task()).catchError((error, stackTrace) { debugPrint(...); })` として実装されている。
  - 先行タスク（Task A）が失敗しても `.catchError` で吸収するためチェーンが破壊されず、後続タスク（Task B）が正常に直列実行される。一方で、メモリキャッシュの自動ロールバックや UI へのエラー再通知は現実装では行わない（詳細は 4 章 `ERR-07` 参照）。
- **初期化時の直列待機（`resetToDemoData`）**
  - `VenueRepository.resetToDemoData()` は冒頭で `await _writeChain;` を実行し、進行中の非同期 DB 書込がすべて完了してからテーブル DROP ＆ 再シードを行うことで、リセット処理との競合を防止する。

### 3.2 起動時ロード・後方互換マイグレーション・初期化フロー

1. **データソース切替（`main.dart`）**：ビルド時定数 `const bool.fromEnvironment('USE_MOCK', defaultValue: false)` により、`true` なら `InMemoryVenueDataSource`、`false` なら `SqliteVenueService` を生成する。
2. **DB 接続とテーブル生成（`AppDatabase`）**：`PRAGMA foreign_keys = ON;` を設定し、8 テーブルおよび 6 インデックスを生成する。
3. **後方互換カラム補完（`_ensureColumnsMigrated`）**：`PRAGMA table_info` で `service_catalog.loss_count` と `service_logs.is_override` の存在を確認し、未存在時のみ `ALTER TABLE ... ADD COLUMN ... NOT NULL DEFAULT 0` を無停止実行する。
4. **空 DB 判定と自動シード（`_ensureSeededIfEmpty`）**：`venue_seats` のレコード件数が `0` の場合のみ、単一トランザクション内で `VenueDatabaseSeeder.seedAll`（82 席・満席顧客・在庫・権限）を一括投入する。
5. **旧時刻形式の冪等変換（`_normalizeLegacyTimestamps`）**：`customers.check_in_time` および `service_logs.distributed_at` のうち `'/'` を含まない旧 `HH:mm` 文字列に対し、`SeedVenueData.seedEventDate + ' '` を前置して `YYYY/MM/DD HH:mm` へ一括正規化する。
6. **スナップショット全量読込**：`VenueDatabaseReader.readSnapshot(db)` の結果を `_applySnapshot` でメモリキャッシュへ反映し、`notifyListeners()` を発火する。
7. **手動初期化（F-01-10）**：`DLG-08` 承認後、`MatrixViewModel.resetDemoData()` が全モード・選択状態を閲覧状態へ戻し（`selectedZone` は維持）、`await _writeChain` → `resetAllTables()` → `loadSnapshot()` の順で再構築する。

---

## 4. 入力検証・エラーハンドリング・通知マトリクス

`AppAlertPrompts` の実メソッドおよび各クラスのガード条件に基づくエラー処理一覧を以下に示す。

| エラー ID | 発生画面 / 契機 | 発生条件 | メモリ更新 | DB 更新 | ユーザー通知（種別・実メソッド） | 復旧・現実装メモ |
| :--- | :--- | :--- | :---: | :---: | :--- | :--- |
| **ERR-01** | SCR-01 / 配布切替・配布要求 | 提供対象外エリアのサービスを選択または通常配布要求 | 拒否 | なし | なし（SCR-01 操作バーはロック・タップ無効） | `MatrixViewModel.toggleServiceMode` で無操作、`distributeSpecificService` は `zoneNotAllowed` 返却。SCR-02/03 では確認を経て特例配布へ振替可 |
| **ERR-02** | SCR-01 / SCR-02 / SCR-03 | 在庫残数 `0` での配布、または SCR-03 で `previewRemainingStock <= 0` / 未確定ロス減少依存 | 拒否 | なし | 通知ダイアログ（DLG-10）：<br/>`showOutOfStockNotice`<br/>`showPreviewStockLimitNotice`<br/>`showPreviewOutOfStockNotice`<br/>`showUncommittedLossNotice` | `tryConsumeStock` / `tryStepSeat` が `false` を返し操作を拒否 |
| **ERR-03** | SCR-01（`MOD-02`） | 通常配布モードで個人上限（3/2/1 点）到達済の顧客へ配布要求 | 拒否 | なし | 通知ダイアログ（DLG-10）：<br/>`showLimitReachedNotice`（在庫カードまたは詳細画面からの特例配布を案内） | `validateNormalEligibility` が `limitReached` を返却（`outOfStock` より優先判定） |
| **ERR-04** | SCR-01（`MOD-03`） | 取消モードで対象サービス配布数 `0` の顧客をタップ | 無操作 | なし | なし | `hasDistributedStock` または `lastIndexWhere == -1` で早期リターン |
| **ERR-05** | SCR-03（ロス調整） | ロス増減が下限（`-baseLossCount`）未満または上限（`baseRemainingStock - totalStagedOverrides`）超過 | クランプ / 拒否 | なし | 増減ボタンはクランプのみ（無通知）。直接入力上限超過時は通知ダイアログ（DLG-10）：`showLossLimitNotice` | 仮想残数が負にならない範囲に厳格制限 |
| **ERR-06** | SCR-02（メモ編集） | 特別要望・フィードバックの本文が空文字または空白のみでの保存要求 | 拒否 | なし | なし（編集カードを維持） | `NoteSectionController.commitCreate` / `commitEdit` が `content.trim().isEmpty` で早期リターン |
| **ERR-07** | 全画面（非同期 DB 書込） | SQLite トランザクション失敗、制約違例、ディスク I/O 異常等 | **反映済** | 失敗 | **なし（現実装）** | **現実装**：`_enqueueWrite` の `catchError` で `debugPrint` 出力のみ。後続キューは継続実行。<br/>**改善予定**：失敗時のスナップショット再読込（ロールバック）および警告バナー通知の導入 |
| **ERR-08** | アプリ起動時（`main.dart`） | `repository.initialize()` における SQLite 初期化・読込失敗 | 初期値維持 | — | **なし（現実装）** | **現実装**：`try-catch` で `debugPrint` 出力後、`VenueRepository` 既定のインメモリ初期データ（`SeedVenueData`）のまま起動継続。<br/>**改善予定**：起動時フォールバック動作中である旨の通知表示 |

---

## 5. 主要 UI コントローラ・レイアウト制御補足

独立したアニメーションやオーバーレイ、局所フォーム状態、および動的レイアウト計算を持つ以下のコンポーネントについて、制御境界を記録する。

| ファイル名 / クラス名 | コントローラ・制御種別 | 主な状態・ガード条件 |
| :--- | :--- | :--- |
| `control_elastic_board.dart` | アニメーション制御<br/>（`AnimationController`） | `activeServiceMode != null` の変化を `didUpdateWidget` で検知し 520ms（`Curves.easeOutBack`）の双方向トラック遷移を駆動。非表示側トラック（取消 ⇄ 受付・席替）には `IgnorePointer` を付与し遷移中の誤タップを防止。`_lastRightIsSeatChange` で収納中も直前の右側グラデーション色を維持。 |
| `header_checkin_popover.dart` | ポップオーバー / 時刻入力制御<br/>（`CompositedTransformFollower`） | 全画面透過の背面 `GestureDetector` タップで `onClose` を発火。時刻調整は `showTimePicker`（`alwaysUse24HourFormat: true`、00:00〜23:59）を使用し、現在時刻パース失敗時は `18:00` へフォールバック。確定時のみ `HH:mm` を返却し、`VenueRepository.normalizeDateTimeYmdHm` が年月日を補完して永続化。 |
| `note_section_controller.dart` | 下書きフォーム制御<br/>（`ChangeNotifier`） | `isCreating` と `editingItemId` の相互排他により同一セクション内の同時編集を 1 件に制限。`content.trim().isEmpty` による空保存ガード、および編集中カード削除時の `editingItemId = null` 自動クリアを保持。 |
| `SeatTheaterRowLayout` / `SeatTheaterMetrics`<br/>（`ui/matrix/widgets/seat/`） | 動的座席行構築・等比スケール計算 | `VenueSeat`（`rowOrder` / `blockOrder` / `seatOrder` / `seatType`）の座標定義から行および通路ブロックを動的に組み立て、UI 側への座席配置ハードコードを排除。最小基準幅を超える大規模会場では基準寸法を維持して横スクロールを有効化し、画面幅に余白がある場合は席幅・席間隔・通路幅を等比スケールして右端マージンへ整列させる。 |