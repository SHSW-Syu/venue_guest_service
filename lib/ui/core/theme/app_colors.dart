import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/membership_tier.dart';

/// アプリ全体のカラーパレット定義（全UI要素を不透明ソリッドカラーで統一）
abstract final class AppColors {
  // メインカラー＆アクセントブルー系
  static const Color primaryDark = Color(0xFF1E293B);
  static const Color accentBlue = Color(0xFF2563EB);
  static const Color accentBlueLight = Color(0xFFDBEAFE);
  static const Color accentBlueBorder = Color(0xFF93C5FD);

  // ニュートラル・スレート階調（次級可読テキスト ／ 弱化・非活性ガイドの2段階）
  static const Color slatePrimary = Color(0xFF64748B);
  static const Color slateSecondary = Color(0xFF94A3B8);

  // 背景・サーフェス・境界線カラー
  static const Color surfaceBg = Color(0xFFF1F5F9);
  static const Color subSurfaceBg = Color(0xFFF8FAFC);
  static const Color cardBg = Colors.white;
  static const Color disabledBg = Color(0xFFEAEFF5);
  static const Color controlIdleBg = Color(0xFFE2E8F0); // borderLight と同値（非活性コントロール面用）
  static const Color borderLight = Color(0xFFE2E8F0); // controlIdleBg と同値（標準境界線用）
  static const Color borderMedium = Color(0xFFCBD5E1);

  // 集計・サマリー表示系（全エリア横断の統計カード・合計欄共通）
  static const Color summaryBg = Color(0xFFEEF2FF);
  static const Color summaryBorder = Color(0xFFC7D2FE);
  static const Color summaryText = Color(0xFF312E81);

  // 配布モード（左→右展開）：［左：中 → 中央：深 → 右：浅］
  static const List<Color> controlActiveBgGradient = [
    Color(0xFF93C5FD),
    Color(0xFFC4B5FD),
    Color(0xFFA5F3FC),
  ];

  static const List<Color> controlActiveBorderGradient = [
    Color(0xFF1D4ED8),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
  ];

  // 入場受付モード（右→左展開の鏡像）：［左：浅 → 中央：深 → 右：中］
  static const List<Color> controlCheckInBgGradient = [
    Color(0xFFCCFBF1),
    Color(0xFF7DD3FC),
    Color(0xFF6EE7B7),
  ];

  static const List<Color> controlCheckInBorderGradient = [
    Color(0xFF14B8A6),
    Color(0xFF0284C7),
    Color(0xFF0D9488),
  ];

  // 座席変更モード（右→左展開の鏡像）：［左：浅（明黄） → 中央：深（柿橙） → 右：中（琥珀）］
  static const List<Color> controlSeatChangeBgGradient = [
    Color(0xFFFEF08A),
    Color(0xFFFDBA74),
    Color(0xFFFCD34D),
  ];

  static const List<Color> controlSeatChangeBorderGradient = [
    Color(0xFFF59E0B),
    Color(0xFFEA580C),
    Color(0xFFD97706),
  ];

  // アラート・取消モード識別カラー
  static const Color alertBg = Color(0xFFFEF2F2);
  static const Color alertBorder = Color(0xFFF87171);
  static const Color alertText = Color(0xFF991B1B);
  static const Color cancelModeLight = Color(0xFFFEE2E2);
  static const Color cancelModeBorder = Color(0xFFDAADAD);

  // 配慮事項・注意事項（「！」バッジ＆ロス注意表示共通・アンバー系）
  static const Color cautionBg = Color(0xFFFFFBEB);
  static const Color cautionBorder = Color(0xFFFBBF24);
  static const Color cautionAccent = Color(0xFFD97706); // seatChangeMode と同値（注意アイコン強調用）
  static const Color cautionText = Color(0xFF92400E);

  // 業務モード単色トークン
  static const Color checkInMode = Color(0xFF0D9488);
  static const Color checkInModeLight = Color(0xFFCCFBF1);
  static const Color checkInModeBorder = Color(0xFF99D2CD);

  static const Color seatChangeMode = Color(0xFFD97706); // cautionAccent と同値（席替モード用）
  static const Color seatChangeModeLight = Color(0xFFFEF3C7);
  static const Color seatChangeModeBorder = Color(0xFFEDBE87);

  // エリア（座席ランク）識別カラー
  static const Color zoneVvip = Color(0xFF6B2D5C);
  static const Color zoneVip = Color(0xFF3730A3);
  static const Color zoneGeneral = Color(0xFF475569);

  /// ゾーンキーに応じたテーマカラーを取得
  static Color getZoneColor(String zone) =>
      MembershipTier.fromZoneKey(zone).themeColor;
}

/// 会員ランクに対応するテーマカラー拡張（ui -> domain 単方向依存）
extension MembershipTierColorX on MembershipTier {
  Color get themeColor => switch (this) {
    MembershipTier.vvip => AppColors.zoneVvip,
    MembershipTier.vip => AppColors.zoneVip,
    MembershipTier.general => AppColors.zoneGeneral,
  };
}