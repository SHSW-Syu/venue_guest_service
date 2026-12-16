import 'package:venue_guest_service/data/services/seed_venue_data.dart';
import 'package:venue_guest_service/data/services/venue_data_source.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';

/// サービス配布試行時の結果ステータス
enum DistributeResult { success, limitReached, zoneNotAllowed, outOfStock }

/// サービス在庫数・上限ルール・エリア権限のインメモリ台帳管理
class VenueInventoryLedger {
  static const Map<String, int> defaultMaxLimits = {
    'Champagne': 3,
    'Snack': 2,
    'Gift': 1,
  };

  final Map<String, Map<String, dynamic>> items =
      SeedVenueData.createInitialInventory();

  final Map<String, int> _serviceMaxLimits = Map<String, int>.of(
    defaultMaxLimits,
  );

  final Map<String, Set<String>> _zoneAllowedServices = {
    for (final tier in MembershipTier.values)
      tier.zoneKey: Set<String>.of(tier.allowedServices),
  };

  void applySnapshot(VenueSnapshot snapshot) {
    items.clear();
    for (final entry in snapshot.inventory.entries) {
      final Map<String, dynamic> copied = Map<String, dynamic>.of(entry.value);
      copied.putIfAbsent('override', () => 0);
      copied.putIfAbsent('loss', () => 0);
      items[entry.key] = copied;
    }

    _serviceMaxLimits
      ..clear()
      ..addAll(snapshot.serviceMaxLimits);

    _zoneAllowedServices.clear();
    for (final entry in snapshot.zoneAllowedServices.entries) {
      _zoneAllowedServices[entry.key] = Set<String>.of(entry.value);
    }
  }

  bool isServiceAllowedInZone(String serviceKey, String zone) {
    final Set<String>? allowed = _zoneAllowedServices[zone];
    if (allowed != null) {
      return allowed.contains(serviceKey);
    }
    return MembershipTier.fromZoneKey(zone).isServiceAllowed(serviceKey);
  }

  int getServiceLimit(String serviceKey) {
    return _serviceMaxLimits[serviceKey] ?? defaultMaxLimits[serviceKey] ?? 1;
  }

  String getServiceLabel(String serviceKey) {
    return (items[serviceKey]?['label'] as String?) ?? serviceKey;
  }

  bool hasDistributedStock(String serviceKey) {
    final Map<String, dynamic>? inv = items[serviceKey];
    return inv != null && (inv['distributed'] as int) > 0;
  }

  DistributeResult? validateNormalEligibility({
    required CustomerProfile customer,
    required String seatZone,
    required String serviceKey,
  }) {
    if (!isServiceAllowedInZone(serviceKey, seatZone)) {
      return DistributeResult.zoneNotAllowed;
    }
    final int currentCount = customer.serviceLogs
        .where((e) => e.serviceKey == serviceKey)
        .length;
    if (currentCount >= getServiceLimit(serviceKey)) {
      return DistributeResult.limitReached;
    }
    return null;
  }

  bool tryConsumeStock({
    required String serviceKey,
    required bool isOverride,
  }) {
    final Map<String, dynamic>? item = items[serviceKey];
    if (item == null || (item['remaining'] as int) <= 0) {
      return false;
    }
    item['distributed'] = (item['distributed'] as int) + 1;
    if (isOverride) {
      item['override'] = ((item['override'] as int?) ?? 0) + 1;
    }
    item['remaining'] = (item['remaining'] as int) - 1;
    return true;
  }

  bool tryAdjustLoss(String serviceKey, int delta) {
    if (delta == 0) return false;
    final Map<String, dynamic>? item = items[serviceKey];
    if (item == null) return false;

    final int currentLoss = (item['loss'] as int?) ?? 0;
    final int currentRem = item['remaining'] as int;
    if (delta > 0 && currentRem < delta) return false;
    if (delta < 0 && currentLoss < -delta) return false;

    item['loss'] = currentLoss + delta;
    item['remaining'] = currentRem - delta;
    return true;
  }

  void restoreRevokedStock(ServiceRecord removed) {
    final Map<String, dynamic>? inv = items[removed.serviceKey];
    if (inv == null) return;

    final int total = inv['total'] as int;
    final int currentLoss = (inv['loss'] as int?) ?? 0;
    final int currentDist = inv['distributed'] as int;
    final int currentRem = inv['remaining'] as int;

    inv['distributed'] = (currentDist - 1).clamp(0, total);
    if (removed.isOverride) {
      final int currentOverride = (inv['override'] as int?) ?? 0;
      inv['override'] = (currentOverride - 1).clamp(0, total);
    }
    inv['remaining'] = (currentRem + 1).clamp(0, total - currentLoss);
  }
}