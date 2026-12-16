import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/domain/models/customer_profile.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/domain/models/service_record.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';

import 'service_quick_add_panel.dart';
import 'service_record_list_view.dart';

/// 顧客詳細画面のサービス利用状況セクション（クイック配布展開パネル＋履歴リスト統括）
class ServiceUtilizationSection extends StatefulWidget {
  final CustomerProfile customer;
  final MembershipTier tier;
  final Color themeColor;
  final Map<String, Map<String, dynamic>> inventory;
  final int Function(String serviceKey) getServiceLimit;
  final DistributeResult Function(String serviceKey) onAddService;
  final DistributeResult Function(String serviceKey) onAddOverrideService;
  final ValueChanged<String> onRevokeRecord;

  const ServiceUtilizationSection({
    super.key,
    required this.customer,
    required this.tier,
    required this.themeColor,
    required this.inventory,
    required this.getServiceLimit,
    required this.onAddService,
    required this.onAddOverrideService,
    required this.onRevokeRecord,
  });

  @override
  State<ServiceUtilizationSection> createState() =>
      _ServiceUtilizationSectionState();
}

class _ServiceUtilizationSectionState extends State<ServiceUtilizationSection>
    with SingleTickerProviderStateMixin {
  static const int _collapsedMaxCount = 3;
  static const Duration _panelOpenDuration = Duration(milliseconds: 320);
  static const Duration _panelCloseDuration = Duration(milliseconds: 280);
  static const Duration _btnAnimDuration = Duration(milliseconds: 200);

  late final AnimationController _addPanelController;
  late final Animation<double> _panelSpaceFactor;
  late final Animation<double> _panelCardVisual;

  bool _isAdding = false;
  bool _isExpanded = false;
  bool _isHeaderBtnHovered = false;
  late List<ServiceAnimatedRecordSlot> _renderedRecords;

  List<ServiceRecord> get _displayLogs =>
      widget.customer.serviceLogs.reversed.toList();

  @override
  void initState() {
    super.initState();
    _addPanelController = AnimationController(
      vsync: this,
      duration: _panelOpenDuration,
      reverseDuration: _panelCloseDuration,
    )..addStatusListener(_handlePanelAnimStatus);

    _panelSpaceFactor = CurvedAnimation(
      parent: _addPanelController,
      curve: const Interval(0.0, 0.68, curve: Curves.easeInOutCubic),
    );
    _panelCardVisual = CurvedAnimation(
      parent: _addPanelController,
      curve: const Interval(0.36, 1.0, curve: Curves.easeInOutCubic),
    );
    _renderedRecords = _buildInitialRecords(_displayLogs);
  }

  @override
  void didUpdateWidget(covariant ServiceUtilizationSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customer.seatId != widget.customer.seatId ||
        oldWidget.customer.customerCode != widget.customer.customerCode) {
      _isAdding = false;
      _isExpanded = false;
      _addPanelController.value = 0.0;
      _renderedRecords = _buildInitialRecords(_displayLogs);
      return;
    }
    _syncAnimatedRecords(_displayLogs);
  }

  @override
  void dispose() {
    _addPanelController.dispose();
    super.dispose();
  }

  List<ServiceAnimatedRecordSlot> _buildInitialRecords(
    List<ServiceRecord> logs,
  ) => [
    for (int i = 0; i < logs.length; i++)
      ServiceAnimatedRecordSlot(
        record: logs[i],
        initiallyVisible: i < _collapsedMaxCount,
      ),
  ];

  void _handlePanelAnimStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed && !_isAdding && mounted) {
      setState(() {});
    }
  }

  void _syncAnimatedRecords(List<ServiceRecord> incoming) {
    final Set<String> incomingIds = {for (final r in incoming) r.id};
    for (final item in _renderedRecords) {
      if (!incomingIds.contains(item.record.id)) item.isRemoving = true;
    }
    final Set<String> trackedIds = {
      for (final item in _renderedRecords) item.record.id,
    };
    for (int i = 0; i < incoming.length; i++) {
      final ServiceRecord r = incoming[i];
      if (trackedIds.add(r.id)) {
        _renderedRecords.insert(
          i.clamp(0, _renderedRecords.length),
          ServiceAnimatedRecordSlot(record: r, initiallyVisible: false),
        );
      }
    }
  }

  void _finalizeRemovedRecord(String id) {
    if (!mounted) return;
    setState(() {
      _renderedRecords.removeWhere((e) => e.isRemoving && e.record.id == id);
    });
  }

  void _toggleAddingPanel() {
    setState(() {
      _isAdding = !_isAdding;
      _isAdding ? _addPanelController.forward() : _addPanelController.reverse();
    });
  }

  Future<void> _handleRevokeRecord(String recordId) async {
    final ServiceRecord? target = widget.customer.serviceLogs
        .where((r) => r.id == recordId)
        .firstOrNull;
    if (target == null) return;

    final bool confirmed = await AppAlertPrompts.confirmRevokeService(
      context,
      serviceLabel: ServiceQuickAddPanel.resolveServiceLabel(
        widget.inventory,
        target.serviceKey,
      ),
      rawTimestamp: target.timestamp,
      isOverride: target.isOverride,
    );
    if (confirmed && mounted) widget.onRevokeRecord(recordId);
  }

  Future<void> _handleSelectService(String serviceKey) async {
    final String label = ServiceQuickAddPanel.resolveServiceLabel(
      widget.inventory,
      serviceKey,
    );
    if (((widget.inventory[serviceKey]?['remaining'] as int?) ?? 0) <= 0) {
      await AppAlertPrompts.showOutOfStockNotice(context, serviceLabel: label);
      return;
    }

    final bool isAllowed = widget.tier.isServiceAllowed(serviceKey);
    final int maxLimit = widget.getServiceLimit(serviceKey);
    final int usedCount = widget.customer.serviceLogs
        .where((e) => e.serviceKey == serviceKey)
        .length;

    if (!isAllowed || usedCount >= maxLimit) {
      final bool confirmed = await AppAlertPrompts.confirmOverrideDistribution(
        context,
        isZoneAllowed: isAllowed,
        zoneLabel: widget.tier.seatZoneLabel,
        serviceLabel: label,
        maxLimit: maxLimit,
        confirmColor: widget.themeColor,
      );
      if (confirmed && mounted) widget.onAddOverrideService(serviceKey);
      return;
    }
    widget.onAddService(serviceKey);
  }

  @override
  Widget build(BuildContext context) {
    final List<ServiceRecord> orderedLogs = _displayLogs;
    final int totalCount = orderedLogs.length;
    final bool hasOverflow = totalCount > _collapsedMaxCount;
    final int hiddenCount = (hasOverflow && !_isExpanded)
        ? (totalCount - _collapsedMaxCount)
        : 0;
    final Map<String, int> liveIndexById = {
      for (int i = 0; i < orderedLogs.length; i++) orderedLogs[i].id: i,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeaderBar(totalCount),
        const SizedBox(height: 2),
        _buildQuickAddSlot(orderedLogs),
        ServiceRecordListView(
          slots: _renderedRecords,
          liveIndexById: liveIndexById,
          collapsedMaxCount: _collapsedMaxCount,
          isExpanded: _isExpanded,
          hasOverflow: hasOverflow,
          hiddenCount: hiddenCount,
          themeColor: widget.themeColor,
          getServiceIcon: (key) =>
              ServiceQuickAddPanel.resolveServiceIcon(widget.inventory, key),
          getServiceLabel: (key) =>
              ServiceQuickAddPanel.resolveServiceLabel(widget.inventory, key),
          onRevokeRecord: _handleRevokeRecord,
          onFinalizeRemove: _finalizeRemovedRecord,
          onToggleExpand: () => setState(() => _isExpanded = !_isExpanded),
        ),
      ],
    );
  }

  Widget _buildHeaderBar(int totalCount) {
    final Color themeColor = widget.themeColor;
    final Color softTint = Color.alphaBlend(
      themeColor.withValues(alpha: _isHeaderBtnHovered ? 0.16 : 0.11),
      AppColors.cardBg,
    );
    final Color activeBorder = Color.alphaBlend(
      themeColor.withValues(alpha: 0.26),
      AppColors.cardBg,
    );
    final Color fgColor = _isAdding ? AppColors.slatePrimary : themeColor;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          '全 $totalCount 件',
          style: const TextStyle(
            color: AppColors.slatePrimary,
            fontSize: AppStyles.fontSub,
            fontWeight: FontWeight.w500,
          ),
        ),
        MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _isHeaderBtnHovered = true),
          onExit: (_) => setState(() => _isHeaderBtnHovered = false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleAddingPanel,
            child: AnimatedContainer(
              duration: _btnAnimDuration,
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: _isAdding ? AppColors.subSurfaceBg : softTint,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _isAdding ? AppColors.borderLight : activeBorder,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Icon(
                      _isAdding ? Icons.close_rounded : Icons.add_rounded,
                      key: ValueKey(_isAdding),
                      size: 17,
                      color: fgColor,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    _isAdding ? '閉じる' : 'サービス追加',
                    style: TextStyle(
                      fontSize: AppStyles.fontSub,
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAddSlot(List<ServiceRecord> activeLogs) {
    if (!_isAdding && _addPanelController.isDismissed) {
      return const SizedBox.shrink();
    }
    return AnimatedBuilder(
      animation: _addPanelController,
      builder: (_, child) {
        final double spaceT = _panelSpaceFactor.value.clamp(0.0, 1.0);
        final double cardT = _panelCardVisual.value.clamp(0.0, 1.0);
        return ClipRect(
          clipBehavior: spaceT < 0.995 ? Clip.hardEdge : Clip.none,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: spaceT,
            child: Opacity(
              opacity: cardT,
              child: Transform.scale(
                scale: 0.97 + 0.03 * cardT,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 10, bottom: 2),
        child: IgnorePointer(
          ignoring: !_isAdding,
          child: ServiceQuickAddPanel(
            tier: widget.tier,
            themeColor: widget.themeColor,
            inventory: widget.inventory,
            serviceLogs: activeLogs,
            getServiceLimit: widget.getServiceLimit,
            onSelectService: _handleSelectService,
          ),
        ),
      ),
    );
  }
}