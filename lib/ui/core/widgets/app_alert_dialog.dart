import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// アプリ共通の確認・通知ダイアログユーティリティ（テキスト塊中央配置＋行頭左揃え標準）
abstract final class AppAlertDialog {
  static const double _dialogRadius = 16.0;
  static const double _dialogMaxWidth = 380.0;
  static const double _buttonHeight = 42.0;
  static const double _buttonGap = 10.0;
  static const double _komeMarkSize = 11.5;

  static const TextStyle _bodyTextStyle = TextStyle(
    fontSize: AppStyles.fontBody,
    fontWeight: FontWeight.w400,
    height: 1.55,
    leadingDistribution: TextLeadingDistribution.even,
    color: AppColors.slatePrimary,
  );

  /// 確認ダイアログを表示（複数行でも行頭が美しく揃う左揃え＋ブロック中央配置）
  static Future<bool> showConfirm(
    BuildContext context, {
    required String title,
    required String message,
    String? footnote,
    TextAlign messageAlign = TextAlign.left,
    String cancelLabel = 'キャンセル',
    String confirmLabel = '削除する',
    Color confirmColor = AppColors.alertText,
  }) async {
    final Color badgeBgColor = _resolveIconBadgeBg(confirmColor);

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final Widget cancelButton = OutlinedButton(
          onPressed: () => Navigator.pop(ctx, false),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primaryDark,
            side: const BorderSide(color: AppColors.borderLight),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            cancelLabel,
            style: const TextStyle(
              fontSize: AppStyles.fontBody,
              fontWeight: FontWeight.w600,
            ),
          ),
        );

