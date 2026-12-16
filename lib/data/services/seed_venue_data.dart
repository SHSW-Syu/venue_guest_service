import 'package:venue_guest_service/data/services/seed_customer_roster.dart';
import 'package:venue_guest_service/domain/models/customer_arrangement.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';

abstract final class SeedVenueData {
  static const String seedEventDate = '2026/11/30';

  static const Map<String, ({String label, int total})> _catalogTotals = {
    'Champagne': (label: 'シャンパン', total: 15),
    'Snack': (label: 'スイーツ', total: 50),
    'Gift': (label: 'ギフト', total: 85),
  };

  static String? _withSeedDate(String? rawTime) {
    final String trimmed = rawTime?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return trimmed.contains('/') ? trimmed : '$seedEventDate $trimmed';
  }

  static String extractSeatNumber(String seatId) {
    final parts = seatId.split('-');
    if (parts.length >= 3) {
      return '${parts[1]}-${parts[2]}';
    }
    return seatId;
  }

  static String formatFullSeatLabel(String seatId) {
    final tier = MembershipTier.fromSeatId(seatId);
    final seatNum = extractSeatNumber(seatId);
    return tier.formatSeatLabel(seatNum);
  }

  /// 初期顧客シードの配布ログ件数と100%一致する初期在庫マップを生成
  static Map<String, Map<String, dynamic>> createInitialInventory() {
    final Map<String, CustomerProfile> customers = createInitialCustomers();
    final Map<String, int> distributedCounts = {
      for (final key in _catalogTotals.keys) key: 0,
    };
    final Map<String, int> overrideCounts = {
      for (final key in _catalogTotals.keys) key: 0,
    };

    for (final customer in customers.values) {
      for (final log in customer.serviceLogs) {
        if (distributedCounts.containsKey(log.serviceKey)) {
          distributedCounts[log.serviceKey] =
              distributedCounts[log.serviceKey]! + 1;
          if (log.isOverride) {
            overrideCounts[log.serviceKey] =
                overrideCounts[log.serviceKey]! + 1;
          }
        }
      }
    }

    return {
      for (final entry in _catalogTotals.entries)
        entry.key: {
          'label': entry.value.label,
          'total': entry.value.total,
          'distributed': distributedCounts[entry.key]!,
          'override': overrideCounts[entry.key]!,
          'loss': 0,
          'remaining': entry.value.total - distributedCounts[entry.key]!,
        },
    };
  }

  /// 全82席のリアル顧客プロファイルを一括生成（事前手配・当日配布・メモ・履歴を統合）
  static Map<String, CustomerProfile> createInitialCustomers() {
    final Map<String, CustomerProfile> result = {};
    int index = 0;

    for (final entry in SeedCustomerRoster.entries.entries) {
      final String seatId = entry.key;
      final SeedRosterEntry base = entry.value;
      final MembershipTier tier = MembershipTier.fromSeatId(seatId);

      result[seatId] = CustomerProfile(
        seatId: seatId,
        customerCode: base.code,
        name: base.name,
        furigana: base.furigana,
        gender: base.gender,
        vipTier: tier.memberLabel,
        organization: base.org,
        language: base.lang,
        checkInTime: _withSeedDate(base.checkIn),
        arrangements: List<CustomerArrangement>.of(
          _preEventArrangements[seatId] ?? const [],
        ),
        serviceLogs: List<ServiceRecord>.of(
          _initialServiceLogs[seatId] ?? const [],
        ),
        specialRequirements: List<GuestNote>.of(
          _initialRequirements[seatId] ?? const [],
        ),
        serviceFeedbacks: List<GuestNote>.of(
          _initialFeedbacks[seatId] ?? const [],
        ),
        attendanceHistory: _buildAttendanceHistory(seatId, tier, index),
      );
      index++;
    }

    return result;
  }

  /// カスタム拡張座席が追加された場合のみの予備フォールバック
  static CustomerProfile generateFallbackCustomer(String seatId) {
    final SeedRosterEntry? known = SeedCustomerRoster.entries[seatId];
    if (known != null) {
      return createInitialCustomers()[seatId]!;
    }

    final MembershipTier tier = MembershipTier.fromSeatId(seatId);
    final int hash = seatId.hashCode.abs();
    final String serial = ((hash % 600) + 300).toString().padLeft(4, '0');

    return CustomerProfile(
      seatId: seatId,
      customerCode: '${tier.idPrefix}-2026-$serial',
      name: '佐伯 隆一',
      furigana: 'サエキ リュウイチ',
      gender: CustomerGender.male,
      vipTier: tier.memberLabel,
      organization: '佐伯総合研究所・代表理事',
      language: '日本語',
      checkInTime: null,
      attendanceHistory: const [],
    );
  }

