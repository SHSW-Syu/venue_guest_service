import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';

import 'overview_stock_card.dart';
import 'overview_zone_switcher.dart';

/// 画面上部の在庫サマリーカード群およびエリア切替スイッチャーを統括するボード
class OverviewBoard extends StatelessWidget {
  final Map<String, Map<String, dynamic>> inventory;
  final String selectedZone;
  final ValueChanged<String> onZoneChanged;
  final bool Function(String serviceKey) isServiceAllowed;
  final String? activeServiceKey;
  final bool isDistributingMode;
  final bool isCancelingMode;
  final bool isOtherActionMode;
  final ValueChanged<String>? onOpenServiceAdjust;

  const OverviewBoard({
    super.key,
    required this.inventory,
    required this.selectedZone,
    required this.onZoneChanged,
    required this.isServiceAllowed,
    this.activeServiceKey,
    this.isDistributingMode = false,
    this.isCancelingMode = false,
    this.isOtherActionMode = false,
    this.onOpenServiceAdjust,
  });

  static const double _boardHorizontalPadding = 24.0;
  static const double _cardGap = 14.0;
  static const double _switcherGap = 22.0;

  bool get _isServiceActionMode =>
      (isDistributingMode || isCancelingMode) && activeServiceKey != null;

  bool _isCardTriggerable(String serviceKey) {
    if (onOpenServiceAdjust == null) return false;
    if (isCancelingMode || isOtherActionMode) return false;
    if (isDistributingMode) {
      return activeServiceKey == serviceKey;
    }
    return true;
  }

  bool _isActiveModeTarget(String serviceKey) =>
      _isServiceActionMode && activeServiceKey == serviceKey;

  IconData _getServiceIcon(String key) => switch (key) {
    'Champagne' => Icons.wine_bar_outlined,
    'Snack' => Icons.local_cafe_outlined,
    'Gift' => Icons.card_giftcard_outlined,
    _ => Icons.analytics_outlined,
  };

  @override
  Widget build(BuildContext context) {
    int sumTotal = 0;
    int sumDistributed = 0;
    int sumOverride = 0;
    int sumLoss = 0;
    int sumRemaining = 0;

    for (final item in inventory.values) {
      sumTotal += item['total'] as int;
      sumDistributed += item['distributed'] as int;
      sumOverride += (item['override'] as int?) ?? 0;
      sumLoss += (item['loss'] as int?) ?? 0;
      sumRemaining += item['remaining'] as int;
    }

    final entries = inventory.entries.toList();
    final int cardCount = entries.length + 1;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final double totalCardsWidth =
        screenWidth -
        (_boardHorizontalPadding * 2) -
        _switcherGap -
        OverviewZoneSwitcher.switcherWidth -
        (_cardGap * (cardCount - 1));
    final double singleCardInnerWidth =
        (totalCardsWidth / cardCount) -
        (OverviewStockCard.horizontalPadding * 2) -
        (OverviewStockCard.borderWidth * 2);

    final Color? activeModeColor = !_isServiceActionMode
        ? null
        : (isCancelingMode ? AppColors.alertText : AppColors.accentBlue);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        _boardHorizontalPadding,
        0,
        _boardHorizontalPadding,
        12,
      ),
      decoration: const BoxDecoration(
        color: AppColors.cardBg,
        border: Border(bottom: BorderSide(color: AppColors.borderLight)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < entries.length; i++) ...[
                    Expanded(
                      child: OverviewStockCard(
                        cardInnerWidth: singleCardInnerWidth,
                        icon: _getServiceIcon(entries[i].key),
                        title: entries[i].value['label'] as String,
                        total: entries[i].value['total'] as int,
                        distributed: entries[i].value['distributed'] as int,
                        overrideCount:
                            (entries[i].value['override'] as int?) ?? 0,
                        lossCount: (entries[i].value['loss'] as int?) ?? 0,
                        remaining: entries[i].value['remaining'] as int,
                        isLocked: !isServiceAllowed(entries[i].key),
                        isTriggerable: _isCardTriggerable(entries[i].key),
                        isActiveModeTarget:
                            _isActiveModeTarget(entries[i].key),
                        activeModeColor: activeModeColor,
                        onTap: _isCardTriggerable(entries[i].key)
                            ? () => onOpenServiceAdjust!(entries[i].key)
                            : null,
                      ),
                    ),
                    const SizedBox(width: _cardGap),
                  ],
                  Expanded(
                    child: OverviewStockCard(
                      cardInnerWidth: singleCardInnerWidth,
                      isSummary: true,
                      icon: Icons.analytics_outlined,
                      title: '総計',
                      total: sumTotal,
                      distributed: sumDistributed,
                      overrideCount: sumOverride,
                      lossCount: sumLoss,
                      remaining: sumRemaining,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: _switcherGap),
            OverviewZoneSwitcher(
              selectedZone: selectedZone,
              onZoneChanged: onZoneChanged,
            ),
          ],
        ),
      ),
    );
  }
}