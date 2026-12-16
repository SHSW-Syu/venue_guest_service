import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_arrangement.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

abstract final class AppStyles {
  // ============================================================
  // 全アプリ統一タイポグラフィ定数（iPad mini 326PPI 視認性最適化）
  // ============================================================
  /// Lv.1 ヒーロー氏名（24.0px）
  static const double fontHero = 24.0;

  /// Lv.2 画面・セクション・ダイアログ大見出し（18.0px）
  static const double fontTitle = 18.0;

  /// Lv.3 メイン本文・主要データ数値（15.0px）
  static const double fontBody = 15.0;

  /// Lv.4 ナビ切替・操作ボタン・座席番号（14.0px）
  static const double fontSub = 14.0;

  /// Lv.5 項目小見出し・カプセルバッジ・補足情報（13.0px）
  static const double fontCaption = 12.5;

  /// Lv.6 インライン極小角丸タグ（10.5px）
  static const double fontMicro = 10.5;

  // 個人プロフィール：各セクション白カード装飾
  static final BoxDecoration sectionCardDecoration = BoxDecoration(
    color: AppColors.cardBg,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: AppColors.borderLight),
  );

  // 表示アイテムカード装飾
  static final BoxDecoration displayItemDecoration = BoxDecoration(
    color: AppColors.cardBg,
    borderRadius: BorderRadius.circular(14),
    border: Border.all(color: AppColors.borderLight),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.12),
        blurRadius: 3,
        offset: const Offset(0, 1),
      ),
    ],
  );

  // セクション見出し・AppBar 共通スタイル（18.0px）
  static const TextStyle sectionTitle = TextStyle(
    fontSize: fontTitle,
    fontWeight: FontWeight.w700,
    color: AppColors.primaryDark,
  );

  // エリア見出しスタイル（18.0px・高ウェイト）
  static const TextStyle pageTitle = TextStyle(
    fontSize: fontTitle,
    fontWeight: FontWeight.w800,
    color: AppColors.primaryDark,
  );
}

/// 配慮事項カテゴリに対応するUIアイコン拡張（ui -> domain 単方向依存）
extension ArrangementCategoryIconX on ArrangementCategory {
  IconData get icon => switch (this) {
    ArrangementCategory.dietary => Icons.restaurant_menu_rounded,
    ArrangementCategory.transport => Icons.directions_car_outlined,
    ArrangementCategory.companion => Icons.people_outline_rounded,
    ArrangementCategory.other => Icons.bookmark_border_rounded,
  };
}