  // ============================================================
  // 1. 事前Webフォーム登録済みの個別手配（全20席：うち警告「！」対象15席、通常手配のみ5席）
  // ============================================================
  static const Map<String, List<CustomerArrangement>> _preEventArrangements = {
    'VVIP-A-3': [
      CustomerArrangement(
        subItem: ArrangementSubItem.allergy,
        note: '甲殻類・ナッツ類（提供前に原材料を要確認）',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.chauffeur,
        note: '21:15 正面車寄せ待機（黒塗ハイヤー）',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.coAttendee,
        note: '隣席 A-4：佐藤 健一 様と共同ご出席',
      ),
    ],
    'VVIP-A-4': [
      CustomerArrangement(
        subItem: ArrangementSubItem.selfDrive,
        note: '地下駐車場 VIP-02区画（アルコール提供厳禁）',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.dietaryRestriction,
        note: '低糖質スイーツ希望・生クリーム控えめ',
      ),
    ],
    'VVIP-B-3': [
      CustomerArrangement(
        subItem: ArrangementSubItem.wheelchair,
        note: 'エレベーター動線確保・段差スロープ案内済み',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.companyCar,
        note: '21:00 北口ロータリー待機',
      ),
    ],
    'VVIP-B-4': [
      CustomerArrangement(
        subItem: ArrangementSubItem.giftLaterShipping,
        note: '当日手渡し不要・翌日皇都美術館へ配送手配',
      ),
    ],
    'VIP-A-1': [
      CustomerArrangement(
        subItem: ArrangementSubItem.secretaryOrInterpreter,
        note: '隣席 A-2：水野 沙耶香 様（専属通訳）帯同',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.photoNg,
        note: '公式記録写真・SNS等への映り込み厳禁',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.environmentCare,
        note: '空調直接風を避けブランケット常備希望',
      ),
    ],
    'VIP-A-2': [
      CustomerArrangement(
        subItem: ArrangementSubItem.secretaryOrInterpreter,
        note: '隣席 A-1：Elena Rostova 様の通訳として同席',
      ),
    ],
    'VIP-A-5': [
      CustomerArrangement(
        subItem: ArrangementSubItem.chauffeur,
        note: '21:10 正面車寄せ待機',
      ),
    ],
    'VIP-B-1': [
      CustomerArrangement(
        subItem: ArrangementSubItem.allergy,
        note: '乳製品・そばアレルギー（グルテンフリー希望）',
      ),
    ],
    'VIP-B-5': [
      CustomerArrangement(
        subItem: ArrangementSubItem.spouseOrFamily,
        note: '隣席 B-6：榊原 佳代子 様（ご夫妻でのご出席）',
      ),
      CustomerArrangement(
        subItem: ArrangementSubItem.escortCare,
        note: 'お足元配慮のため休憩時は優先化粧室へご案内',
      ),
    ],
    'VIP-B-6': [
      CustomerArrangement(
        subItem: ArrangementSubItem.spouseOrFamily,
        note: '隣席 B-5：榊原 誠二 様（ご夫妻でのご出席）',
      ),
    ],
    'VIP-C-1': [
      CustomerArrangement(
        subItem: ArrangementSubItem.photoNg,
        note: 'メディア取材・客席後方からの撮影NG',
      ),
    ],
    'VIP-C-4': [
      CustomerArrangement(
        subItem: ArrangementSubItem.chauffeur,
        note: '21:00 東ゲート車寄せ待機',
      ),
    ],
    'VIP-D-1': [
      CustomerArrangement(
        subItem: ArrangementSubItem.taxi,
        note: '閉演後 21:15 ハイグレードタクシー1台手配',
      ),
    ],
    'VIP-D-3': [
      CustomerArrangement(
        subItem: ArrangementSubItem.alcoholRestricted,
        note: 'アルコール全般不可・ノンアルコールドリンクのみ',
      ),
    ],
    'General-E-1': [
      CustomerArrangement(
        subItem: ArrangementSubItem.environmentCare,
        note: 'プレス席連絡のため出入口に近い通路側動線を確認済み',
      ),
    ],
    'General-F-1': [
      CustomerArrangement(
        subItem: ArrangementSubItem.spouseOrFamily,
        note: '隣席 F-2：清水 結衣 様とご夫妻で出席',
      ),
    ],
    'General-G-5': [
      CustomerArrangement(
        subItem: ArrangementSubItem.selfDrive,
        note: 'B2駐車場 一般-14区画利用',
      ),
    ],
    'General-H-4': [
      CustomerArrangement(
        subItem: ArrangementSubItem.allergy,
        note: 'キウイ・桃など果物アレルギーあり',
      ),
    ],
    'General-J-3': [
      CustomerArrangement(
        subItem: ArrangementSubItem.giftLaterShipping,
        note: '荷物都合によりギフトは編集部宛て後日発送',
      ),
    ],
    'General-L-4': [
      CustomerArrangement(
        subItem: ArrangementSubItem.taxi,
        note: '閉演後 帝国ホテル行きタクシー手配希望',
      ),
    ],
  };

