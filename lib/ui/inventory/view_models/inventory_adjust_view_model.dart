import 'package:flutter/foundation.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';

/// 在庫調整・特例配布モーダル専用のUI状態および一括確定ViewModel
class InventoryAdjustViewModel extends ChangeNotifier {
  final VenueRepository repository;
  final String serviceKey;

  String filterZone;
  int _stagedLossDelta = 0;
  final Map<String, int> _stagedOverrides = {};
  final Map<String, int> _lastDisplayCounts = {};

  InventoryAdjustViewModel({
    required this.repository,
    required this.serviceKey,
    required String initialZone,
  }) : filterZone = initialZone;

  Map<String, dynamic> get serviceInventory =>
      repository.inventory[serviceKey] ?? const <String, dynamic>{};

  String get serviceLabel => repository.getServiceLabel(serviceKey);

  int get maxPerGuest => repository.getServiceLimit(serviceKey);

  int get totalStock => (serviceInventory['total'] as int?) ?? 0;

  int get baseDistributedCount =>
      (serviceInventory['distributed'] as int?) ?? 0;

  int get baseOverrideCount => (serviceInventory['override'] as int?) ?? 0;

  int get baseLossCount => (serviceInventory['loss'] as int?) ?? 0;

  int get baseRemainingStock => (serviceInventory['remaining'] as int?) ?? 0;

  int get stagedLossDelta => _stagedLossDelta;

  int get totalStagedOverrides =>
      _stagedOverrides.values.fold(0, (sum, count) => sum + count);

  bool get hasLossChange => _stagedLossDelta != 0;

  bool get hasStagedOverrides => _stagedOverrides.isNotEmpty;

  bool get hasPendingChanges => hasLossChange || hasStagedOverrides;

  int get previewDistributedCount =>
      baseDistributedCount + totalStagedOverrides;

  int get previewOverrideCount => baseOverrideCount + totalStagedOverrides;

  int get previewLossCount => baseLossCount + _stagedLossDelta;

  int get previewRemainingStock =>
      baseRemainingStock - _stagedLossDelta - totalStagedOverrides;

  int stagedCountOf(String seatId) => _stagedOverrides[seatId] ?? 0;

  int lastDisplayCountOf(String seatId) => _lastDisplayCounts[seatId] ?? 1;

  bool isZoneAllowed(String zoneCode) =>
      repository.isServiceAllowedInZone(serviceKey, zoneCode);

  List<VenueSeat> seatsForZone(String zoneCode) => [
    for (final seat in repository.seats)
      if (seat.zoneCode == zoneCode) seat,
  ];

  CustomerProfile getCustomer(String seatId) => repository.getCustomer(seatId);

  int countGuestService(CustomerProfile guest) {
    int count = 0;
    for (final log in guest.serviceLogs) {
      if (log.serviceKey == serviceKey) count++;
    }
    return count;
  }

  void selectZone(String zone) {
    if (filterZone == zone) return;
    filterZone = zone;
    notifyListeners();
  }

  void stageLossDelta(int delta) {
    if (delta == 0) return;
    final int nextDelta = (_stagedLossDelta + delta).clamp(
      -baseLossCount,
      baseRemainingStock - totalStagedOverrides,
    );
    if (nextDelta == _stagedLossDelta) return;
    _stagedLossDelta = nextDelta;
    notifyListeners();
  }

  /// 確定後の残数上限を超過する場合は false を返し、呼び出し側で通知ダイアログを表示する
  bool tryStepSeat(String seatId, int delta) {
    final int current = _stagedOverrides[seatId] ?? 0;
    final int next = current + delta;
    if (next < 0) return true;
    if (delta > 0 && previewRemainingStock <= 0) return false;

    if (next == 0) {
      _lastDisplayCounts[seatId] = current > 0 ? current : 1;
      _stagedOverrides.remove(seatId);
    } else {
      _stagedOverrides[seatId] = next;
      _lastDisplayCounts[seatId] = next;
    }
    notifyListeners();
    return true;
  }

  void distributeNormal(String seatId) {
    repository.distributeSpecificService(seatId, serviceKey);
  }

  void commitChanges() {
    if (!hasPendingChanges) return;
    final int lossDeltaToCommit = _stagedLossDelta;
    final List<MapEntry<String, int>> overrideEntries = _stagedOverrides.entries
        .toList(growable: false);

    _stagedLossDelta = 0;
    _stagedOverrides.clear();

    if (lossDeltaToCommit != 0) {
      repository.adjustServiceLoss(serviceKey, lossDeltaToCommit);
    }
    for (final entry in overrideEntries) {
      for (int i = 0; i < entry.value; i++) {
        repository.distributeOverrideService(entry.key, serviceKey);
      }
    }
    notifyListeners();
  }

  void clearAll() {
    if (!hasPendingChanges) return;
    for (final entry in _stagedOverrides.entries) {
      _lastDisplayCounts[entry.key] = entry.value;
    }
    _stagedOverrides.clear();
    _stagedLossDelta = 0;
    notifyListeners();
  }

  String buildConfirmLabel() {
    if (!hasPendingChanges) {
      return 'ロス数を調整するか、特例配布の対象者を選択してください';
    }
    if (hasLossChange && !hasStagedOverrides) {
      return 'ロス数の変更を確定';
    }

    final int totalItems = totalStagedOverrides;
    final String overridePart;
    if (_stagedOverrides.length == 1) {
      final String seatId = _stagedOverrides.keys.first;
      final CustomerProfile guest = getCustomer(seatId);
      final VenueSeat? seat = repository.seats
          .where((s) => s.seatId == seatId)
          .firstOrNull;
      overridePart =
          '${seat?.displayLabel ?? seatId} ${guest.name} 様へ特例 $totalItems 件';
    } else {
      overridePart = '選択した ${_stagedOverrides.length} 名へ特例計 $totalItems 件';
    }

    if (hasLossChange) {
      return 'ロス変更・$overridePartを確定';
    }
    return '$overridePartを確定';
  }
}