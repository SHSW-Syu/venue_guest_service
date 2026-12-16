import 'package:flutter/foundation.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';

/// 会場座席マトリクス画面専用のUI状態管理（選択エリア・配布/取消/受付/席替モード）
class MatrixViewModel extends ChangeNotifier {
  final VenueRepository repository;

  String selectedZone = 'VVIP';
  String? activeServiceMode; // 'Champagne', 'Snack', 'Gift', null は非配布状態
  bool isCancelMode = false;
  bool isCheckInMode = false;
  bool isSeatChangeMode = false;
  String? selectedSwapSeatId; // 座席変更モードで1席目に選択中の seatId（エリア跨ぎ保持対応）

  MatrixViewModel({required this.repository});

  bool isServiceAllowedInSelectedZone(String serviceKey) {
    return repository.isServiceAllowedInZone(serviceKey, selectedZone);
  }

  /// エリア切替（座席変更モード中の selectedSwapSeatId はエリア跨ぎ操作のため保持）
  void setZone(String zone) {
    selectedZone = zone;
    if (activeServiceMode != null &&
        !repository.isServiceAllowedInZone(activeServiceMode!, zone)) {
      activeServiceMode = null;
      isCancelMode = false;
    }
    notifyListeners();
  }

  void toggleServiceMode(String mode) {
    if (!isServiceAllowedInSelectedZone(mode)) return;

    activeServiceMode = (activeServiceMode == mode) ? null : mode;
    isCancelMode = false;
    if (activeServiceMode != null) {
      isCheckInMode = false;
      isSeatChangeMode = false;
      selectedSwapSeatId = null;
    }
    notifyListeners();
  }

  void toggleCancelMode() {
    if (activeServiceMode == null) return;
    isCancelMode = !isCancelMode;
    notifyListeners();
  }

  void toggleCheckInMode() {
    isCheckInMode = !isCheckInMode;
    if (isCheckInMode) {
      activeServiceMode = null;
      isCancelMode = false;
      isSeatChangeMode = false;
      selectedSwapSeatId = null;
    }
    notifyListeners();
  }

  void toggleSeatChangeMode() {
    isSeatChangeMode = !isSeatChangeMode;
    selectedSwapSeatId = null;
    if (isSeatChangeMode) {
      activeServiceMode = null;
      isCancelMode = false;
      isCheckInMode = false;
    }
    notifyListeners();
  }

  void toggleSwapSourceSeat(String seatId) {
    if (!isSeatChangeMode) return;
    selectedSwapSeatId = (selectedSwapSeatId == seatId) ? null : seatId;
    notifyListeners();
  }

  void confirmSeatSwap(String targetSeatId) {
    final String? sourceSeatId = selectedSwapSeatId;
    if (sourceSeatId == null || sourceSeatId == targetSeatId) return;

    repository.swapSeats(sourceSeatId, targetSeatId);
    selectedSwapSeatId = null;
    notifyListeners();
  }

  void checkInSeat(String seatId) {
    repository.updateCheckInStatus(seatId, isCheckedIn: true);
  }

  void cancelCheckInSeat(String seatId) {
    repository.updateCheckInStatus(seatId, isCheckedIn: false);
  }

  DistributeResult distributeService(String seatId) {
    final String? mode = activeServiceMode;
    if (mode == null) return DistributeResult.zoneNotAllowed;
    return repository.distributeSpecificService(seatId, mode);
  }

  void cancelLastService(String seatId) {
    final String? mode = activeServiceMode;
    if (mode == null) return;
    repository.cancelLastServiceByKey(seatId, mode);
  }

  /// UIモードを閲覧状態へ戻し、DBおよびメモリキャッシュを初期デモデータへリセット
  Future<void> resetDemoData() async {
    activeServiceMode = null;
    isCancelMode = false;
    isCheckInMode = false;
    isSeatChangeMode = false;
    selectedSwapSeatId = null;
    await repository.resetToDemoData();
    notifyListeners();
  }
}