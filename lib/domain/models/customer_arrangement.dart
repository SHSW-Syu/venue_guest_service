/// 【第1層：大項目】DBの category_code に対応する4大分類
enum ArrangementCategory {
  dietary('飲食・アレルギー配慮'),
  transport('お車・送迎手配'),
  companion('同伴者・隣席関係'),
  other('その他');

  final String label;

  const ArrangementCategory(this.label);
}

/// 【第2層：小項目】事前Webフォームの選択項目に対応。上部アラートは短い「〇〇注意」に統一
enum ArrangementSubItem {
  // 1. 飲食・アレルギー配慮
  allergy(
    category: ArrangementCategory.dietary,
    label: 'アレルギーあり',
    triggersAlert: true,
    shortAlertTag: 'アレルギー注意',
  ),
  dietaryRestriction(
    category: ArrangementCategory.dietary,
    label: '苦手食材・制限',
    triggersAlert: true,
    shortAlertTag: '飲食配慮注意',
  ),
  alcoholRestricted(
    category: ArrangementCategory.dietary,
    label: 'アルコール不可',
    triggersAlert: true,
    shortAlertTag: 'アルコール提供注意',
  ),

  // 2. お車・送迎手配
  selfDrive(
    category: ArrangementCategory.transport,
    label: 'ご自身で運転',
    triggersAlert: true,
    shortAlertTag: 'お車運転・飲酒注意',
  ),
  chauffeur(
    category: ArrangementCategory.transport,
    label: 'ハイヤー手配',
    triggersAlert: false,
  ),
  companyCar(
    category: ArrangementCategory.transport,
    label: '社用車（運転手付）',
    triggersAlert: false,
  ),
  taxi(
    category: ArrangementCategory.transport,
    label: 'タクシー手配',
    triggersAlert: false,
  ),

  // 3. 同伴者・隣席関係
  spouseOrFamily(
    category: ArrangementCategory.companion,
    label: '配偶者・ご家族',
    triggersAlert: true,
    shortAlertTag: '同伴者注意',
  ),
  coAttendee(
    category: ArrangementCategory.companion,
    label: '共同出席・役員',
    triggersAlert: true,
    shortAlertTag: '同伴者注意',
  ),
  secretaryOrInterpreter(
    category: ArrangementCategory.companion,
    label: '秘書・通訳帯同',
    triggersAlert: true,
    shortAlertTag: '同伴者注意',
  ),

  // 4. その他
  wheelchair(
    category: ArrangementCategory.other,
    label: '車椅子・歩行配慮',
    triggersAlert: true,
    shortAlertTag: '車椅子・動線注意',
  ),
  photoNg(
    category: ArrangementCategory.other,
    label: '撮影・掲載NG',
    triggersAlert: true,
    shortAlertTag: '撮影・映り込み注意',
  ),
  giftLaterShipping(
    category: ArrangementCategory.other,
    label: 'ギフト後日郵送',
    triggersAlert: true,
    shortAlertTag: 'ギフト手配注意',
  ),
  environmentCare(
    category: ArrangementCategory.other,
    label: '会場環境・空調配慮',
    triggersAlert: false,
  ),
  escortCare(
    category: ArrangementCategory.other,
    label: '動線・誘導配慮',
    triggersAlert: true,
    shortAlertTag: '誘導・動線注意',
  );

  final ArrangementCategory category;
  final String label;
  final bool triggersAlert;
  final String? shortAlertTag;

  const ArrangementSubItem({
    required this.category,
    required this.label,
    required this.triggersAlert,
    this.shortAlertTag,
  });
}

/// 【3層統合モデル】大項目 ＋ 小項目 ＋ 自由備考
class CustomerArrangement {
  final ArrangementSubItem subItem;
  final String? note;

  const CustomerArrangement({required this.subItem, this.note});

  ArrangementCategory get category => subItem.category;

  String? get trimmedNote =>
      (note != null && note!.trim().isNotEmpty) ? note!.trim() : null;

  /// 上部警告バー＆座席セル「！」バッジ用：「〇〇注意」のみを返す
  String? get derivedAlertTag =>
      subItem.triggersAlert ? subItem.shortAlertTag : null;
}