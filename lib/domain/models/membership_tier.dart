/// 会員ランク・座席エリア・提供サービス権限を1対1で統合管理する単一データソース
enum MembershipTier {
  vvip(
    zoneKey: 'VVIP',
    idPrefix: 'RYL',
    memberLabel: 'ロイヤル会員',
    seatZoneLabel: '特別貴賓席',
    allowedServices: {'Champagne', 'Snack', 'Gift'},
  ),
  vip(
    zoneKey: 'VIP',
    idPrefix: 'PRM',
    memberLabel: 'プレミアム会員',
    seatZoneLabel: '優待来賓席',
    allowedServices: {'Snack', 'Gift'},
  ),
  general(
    zoneKey: 'General',
    idPrefix: 'STD',
    memberLabel: 'スタンダード会員',
    seatZoneLabel: '一般招待席',
    allowedServices: {'Gift'},
  );

  final String zoneKey;
  final String idPrefix;
  final String memberLabel;
  final String seatZoneLabel;
  final Set<String> allowedServices;

  const MembershipTier({
    required this.zoneKey,
    required this.idPrefix,
    required this.memberLabel,
    required this.seatZoneLabel,
    required this.allowedServices,
  });

  bool isServiceAllowed(String serviceKey) =>
      allowedServices.contains(serviceKey);

  String formatSeatLabel(String shortSeatNum) => '$seatZoneLabel $shortSeatNum';

  static MembershipTier fromZoneKey(String zoneKey) {
    return switch (zoneKey.trim().toUpperCase()) {
      'VVIP' => MembershipTier.vvip,
      'VIP' => MembershipTier.vip,
      _ => MembershipTier.general,
    };
  }

  static MembershipTier fromSeatId(String seatId) {
    final String prefix = seatId.split('-').first;
    return fromZoneKey(prefix);
  }

  static MembershipTier fromAnyLabel(String rawLabel) {
    final String trimmed = rawLabel.trim();
    final String upper = trimmed.toUpperCase();

    if (upper.contains('VVIP') ||
        upper.contains('ROYAL') ||
        trimmed.contains('ロイヤル') ||
        trimmed.contains('特別貴賓') ||
        trimmed.contains('ダイヤモンド')) {
      return MembershipTier.vvip;
    }

    if (upper.contains('VIP') ||
        upper.contains('PREMIUM') ||
        trimmed.contains('プレミアム') ||
        trimmed.contains('優待来賓') ||
        trimmed.contains('プラチナ') ||
        trimmed.contains('ゴールド')) {
      return MembershipTier.vip;
    }

    return MembershipTier.general;
  }
}