  // ============================================================
  // 2. 当日配布済みサービス初期ログ（DB保存形式 YYYY/MM/DD HH:mm 完全統一）
  // ============================================================
  static const Map<String, List<ServiceRecord>> _initialServiceLogs = {
    'VVIP-A-3': [
      ServiceRecord(
        id: 'srv_01',
        serviceKey: 'Champagne',
        timestamp: '2026/11/30 18:30',
      ),
      ServiceRecord(
        id: 'srv_02',
        serviceKey: 'Champagne',
        timestamp: '2026/11/30 19:05',
      ),
      ServiceRecord(
        id: 'srv_03',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:45',
      ),
    ],
    'VVIP-A-4': [
      ServiceRecord(
        id: 'srv_04',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:36',
      ),
      ServiceRecord(
        id: 'srv_05',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:46',
      ),
    ],
    'VVIP-B-3': [
      ServiceRecord(
        id: 'srv_06',
        serviceKey: 'Champagne',
        timestamp: '2026/11/30 18:34',
      ),
      ServiceRecord(
        id: 'srv_07',
        serviceKey: 'Champagne',
        timestamp: '2026/11/30 19:10',
      ),
      ServiceRecord(
        id: 'srv_08',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:50',
      ),
    ],
    'VIP-A-1': [
      ServiceRecord(
        id: 'srv_09',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:52',
      ),
      ServiceRecord(
        id: 'srv_10',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:55',
      ),
    ],
    'VIP-A-5': [
      ServiceRecord(
        id: 'srv_11',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:42',
      ),
      ServiceRecord(
        id: 'srv_12',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:44',
      ),
    ],
    'VIP-B-1': [
      ServiceRecord(
        id: 'srv_13',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:50',
      ),
    ],
    'VIP-B-5': [
      ServiceRecord(
        id: 'srv_14',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:48',
      ),
    ],
    'VIP-B-6': [
      ServiceRecord(
        id: 'srv_15',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:48',
      ),
    ],
    'VIP-C-1': [
      ServiceRecord(
        id: 'srv_16',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 19:02',
      ),
      ServiceRecord(
        id: 'srv_17',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 19:04',
      ),
    ],
    'VIP-D-1': [
      ServiceRecord(
        id: 'srv_18',
        serviceKey: 'Snack',
        timestamp: '2026/11/30 18:58',
      ),
    ],
    'General-E-4': [
      ServiceRecord(
        id: 'srv_19',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 19:08',
      ),
    ],
    'General-F-1': [
      ServiceRecord(
        id: 'srv_20',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:56',
      ),
    ],
    'General-F-2': [
      ServiceRecord(
        id: 'srv_21',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:56',
      ),
    ],
    'General-G-1': [
      ServiceRecord(
        id: 'srv_22',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 19:01',
      ),
    ],
    'General-H-4': [
      ServiceRecord(
        id: 'srv_23',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:53',
      ),
    ],
    'General-L-4': [
      ServiceRecord(
        id: 'srv_24',
        serviceKey: 'Gift',
        timestamp: '2026/11/30 18:50',
      ),
    ],
  };

