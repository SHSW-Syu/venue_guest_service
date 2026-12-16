import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

/// Web・デスクトッププレビュー用の iPad mini（8.3インチ・縦向き 744×1133）デバイスフレーム
/// iOS / Android（シミュレータ・実機）起動時は自動的にフレームを省略しネイティブ全画面で描画する
class IPadDeviceFrame extends StatelessWidget {
  final Widget child;

  const IPadDeviceFrame({super.key, required this.child});

  static const double _ipadMiniWidth = 744.0;
  static const double _ipadMiniHeight = 1133.0;

  /// Web およびデスクトップウィンドウ実行時のみ仮想ベゼルを表示
  static bool get _shouldShowDeviceFrame {
    if (kIsWeb) return true;
    return defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.android;
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShowDeviceFrame) {
      return child;
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceBg,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: FittedBox(
              fit: BoxFit.contain,
              child: Container(
                padding: const EdgeInsets.all(16.0),
                decoration: BoxDecoration(
                  color: AppColors.primaryDark,
                  borderRadius: BorderRadius.circular(36.0),
                  border: Border.all(
                    color: AppColors.slatePrimary,
                    width: 2.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.32),
                      blurRadius: 48,
                      spreadRadius: 2,
                      offset: const Offset(0, 20),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22.0),
                  child: SizedBox(
                    width: _ipadMiniWidth,
                    height: _ipadMiniHeight,
                    child: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        size: const Size(_ipadMiniWidth, _ipadMiniHeight),
                        padding: EdgeInsets.zero,
                      ),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}