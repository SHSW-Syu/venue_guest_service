import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/ui/profile/widgets/note/note_section_controller.dart';

/// 顧客詳細プロフィール画面専用のスクロール連動および下書きコントローラ管理
class ProfileViewModel extends ChangeNotifier {
  final String seatId;
  final VenueRepository repository;
  final ScrollController scrollController = ScrollController();
  final GlobalKey viewportKey = GlobalKey();
  final List<GlobalKey> sectionKeys = List.generate(5, (_) => GlobalKey());

  static const double topContentPadding = 20.0;
  static const double _minBottomPadding = 24.0;
  static const double _scrollTriggerOffset = 36.0;
  static const Duration _scrollAnimDuration = Duration(milliseconds: 360);

  int _activeSectionIndex = 0;
  bool _isProgrammaticScroll = false;
  bool _isDisposed = false;

  double _measuredHistoryHeight = 0.0;
  double _lastViewportWidth = 0.0;
  int _lastHistoryCount = -1;
  bool _isMeasureScheduled = false;

  late final NoteSectionController reqNoteController;
  late final NoteSectionController fbNoteController;

  ProfileViewModel({required this.seatId, required this.repository}) {
    final CustomerProfile customer = repository.getCustomer(seatId);

    reqNoteController = NoteSectionController(
      initialItems: customer.specialRequirements,
      onCommitToParent: (updated) =>
          repository.updateSpecialRequirements(seatId, updated),
    );

    fbNoteController = NoteSectionController(
      initialItems: customer.serviceFeedbacks,
      onCommitToParent: (updated) =>
          repository.updateServiceFeedbacks(seatId, updated),
    );

    scrollController.addListener(_onScrollUpdateJumpBar);
  }

  int get activeSectionIndex => _activeSectionIndex;

  /// 最下部スクロール時に「参加履歴」セクション上端がビューポート先頭へ揃う下余白を算出
  double resolveBottomTrailingSpace({
    required double viewportWidth,
    required double viewportHeight,
    required int historyCount,
  }) {
    _scheduleHistoryHeightMeasurement(
      viewportWidth: viewportWidth,
      historyCount: historyCount,
    );
    final double effectiveHistoryHeight = _measuredHistoryHeight > 0.0
        ? _measuredHistoryHeight
        : _estimateHistoryCardHeight(historyCount);
    return math.max(
      _minBottomPadding,
      viewportHeight - topContentPadding - effectiveHistoryHeight,
    );
  }

  double _estimateHistoryCardHeight(int rowCount) {
    const double cardChrome = 108.0;
    if (rowCount <= 0) return cardChrome + 76.0;
    return cardChrome + (rowCount * 52.0) + ((rowCount - 1) * 10.0);
  }

  void _scheduleHistoryHeightMeasurement({
    required double viewportWidth,
    required int historyCount,
  }) {
    final bool needsRemeasure =
        _measuredHistoryHeight <= 0.0 ||
        (viewportWidth - _lastViewportWidth).abs() > 0.5 ||
        historyCount != _lastHistoryCount;
    if (!needsRemeasure || _isMeasureScheduled) return;
    _isMeasureScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isMeasureScheduled = false;
      if (_isDisposed) return;

      final RenderObject? renderObj =
          sectionKeys[4].currentContext?.findRenderObject();
      if (renderObj is RenderBox && renderObj.hasSize) {
        final double newHeight = renderObj.size.height;
        _lastViewportWidth = viewportWidth;
        _lastHistoryCount = historyCount;
        if ((newHeight - _measuredHistoryHeight).abs() > 0.5) {
          _measuredHistoryHeight = newHeight;
          notifyListeners();
        }
      }
    });
  }

  void _onScrollUpdateJumpBar() {
    if (_isProgrammaticScroll || _isDisposed) return;
    if (!scrollController.hasClients) return;

    final BuildContext? viewportCtx = viewportKey.currentContext;
    if (viewportCtx == null) return;

    final RenderBox viewportBox = viewportCtx.findRenderObject() as RenderBox;
    final double triggerLineDy =
        viewportBox.localToGlobal(Offset.zero).dy + _scrollTriggerOffset;

    int detectedIndex = 0;
    for (int i = 0; i < sectionKeys.length; i++) {
      final BuildContext? ctx = sectionKeys[i].currentContext;
      if (ctx != null) {
        final RenderBox box = ctx.findRenderObject() as RenderBox;
        if (box.localToGlobal(Offset.zero).dy <= triggerLineDy) {
          detectedIndex = i;
        }
      }
    }

    if (detectedIndex != _activeSectionIndex) {
      _activeSectionIndex = detectedIndex;
      notifyListeners();
    }
  }

  Future<void> scrollToSection(int index) async {
    final BuildContext? targetCtx = sectionKeys[index].currentContext;
    final BuildContext? viewportCtx = viewportKey.currentContext;
    if (targetCtx == null ||
        viewportCtx == null ||
        !scrollController.hasClients ||
        _isDisposed) {
      return;
    }

    _activeSectionIndex = index;
    _isProgrammaticScroll = true;
    notifyListeners();

    final RenderBox targetBox = targetCtx.findRenderObject() as RenderBox;
    final RenderBox viewportBox = viewportCtx.findRenderObject() as RenderBox;

    final double relativeDy = targetBox
        .localToGlobal(Offset.zero, ancestor: viewportBox)
        .dy;
    final double rawTargetOffset =
        scrollController.offset + relativeDy - topContentPadding;
    final double clampedOffset = rawTargetOffset.clamp(
      0.0,
      scrollController.position.maxScrollExtent,
    );

    await scrollController.animateTo(
      clampedOffset,
      duration: _scrollAnimDuration,
      curve: Curves.easeInOutCubic,
    );

    if (!_isDisposed) {
      _isProgrammaticScroll = false;
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    scrollController.removeListener(_onScrollUpdateJumpBar);
    scrollController.dispose();
    reqNoteController.dispose();
    fbNoteController.dispose();
    super.dispose();
  }
}