import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

import 'app_alert_dialog.dart';

/// アプリ全画面の確認・通知ダイアログ文言および時刻整形を一元管理するプロンプト集
abstract final class AppAlertPrompts {
  static const int _notePreviewMaxLength = 13;

  /// DB保存用の日時文字列（YYYY/MM/DD HH:mm 等）から表示用の時刻（HH:mm）のみを抽出
  static String extractTimeHm(String? rawTimestamp) {
    final String trimmed = rawTimestamp?.trim() ?? '';
    if (trimmed.isEmpty) return '';
    final int spaceIdx = trimmed.lastIndexOf(' ');
    return spaceIdx != -1 ? trimmed.substring(spaceIdx + 1) : trimmed;
  }

  /// デモデータ初期化の確認（メイン画面右上）
  static Future<bool> confirmResetDemoData(BuildContext context) {
    return AppAlertDialog.showConfirm(
      context,
      title: 'デモデータの初期化',
      message:
          '配布履歴・在庫数・入場受付・\n'
          '座席変更・メモを初期状態に戻しますか？',
      confirmLabel: '初期化する',
      confirmColor: AppColors.alertText,
    );
  }

  /// サービス配布記録の取消確認（メイン画面は座席・氏名あり、詳細画面は省略）
  static Future<bool> confirmRevokeService(
    BuildContext context, {
    String? seatLabel,
    String? customerName,
    required String serviceLabel,
    required String rawTimestamp,
    required bool isOverride,
  }) {
    final String timeHm = extractTimeHm(rawTimestamp);
    final String overrideTag = isOverride ? '・特例' : '';
    final String prefix = (seatLabel != null && customerName != null)
        ? '座席 $seatLabel（$customerName 様）の\n'
        : '';

    return AppAlertDialog.showConfirm(
      context,
      title: '配布記録の取消確認',
      message:
          '$prefix'
          '$serviceLabel配布記録（$timeHm$overrideTag）を\n'
          '1 件取り消しますか？',
      confirmLabel: '取り消す',
      confirmColor: AppColors.alertText,
    );
  }

  /// 入場受付の取消確認（メイン画面は座席・氏名あり、詳細画面は省略）
  static Future<bool> confirmCancelCheckIn(
    BuildContext context, {
    String? seatLabel,
    String? customerName,
    required String? rawCheckInTime,
  }) {
    final String timeHm = extractTimeHm(rawCheckInTime);
    final String timeClause = timeHm.isNotEmpty ? '（$timeHm）' : '';
    final String prefix = (seatLabel != null && customerName != null)
        ? '座席 $seatLabel（$customerName 様）の\n'
        : '';

    return AppAlertDialog.showConfirm(
      context,
      title: '入場受付の取消確認',
      message:
          '$prefix'
          '入場受付$timeClauseを\n'
          '取り消しますか？',
      confirmLabel: '取り消す',
      confirmColor: AppColors.alertText,
    );
  }

  /// 特別要望・フィードバック記録の削除確認（詳細画面）
  static Future<bool> confirmDeleteNote(
    BuildContext context, {
    required String sectionLabel,
    required String content,
  }) {
    final String clean = content.replaceAll('\n', ' ').trim();
    final String preview = clean.length > _notePreviewMaxLength
        ? '${clean.substring(0, _notePreviewMaxLength)}…'
        : clean;

    return AppAlertDialog.showConfirm(
      context,
      title: '$sectionLabelの削除確認',
      message:
          '対象「$preview」\n'
          'この$sectionLabelを削除しますか？',
      confirmLabel: '削除する',
      confirmColor: AppColors.alertText,
    );
  }

  /// 入力中の特別要望・フィードバック編集内容の破棄確認（詳細画面）
  static Future<bool> confirmDiscardNoteEdit(
    BuildContext context, {
    required String sectionLabel,
  }) {
    return AppAlertDialog.showConfirm(
      context,
      title: '編集内容の破棄確認',
      message:
          '入力中の$sectionLabelは\n'
          'まだ保存されていません。\n'
          '編集内容を破棄しますか？',
      confirmLabel: '破棄する',
      confirmColor: AppColors.alertText,
    );
  }

  /// 在庫調整ダイアログの未確定変更の破棄確認
  static Future<bool> confirmDiscardInventoryChanges(BuildContext context) {
    return AppAlertDialog.showConfirm(
      context,
      title: '変更内容の破棄確認',
      message:
          '調整中のロス数・特例配布は\n'
          'まだ確定されていません。\n'
          '変更内容を破棄しますか？',
      confirmLabel: '破棄する',
      confirmColor: AppColors.alertText,
    );
  }

