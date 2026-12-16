import 'package:flutter/foundation.dart';

import 'package:venue_guest_service/data/repositories/venue_inventory_ledger.dart';
import 'package:venue_guest_service/data/services/seed_venue_data.dart';
import 'package:venue_guest_service/data/services/venue_data_source.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/domain/models/venue_seat.dart';

export 'package:venue_guest_service/data/repositories/venue_inventory_ledger.dart'
    show DistributeResult;

/// 顧客台帳・在庫・物理座席を統合管理する単一データソース（メモリ直読キャッシュ＋DB直列永続化）
class VenueRepository extends ChangeNotifier {
  static const Map<String, int> serviceMaxLimits =
      VenueInventoryLedger.defaultMaxLimits;

  final VenueDataSource _dataSource;
  final VenueInventoryLedger _inventoryLedger = VenueInventoryLedger();
  final List<VenueSeat> _seats = DefaultVenueLayoutBuilder.buildDefaultSeats();
  final Map<String, CustomerProfile> _customers =
      SeedVenueData.createInitialCustomers();

  Future<void> _writeChain = Future<void>.value();

  VenueRepository({VenueDataSource? dataSource})
    : _dataSource = dataSource ?? InMemoryVenueDataSource();

  Map<String, Map<String, dynamic>> get inventory => _inventoryLedger.items;

  List<VenueSeat> get seats => List<VenueSeat>.unmodifiable(_seats);

  static String formatCurrentTimeHm() {
    final DateTime now = DateTime.now();
    return '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  static String formatCurrentDateYmd() {
    final DateTime now = DateTime.now();
    return '${now.year}/${now.month.toString().padLeft(2, '0')}/${now.day.toString().padLeft(2, '0')}';
  }

  static String formatCurrentDateTimeYmdHm() =>
      '${formatCurrentDateYmd()} ${formatCurrentTimeHm()}';

  /// 時刻のみ（HH:mm）が渡された場合も既存の年月日または当日日付を補完し YYYY/MM/DD HH:mm へ正規化
  static String normalizeDateTimeYmdHm(
    String rawTime, {
    String? existingDateTime,
  }) {
    final String clean = rawTime.trim().replaceAll('-', '/');
    if (clean.contains('/') && clean.contains(' ')) return clean;
    final String? prev = existingDateTime?.trim().replaceAll('-', '/');
    final String datePart =
        (prev != null && prev.contains('/') && prev.contains(' '))
        ? prev.split(' ').first
        : formatCurrentDateYmd();
    return '$datePart $clean';
  }

  Future<void> initialize() async {
    _applySnapshot(await _dataSource.loadSnapshot());
    notifyListeners();
  }

  Future<void> resetToDemoData() async {
    await _writeChain;
    _applySnapshot(await _dataSource.resetToDemoData());
    notifyListeners();
  }

  CustomerProfile getCustomer(String seatId) => _customers.putIfAbsent(
    seatId,
    () => SeedVenueData.generateFallbackCustomer(seatId),
  );

  bool isServiceAllowedInZone(String serviceKey, String zone) =>
      _inventoryLedger.isServiceAllowedInZone(serviceKey, zone);

  int getServiceLimit(String serviceKey) =>
      _inventoryLedger.getServiceLimit(serviceKey);

  String getServiceLabel(String serviceKey) =>
      _inventoryLedger.getServiceLabel(serviceKey);

  void updateCheckInStatus(
    String seatId, {
    required bool isCheckedIn,
    String? customTime,
  }) {
    final CustomerProfile customer = getCustomer(seatId);
    if (!isCheckedIn) {
      customer.checkInTime = null;
    } else {
      final String? trimmed = customTime?.trim();
      customer.checkInTime = (trimmed != null && trimmed.isNotEmpty)
          ? normalizeDateTimeYmdHm(
              trimmed,
              existingDateTime: customer.checkInTime,
            )
          : (customer.checkInTime != null
                ? normalizeDateTimeYmdHm(customer.checkInTime!)
                : formatCurrentDateTimeYmdHm());
    }

    final String code = customer.customerCode;
    final String? updatedTime = customer.checkInTime;
    _enqueueWrite(
      () => _dataSource.updateCheckInStatus(
        customerCode: code,
        checkInTime: updatedTime,
      ),
    );
    notifyListeners();
  }

  void swapSeats(String firstSeatId, String secondSeatId) {
    if (firstSeatId == secondSeatId) return;
    final CustomerProfile firstCustomer = getCustomer(firstSeatId);
    final CustomerProfile secondCustomer = getCustomer(secondSeatId);

    _customers[firstSeatId] = secondCustomer.copyWithSeatId(firstSeatId);
    _customers[secondSeatId] = firstCustomer.copyWithSeatId(secondSeatId);

    _enqueueWrite(
      () => _dataSource.swapCustomerSeats(
        firstCustomerCode: firstCustomer.customerCode,
        firstNewSeatId: secondSeatId,
        secondCustomerCode: secondCustomer.customerCode,
        secondNewSeatId: firstSeatId,
      ),
    );
    notifyListeners();
  }