  // ============================================================
  // 3. 当日オペレーション記録（特別要望・フィードバック）
  // ============================================================
  static final Map<String, List<GuestNote>> _initialRequirements = {
    'VVIP-A-3': [
      GuestNote(
        id: 'req_01',
        targetService: 'Champagne',
        content: 'ヴィンテージ銘柄のみ提供・氷なし・グラスは常に冷えた状態を維持',
        createdAt: '2026/11/30 18:20',
      ),
    ],
    'VVIP-A-4': [
      GuestNote(
        id: 'req_02',
        targetService: 'Snack',
        content: 'お車運転につきノンアルコール炭酸水と低糖質スイーツのペアリングで提供',
        createdAt: '2026/11/30 18:24',
      ),
    ],
    'VVIP-B-3': [
      GuestNote(
        id: 'req_03',
        targetService: 'Champagne',
        content: 'サイドテーブル右手の取りやすい位置へグラスを配置',
        createdAt: '2026/11/30 18:28',
      ),
    ],
    'VIP-B-1': [
      GuestNote(
        id: 'req_04',
        targetService: 'Snack',
        content: '乳製品不使用の季節フルーツコンポートへ差し替え手配済み',
        createdAt: '2026/11/30 18:45',
      ),
    ],
    'VIP-C-4': [
      GuestNote(
        id: 'req_05',
        targetService: 'Gift',
        content: 'ご到着後、お帰りの東ゲート車寄せにてハイヤー乗車時にギフトを手渡し希望',
        createdAt: '2026/11/30 18:05',
      ),
    ],
  };

  static final Map<String, List<GuestNote>> _initialFeedbacks = {
    'VVIP-A-3': [
      GuestNote(
        id: 'fb_01',
        content: '入場時のエスコート対応およびワイド席の眺望に大変ご満足いただけました。',
        createdAt: '2026/11/30 18:35',
      ),
    ],
    'VIP-A-1': [
      GuestNote(
        id: 'fb_02',
        content: '空調が少し肌寒いとのお声あり。カシミヤブランケットをお渡しし快適とのこと。',
        createdAt: '2026/11/30 19:02',
      ),
    ],
    'VIP-B-5': [
      GuestNote(
        id: 'fb_03',
        content: 'ご夫妻での隣席配置と事前のお足元動線案内に感謝のお言葉をいただきました。',
        createdAt: '2026/11/30 18:55',
      ),
    ],
    'General-E-4': [
      GuestNote(
        id: 'fb_04',
        content: '限定ギフトの装丁デザインについて高評価。次号ライフスタイル特集での紹介を検討中。',
        createdAt: '2026/11/30 19:15',
      ),
    ],
    'General-L-4': [
      GuestNote(
        id: 'fb_05',
        content: '英語でのスムーズな受付案内について好印象とのフィードバックあり。',
        createdAt: '2026/11/30 18:58',
      ),
    ],
  };

  // ============================================================
  // 4. 事前CRM連携の過去参加履歴（ランク・顧客ごとに0〜3件の自然な実績分布）
  // ============================================================
  static const List<({String date, String name})> _pastEvents = [
    (date: '2026-06-14', name: 'サマー・シンフォニー晩餐会'),
    (date: '2025-12-20', name: '冬季チャリティーガラ'),
    (date: '2025-09-15', name: 'オータム・プライベートコレクション'),
    (date: '2025-05-18', name: '現代アート特別内覧会'),
    (date: '2024-11-22', name: 'グローバル・イノベーション晩餐会'),
  ];

  static List<AttendanceRecord> _buildAttendanceHistory(
    String seatId,
    MembershipTier tier,
    int index,
  ) {
    if (tier == MembershipTier.vvip) {
      return [
        AttendanceRecord(
          date: _pastEvents[0].date,
          eventName: _pastEvents[0].name,
          seatTier: '特別貴賓席',
        ),
        AttendanceRecord(
          date: _pastEvents[1].date,
          eventName: _pastEvents[1].name,
          seatTier: '特別貴賓席',
        ),
        if (index.isEven)
          AttendanceRecord(
            date: _pastEvents[2].date,
            eventName: _pastEvents[2].name,
            seatTier: '特別貴賓席',
          ),
      ];
    }

    if (tier == MembershipTier.vip) {
      final int count = (index % 3 == 0) ? 2 : 1;
      return [
        for (int i = 0; i < count; i++)
          AttendanceRecord(
            date: _pastEvents[(index + i) % _pastEvents.length].date,
            eventName: _pastEvents[(index + i) % _pastEvents.length].name,
            seatTier: (i == 1 && index.isOdd) ? '一般招待席' : '優待来賓席',
          ),
      ];
    }

    final int mod = index % 4;
    if (mod == 0) return const [];
    final int count = mod == 3 ? 2 : 1;
    return [
      for (int i = 0; i < count; i++)
        AttendanceRecord(
          date: _pastEvents[(index + i + 1) % _pastEvents.length].date,
          eventName: _pastEvents[(index + i + 1) % _pastEvents.length].name,
          seatTier: '一般招待席',
        ),
    ];
  }
}