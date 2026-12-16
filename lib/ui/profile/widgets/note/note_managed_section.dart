import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/domain/models/membership_tier.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

import 'note_edit_card.dart';
import 'note_item_list_view.dart';
import 'note_section_controller.dart';

class NoteManagedSection extends StatefulWidget {
  final NoteSectionController controller;
  final String sectionLabel;
  final bool hasServiceSelector;
  final Map<String, Map<String, dynamic>> inventoryMap;
  final String addButtonLabel;
  final String inputHint;
  final Color accentColor;
  final IconData badgeIcon;
  final String? defaultServiceKey;

  const NoteManagedSection({
    super.key,
    required this.controller,
    required this.sectionLabel,
    required this.hasServiceSelector,
    required this.inventoryMap,
    required this.addButtonLabel,
    required this.inputHint,
    required this.accentColor,
    required this.badgeIcon,
    this.defaultServiceKey,
  });

  @override
  State<NoteManagedSection> createState() => _NoteManagedSectionState();
}

class _NoteManagedSectionState extends State<NoteManagedSection>
    with SingleTickerProviderStateMixin {
  static const int _collapsedMaxCount = 3;
  static const List<String> _servicePriorityOrder = [
    'Champagne',
    'Snack',
    'Gift',
  ];
  static const Duration _createOpenDuration = Duration(milliseconds: 340);
  static const Duration _createCloseDuration = Duration(milliseconds: 300);

  late final AnimationController _createAnimController;
  late final Animation<double> _createSpaceFactor;
  late final Animation<double> _createCardVisual;

  bool _isExpanded = false;
  bool _wasCreating = false;
  int _createSessionId = 0;
  late List<NoteAnimatedItemSlot> _slots;

  @override
  void initState() {
    super.initState();
    _wasCreating = widget.controller.isCreating;
    _createAnimController = AnimationController(
      vsync: this,
      duration: _createOpenDuration,
      reverseDuration: _createCloseDuration,
      value: _wasCreating ? 1.0 : 0.0,
    )..addStatusListener(_handleCreateAnimStatus);

    _createSpaceFactor = CurvedAnimation(
      parent: _createAnimController,
      curve: const Interval(0.0, 0.68, curve: Curves.easeInOutCubic),
    );
    _createCardVisual = CurvedAnimation(
      parent: _createAnimController,
      curve: const Interval(0.36, 1.0, curve: Curves.easeInOutCubic),
    );

    _slots = _buildInitialSlots(widget.controller.items);
    widget.controller.addListener(_handleControllerChanged);
  }

  @override
  void didUpdateWidget(covariant NoteManagedSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_handleControllerChanged);
      _isExpanded = false;
      _wasCreating = widget.controller.isCreating;
      _createSessionId++;
      _createAnimController.value = _wasCreating ? 1.0 : 0.0;
      _slots = _buildInitialSlots(widget.controller.items);
      widget.controller.addListener(_handleControllerChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChanged);
    _createAnimController.dispose();
    super.dispose();
  }

  String _resolveDefaultServiceKey() {
    if (widget.defaultServiceKey != null &&
        widget.inventoryMap.containsKey(widget.defaultServiceKey)) {
      return widget.defaultServiceKey!;
    }

    final List<String> orderedKeys = [
      for (final key in _servicePriorityOrder)
        if (widget.inventoryMap.containsKey(key)) key,
      for (final key in widget.inventoryMap.keys)
        if (!_servicePriorityOrder.contains(key)) key,
    ];

    for (final tier in MembershipTier.values) {
      if (tier.themeColor == widget.accentColor) {
        for (final key in orderedKeys) {
          if (tier.isServiceAllowed(key)) {
            return key;
          }
        }
      }
    }

    return orderedKeys.firstOrNull ?? 'Gift';
  }

  List<NoteAnimatedItemSlot> _buildInitialSlots(List<GuestNote> items) {
    return [
      for (int i = 0; i < items.length; i++)
        NoteAnimatedItemSlot(
          item: items[i],
          initiallyVisible: i < _collapsedMaxCount,
        ),
    ];
  }

  void _handleCreateAnimStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        !widget.controller.isCreating &&
        mounted) {
      setState(() {});
    }
  }

  void _handleControllerChanged() {
    if (!mounted) return;

    final bool nowCreating = widget.controller.isCreating;
    if (nowCreating && !_wasCreating) {
      _createSessionId++;
      _createAnimController.forward(from: 0.0);
    } else if (!nowCreating && _wasCreating) {
      _createAnimController.reverse();
    }
    _wasCreating = nowCreating;

    final List<GuestNote> currentItems = widget.controller.items;
    final Map<String, GuestNote> incomingById = {
      for (final item in currentItems) item.id: item,
    };

    for (final slot in _slots) {
      final GuestNote? updated = incomingById[slot.item.id];
      if (updated == null) {
        slot.isRemoving = true;
      } else {
        slot.item = updated;
      }
    }

    final Set<String> trackedIds = {for (final slot in _slots) slot.item.id};
    for (int i = 0; i < currentItems.length; i++) {
      final GuestNote item = currentItems[i];
      if (trackedIds.add(item.id)) {
        final int insertPos = i.clamp(0, _slots.length);
        _slots.insert(
          insertPos,
          NoteAnimatedItemSlot(item: item, initiallyVisible: false),
        );
      }
    }
    setState(() {});
  }

  void _finalizeRemovedSlot(String id) {
    if (!mounted) return;
    setState(() {
      _slots.removeWhere((s) => s.isRemoving && s.item.id == id);
    });
  }

  void _toggleExpanded() => setState(() => _isExpanded = !_isExpanded);

  @override
  Widget build(BuildContext context) {
    final Color softThemeTint = Color.alphaBlend(
      widget.accentColor.withValues(alpha: 0.11),
      AppColors.cardBg,
    );
    final String defaultService = _resolveDefaultServiceKey();

    final List<GuestNote> liveItems = widget.controller.items;
    final int totalCount = liveItems.length;
    final bool hasOverflow = totalCount > _collapsedMaxCount;
    final bool isFolded = hasOverflow && !_isExpanded;
    final int hiddenCount = isFolded ? (totalCount - _collapsedMaxCount) : 0;

    final Map<String, int> liveIndexById = {
      for (int i = 0; i < liveItems.length; i++) liveItems[i].id: i,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildTopBar(totalCount: totalCount, softThemeTint: softThemeTint),
        const SizedBox(height: 2),
        _buildCreatingSlot(defaultService: defaultService),
        NoteItemListView(
          slots: _slots,
          liveIndexById: liveIndexById,
          collapsedMaxCount: _collapsedMaxCount,
          isExpanded: _isExpanded,
          hasOverflow: hasOverflow,
          hiddenCount: hiddenCount,
          editingItemId: widget.controller.editingItemId,
          sectionLabel: widget.sectionLabel,
          hasServiceSelector: widget.hasServiceSelector,
          inventoryMap: widget.inventoryMap,
          defaultService: defaultService,
          inputHint: widget.inputHint,
          accentColor: widget.accentColor,
          badgeIcon: widget.badgeIcon,
          onStartEdit: widget.controller.startEdit,
          onCancelEdit: widget.controller.cancelEdit,
          onCommitEdit: (id, service, text) => widget.controller.commitEdit(
            id,
            targetService: service,
            content: text,
          ),
          onDeleteItem: widget.controller.deleteItem,
          onFinalizeRemove: _finalizeRemovedSlot,
          onToggleExpand: _toggleExpanded,
        ),
      ],
    );
  }

  Widget _buildTopBar({required int totalCount, required Color softThemeTint}) {
    return SizedBox(
      height: 36,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            '全 $totalCount 件',
            style: const TextStyle(
              color: AppColors.slatePrimary,
              fontSize: AppStyles.fontSub,
              fontWeight: FontWeight.w500,
            ),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: widget.controller.isCreating
                ? const SizedBox.shrink(key: ValueKey('btn_hidden'))
                : FilledButton.icon(
                    key: const ValueKey('btn_add'),
                    onPressed: widget.controller.startCreate,
                    icon: Icon(
                      Icons.add_rounded,
                      size: 17,
                      color: widget.accentColor,
                    ),
                    label: Text(
                      widget.addButtonLabel,
                      style: TextStyle(
                        fontSize: AppStyles.fontSub,
                        fontWeight: FontWeight.w700,
                        color: widget.accentColor,
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: softThemeTint,
                      foregroundColor: widget.accentColor,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      side: BorderSide(
                        color: Color.alphaBlend(
                          widget.accentColor.withValues(alpha: 0.26),
                          AppColors.cardBg,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreatingSlot({required String defaultService}) {
    final bool shouldMountCard =
        widget.controller.isCreating || !_createAnimController.isDismissed;
    if (!shouldMountCard) {
      return const SizedBox.shrink();
    }

    return AnimatedBuilder(
      animation: _createAnimController,
      builder: (context, child) {
        final double spaceT = _createSpaceFactor.value.clamp(0.0, 1.0);
        final double cardT = _createCardVisual.value.clamp(0.0, 1.0);

        return ClipRect(
          clipBehavior: spaceT < 0.995 ? Clip.hardEdge : Clip.none,
          child: Align(
            alignment: Alignment.topCenter,
            heightFactor: spaceT,
            child: Opacity(
              opacity: cardT,
              child: Transform.scale(
                scale: 0.96 + 0.04 * cardT,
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
          ignoring: !widget.controller.isCreating,
          child: NoteEditCard(
            key: ValueKey<String>('creating_card_$_createSessionId'),
            sectionLabel: widget.sectionLabel,
            hasServiceSelector: widget.hasServiceSelector,
            inventoryMap: widget.inventoryMap,
            initialService: defaultService,
            initialContent: '',
            hintText: widget.inputHint,
            accentColor: widget.accentColor,
            enableAutoFocus: widget.controller.isCreating,
            onCancel: widget.controller.cancelCreate,
            onSave: (service, text) => widget.controller.commitCreate(
              targetService: service,
              content: text,
            ),
          ),
        ),
      ),
    );
  }
}