  DistributeResult distributeSpecificService(String seatId, String serviceKey) {
    final CustomerProfile customer = getCustomer(seatId);
    final DistributeResult? blocked = _inventoryLedger
        .validateNormalEligibility(
          customer: customer,
          seatZone: seatId.split('-').first,
          serviceKey: serviceKey,
        );
    if (blocked != null) return blocked;
    return _commitDistribution(
      customer: customer,
      serviceKey: serviceKey,
      isOverride: false,
    );
  }

  /// 在庫カードまたは詳細画面からの特例配布（エリア制限・個人上限をバイパスして付与）
  DistributeResult distributeOverrideService(String seatId, String serviceKey) {
    return _commitDistribution(
      customer: getCustomer(seatId),
      serviceKey: serviceKey,
      isOverride: true,
    );
  }

  /// ロス・破損数の増減（正数: ロス計上 / 負数: ロス取消）
  bool adjustServiceLoss(String serviceKey, int delta) {
    if (!_inventoryLedger.tryAdjustLoss(serviceKey, delta)) return false;
    _enqueueWrite(
      () =>
          _dataSource.updateServiceLoss(serviceCode: serviceKey, delta: delta),
    );
    notifyListeners();
    return true;
  }

  void cancelLastServiceByKey(String seatId, String serviceKey) {
    if (!_inventoryLedger.hasDistributedStock(serviceKey)) return;
    final CustomerProfile customer = getCustomer(seatId);
    final int idx = customer.serviceLogs.lastIndexWhere(
      (e) => e.serviceKey == serviceKey,
    );
    if (idx != -1) revokeServiceRecord(seatId, customer.serviceLogs[idx].id);
  }

  void revokeServiceRecord(String seatId, String recordId) {
    final CustomerProfile customer = getCustomer(seatId);
    final int idx = customer.serviceLogs.indexWhere((e) => e.id == recordId);
    if (idx == -1) return;

    final ServiceRecord removed = customer.serviceLogs.removeAt(idx);
    _inventoryLedger.restoreRevokedStock(removed);
    _enqueueWrite(
      () => _dataSource.deleteServiceLog(
        recordId: removed.id,
        serviceCode: removed.serviceKey,
      ),
    );
    notifyListeners();
  }

  void updateSpecialRequirements(String seatId, List<GuestNote> updated) =>
      _replaceCustomerNotes(seatId, noteType: 'requirement', updated: updated);

  void updateServiceFeedbacks(String seatId, List<GuestNote> updated) =>
      _replaceCustomerNotes(seatId, noteType: 'feedback', updated: updated);

  DistributeResult _commitDistribution({
    required CustomerProfile customer,
    required String serviceKey,
    required bool isOverride,
  }) {
    if (!_inventoryLedger.tryConsumeStock(
      serviceKey: serviceKey,
      isOverride: isOverride,
    )) {
      return DistributeResult.outOfStock;
    }

    final ServiceRecord record = ServiceRecord(
      id: 'srv_${DateTime.now().microsecondsSinceEpoch}',
      serviceKey: serviceKey,
      timestamp: formatCurrentDateTimeYmdHm(),
      isOverride: isOverride,
    );
    customer.serviceLogs.add(record);

    final String code = customer.customerCode;
    _enqueueWrite(
      () => _dataSource.insertServiceLog(customerCode: code, record: record),
    );
    notifyListeners();
    return DistributeResult.success;
  }

  void _replaceCustomerNotes(
    String seatId, {
    required String noteType,
    required List<GuestNote> updated,
  }) {
    final CustomerProfile customer = getCustomer(seatId);
    final List<GuestNote> target = noteType == 'requirement'
        ? customer.specialRequirements
        : customer.serviceFeedbacks;
    target
      ..clear()
      ..addAll(updated);

    final String code = customer.customerCode;
    final List<GuestNote> copied = List<GuestNote>.of(updated);
    _enqueueWrite(
      () => _dataSource.replaceCustomerNotes(
        customerCode: code,
        noteType: noteType,
        notes: copied,
      ),
    );
    notifyListeners();
  }

  void _applySnapshot(VenueSnapshot snapshot) {
    _seats
      ..clear()
      ..addAll(snapshot.seats);
    _inventoryLedger.applySnapshot(snapshot);
    _customers
      ..clear()
      ..addAll(snapshot.customersBySeat);
  }

  void _enqueueWrite(Future<void> Function() task) {
    _writeChain = _writeChain.then((_) => task()).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      debugPrint('VenueRepository persistence error: $error\n$stackTrace');
    });
  }
}