        final Widget confirmButton = FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
            backgroundColor: confirmColor,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            confirmLabel,
            style: const TextStyle(
              fontSize: AppStyles.fontBody,
              fontWeight: FontWeight.w700,
            ),
          ),
        );

        return _buildDialogShell(
          badgeBgColor: badgeBgColor,
          badgeIcon: Icons.help_outline_rounded,
          badgeIconColor: confirmColor,
          title: title,
          message: message,
          footnote: footnote,
          messageAlign: messageAlign,
          buttons: [cancelButton, confirmButton],
          isSingleButton: false,
        );
      },
    );
    return confirmed ?? false;
  }

  /// 上限到達・在庫切れなどの端正な通知モーダルダイアログを表示
  static Future<void> showNotice(
    BuildContext context, {
    required String title,
    required String message,
    String? footnote,
    TextAlign messageAlign = TextAlign.left,
    String closeLabel = '確認',
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final Widget closeButton = ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryDark,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            closeLabel,
            style: const TextStyle(
              fontSize: AppStyles.fontBody,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        );

        return _buildDialogShell(
          badgeBgColor: AppColors.alertBg,
          badgeIcon: Icons.info_outline_rounded,
          badgeIconColor: AppColors.alertText,
          title: title,
          message: message,
          footnote: footnote,
          messageAlign: messageAlign,
          buttons: [closeButton],
          isSingleButton: true,
        );
      },
    );
  }

  static Widget _buildDialogShell({
    required Color badgeBgColor,
    required IconData badgeIcon,
    required Color badgeIconColor,
    required String title,
    required String message,
    String? footnote,
    required TextAlign messageAlign,
    required List<Widget> buttons,
    required bool isSingleButton,
  }) {
    return Dialog(
      backgroundColor: AppColors.cardBg,
      surfaceTintColor: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(_dialogRadius),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _dialogMaxWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeBgColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(badgeIcon, color: badgeIconColor, size: 24),
              ),
              const SizedBox(height: 14),
              Text(
                title,
                textAlign: TextAlign.center,
                style: AppStyles.sectionTitle,
              ),
              const SizedBox(height: 10),
              _buildCenteredTextBlock(
                message: message,
                footnote: footnote,
                messageAlign: messageAlign,
              ),
              const SizedBox(height: 22),
              _buildAdaptiveButtonBar(
                buttons: buttons,
                isSingle: isSingleButton,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 固定アクセント色は対応するソリッド薄背景へ解決し、動的ランク色のみ白地ブレンドを適用
  static Color _resolveIconBadgeBg(Color confirmColor) {
    if (confirmColor == AppColors.alertText ||
        confirmColor == AppColors.alertBorder) {
      return AppColors.alertBg;
    }
    if (confirmColor == AppColors.accentBlue) return AppColors.accentBlueLight;
    if (confirmColor == AppColors.checkInMode) {
      return AppColors.checkInModeLight;
    }
    if (confirmColor == AppColors.cautionText ||
        confirmColor == AppColors.cautionAccent) {
      return AppColors.cautionBg;
    }
    return Color.alphaBlend(
      confirmColor.withValues(alpha: 0.12),
      AppColors.cardBg,
    );
  }

  /// 本文と「※」注記を同サイズ・行頭左揃えで一体中央配置（米印は欧文ベースライン落ちを防ぐ幾何中央描画）
  static Widget _buildCenteredTextBlock({
    required String message,
    String? footnote,
    required TextAlign messageAlign,
  }) {
    if (footnote == null || footnote.isEmpty) {
      return Center(
        child: Text(message, textAlign: messageAlign, style: _bodyTextStyle),
      );
    }

    return Center(
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message, textAlign: messageAlign, style: _bodyTextStyle),
            const SizedBox(height: 8),
            Text.rich(
              TextSpan(
                style: _bodyTextStyle,
                children: [
                  WidgetSpan(
                    alignment: PlaceholderAlignment.middle,
                    child: Transform.translate(
                      offset: const Offset(0, -0.5),
                      child: const Padding(
                        padding: EdgeInsets.only(right: 5),
                        child: CustomPaint(
                          size: Size(_komeMarkSize, _komeMarkSize),
                          painter: _KomeMarkPainter(
                            color: AppColors.slatePrimary,
                          ),
                        ),
                      ),
                    ),
                  ),
                  TextSpan(text: footnote),
                ],
              ),
              textAlign: messageAlign,
            ),
          ],
        ),
      ),
    );
  }

  static Widget _buildAdaptiveButtonBar({
    required List<Widget> buttons,
    required bool isSingle,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth <= _dialogMaxWidth) {
          if (isSingle) {
            return SizedBox(
              width: double.infinity,
              height: _buttonHeight,
              child: buttons.first,
            );
          }
          return Row(
            children: [
              for (int i = 0; i < buttons.length; i++) ...[
                if (i > 0) const SizedBox(width: _buttonGap),
                Expanded(
                  child: SizedBox(height: _buttonHeight, child: buttons[i]),
                ),
              ],
            ],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            for (int i = 0; i < buttons.length; i++) ...[
              if (i > 0) const SizedBox(width: _buttonGap),
              SizedBox(height: _buttonHeight, child: buttons[i]),
            ],
          ],
        );
      },
    );
  }
}

/// フォントフォールバックによるベースライン沈みを排除し、和文行中央へ正確に揃える幾何米印（※）
class _KomeMarkPainter extends CustomPainter {
  final Color color;

  const _KomeMarkPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;
    final double pad = w * 0.10;
    final Offset center = Offset(w / 2, h / 2);

    final Paint linePaint = Paint()
      ..color = color
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(pad, pad), Offset(w - pad, h - pad), linePaint);
    canvas.drawLine(Offset(w - pad, pad), Offset(pad, h - pad), linePaint);

    final Paint dotPaint = Paint()..color = color;
    final double dotOffset = w * 0.34;
    const double dotRadius = 1.05;

    canvas.drawCircle(center.translate(0, -dotOffset), dotRadius, dotPaint);
    canvas.drawCircle(center.translate(0, dotOffset), dotRadius, dotPaint);
    canvas.drawCircle(center.translate(-dotOffset, 0), dotRadius, dotPaint);
    canvas.drawCircle(center.translate(dotOffset, 0), dotRadius, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _KomeMarkPainter oldDelegate) =>
      oldDelegate.color != color;
}