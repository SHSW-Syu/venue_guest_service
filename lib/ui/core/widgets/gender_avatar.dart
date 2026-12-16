import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

/// ゲスト性別表示用ベクターアイコン（エリアテーマカラー連動＆未登録時のソフト透過階層）
class GenderAvatar extends StatelessWidget {
  final CustomerGender gender;
  final double size;
  final Color? color;

  const GenderAvatar({
    super.key,
    required this.gender,
    this.size = 28,
    this.color,
  });

  static const double _knownAlpha = 0.88;
  static const double _unknownAlpha = 0.45;

  String get _assetPath => switch (gender) {
    CustomerGender.male => 'assets/icons/ic_gender_male.svg',
    CustomerGender.female => 'assets/icons/ic_gender_female.svg',
    CustomerGender.unknown => 'assets/icons/ic_gender_unknown.svg',
  };

  @override
  Widget build(BuildContext context) {
    final Color baseColor = color ?? AppColors.primaryDark;
    final Color effectiveColor = gender == CustomerGender.unknown
        ? baseColor.withValues(alpha: _unknownAlpha)
        : baseColor.withValues(alpha: _knownAlpha);

    return SvgPicture.asset(
      _assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
    );
  }
}