  /// 座席変更（入替）の確認（メイン画面）
  static Future<bool> confirmSeatSwap(
    BuildContext context, {
    required String sourceZoneLabel,
    required String sourceSeatLabel,
    required String sourceCustomerName,
    required String targetZoneLabel,
    required String targetSeatLabel,
    required String targetCustomerName,
    required bool isCrossZone,
  }) {
    final String firstLine = isCrossZone
        ? '$sourceZoneLabel $sourceSeatLabel（$sourceCustomerName 様）と'
        : '座席 $sourceSeatLabel（$sourceCustomerName 様）と';
    final String secondLine = isCrossZone
        ? '$targetZoneLabel $targetSeatLabel（$targetCustomerName 様）の'
        : '座席 $targetSeatLabel（$targetCustomerName 様）の';

    return AppAlertDialog.showConfirm(
      context,
      title: '座席変更の確認',
      message: '$firstLine\n$secondLine\n座席を入れ替えますか？',
      footnote: isCrossZone ? 'エリアを跨ぐ座席変更となります。' : null,
      confirmLabel: '変更する',
      confirmColor: AppColors.seatChangeMode,
    );
  }

  /// 詳細画面からの特例配布確認（対象外エリアまたは上限到達時）
  static Future<bool> confirmOverrideDistribution(
    BuildContext context, {
    required bool isZoneAllowed,
    required String zoneLabel,
    required String serviceLabel,
    required int maxLimit,
    required Color confirmColor,
  }) {
    final String reason = !isZoneAllowed
        ? '$serviceLabelは$zoneLabelの\n対象外サービスです。'
        : '既に$serviceLabelの\n配布上限（$maxLimit 点）まで配布済みです。';

    return AppAlertDialog.showConfirm(
      context,
      title: !isZoneAllowed ? '対象外サービスの特例配布' : '上限超過の特例配布',
      message: '$reason\n特例配布として 1 点追加しますか？',
      confirmLabel: '特例配布する',
      confirmColor: confirmColor,
    );
  }

  /// 在庫調整ダイアログ内での上限未達座席への通常配布確認
  static Future<bool> confirmNormalDistributionFromDialog(
    BuildContext context, {
    required String seatLabel,
    required String customerName,
    required int maxPerGuest,
  }) {
    return AppAlertDialog.showConfirm(
      context,
      title: '通常配布の確認',
      message:
          '座席 $seatLabel（$customerName 様）は\n'
          '配布上限（$maxPerGuest 点）に達していません。\n'
          '通常配布として 1 点計上しますか？',
      confirmLabel: '通常配布する',
      confirmColor: AppColors.accentBlue,
    );
  }

  /// メイン画面での配布上限到達通知
  static Future<void> showLimitReachedNotice(
    BuildContext context, {
    required String seatLabel,
    required String serviceLabel,
    required int maxLimit,
  }) {
    return AppAlertDialog.showNotice(
      context,
      title: '配布上限の確認',
      message:
          '座席 $seatLabel には既に$serviceLabelを\n'
          '配布上限（$maxLimit 点）まで配布済みです。',
      footnote:
          '特例配布は在庫カードまたは\n'
          '詳細画面から行えます。',
    );
  }

  /// 在庫残数ゼロ通知
  static Future<void> showOutOfStockNotice(
    BuildContext context, {
    required String serviceLabel,
  }) {
    return AppAlertDialog.showNotice(
      context,
      title: '在庫不足のお知らせ',
      message: '$serviceLabelの在庫残数が 0 のため\nこれ以上配布できません。',
    );
  }

  /// 在庫調整ダイアログでの特例追加上限通知
  static Future<void> showPreviewStockLimitNotice(BuildContext context) {
    return AppAlertDialog.showNotice(
      context,
      title: '在庫残数の上限',
      message: '確定後の在庫残数が 0 点となるため、\nこれ以上の特例配布は追加できません。',
    );
  }

  /// 在庫調整ダイアログでのロス直接入力上限超過通知
  static Future<void> showLossLimitNotice(
    BuildContext context, {
    required int maxAllowableLoss,
  }) {
    return AppAlertDialog.showNotice(
      context,
      title: 'ロス計上数の上限',
      message:
          '配布済み・選択中の特例分を除く\n'
          '計上上限（$maxAllowableLoss 点）を超える\n'
          'ロス数は設定できません。',
    );
  }

  /// 在庫調整ダイアログでの未確定分込み残数不足通知
  static Future<void> showPreviewOutOfStockNotice(BuildContext context) {
    return AppAlertDialog.showNotice(
      context,
      title: '在庫不足のお知らせ',
      message: '未確定の変更分を含めると\n利用可能な在庫残数がありません。',
    );
  }

  /// 在庫調整ダイアログでのロス減少未確定通知
  static Future<void> showUncommittedLossNotice(BuildContext context) {
    return AppAlertDialog.showNotice(
      context,
      title: '在庫変更の未確定',
      message:
          'ロス数の減少分はまだ確定されていません。\n'
          '先に下部のボタンで確定してください。',
    );
  }
}