import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/profile/widgets/profile_expand_button.dart';

import 'note_display_card.dart';
import 'note_edit_card.dart';

/// 下書きリストの追加・削除・折りたたみ展開をアニメーション付きで描画する内部リストビュー
class NoteAnimatedItemSlot {
  GuestNote item;
  final bool initiallyVisible;
  bool isRemoving = false;

  NoteAnimatedItemSlot({required this.item, required this.initiallyVisible});
}

class NoteItemListView extends StatelessWidget {
  final List<NoteAnimatedItemSlot> slots;
  final Map<String, int> liveIndexById;
  final int collapsedMaxCount;
  final bool isExpanded;
  final bool hasOverflow;
  final int hiddenCount;
  final String? editingItemId;
  final String sectionLabel;
  final bool hasServiceSelector;
  final Map<String, Map<String, dynamic>> inventoryMap;
  final String defaultService;
  final String inputHint;
  final Color accentColor;
  final IconData badgeIcon;
  final ValueChanged<String> onStartEdit;
  final VoidCallback onCancelEdit;
  final void Function(String id, String? service, String content) onCommitEdit;
  final ValueChanged<String> onDeleteItem;
  final ValueChanged<String> onFinalizeRemove;
  final VoidCallback onToggleExpand;

  const NoteItemListView({
    super.key,
    required this.slots,
    required this.liveIndexById,
    required this.collapsedMaxCount,
    required this.isExpanded,
    required this.hasOverflow,
    required this.hiddenCount,
    required this.editingItemId,
    required this.sectionLabel,
    required this.hasServiceSelector,
    required this.inventoryMap,
    required this.defaultService,
    required this.inputHint,
    required this.accentColor,
    required this.badgeIcon,
    required this.onStartEdit,
    required this.onCancelEdit,
    required this.onCommitEdit,
    required this.onDeleteItem,
    required this.onFinalizeRemove,
    required this.onToggleExpand,
  });

  static const Duration _itemAnimDuration = Duration(milliseconds: 260);
  static const Duration _editSizeDuration = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final bool isFolded = hasOverflow && !isExpanded;

    return AnimatedSwitcher(
      duration: _itemAnimDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: slots.isEmpty
          ? _buildEmptyPlaceholder()
          : Column(
              key: const ValueKey('draft_items_column'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final slot in slots)
                  _buildAnimatedItemSlot(
                    slot: slot,
                    isCollapsedByFold:
                        !slot.isRemoving &&
                        isFolded &&
                        (liveIndexById[slot.item.id] ?? 0) >=
                            collapsedMaxCount,
                  ),
                _buildExpandButtonSlot(),
              ],
            ),
    );
  }

  Widget _buildEmptyPlaceholder() {
    return Padding(
      key: const ValueKey('empty_draft_placeholder'),
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 28),
        decoration: BoxDecoration(
          color: AppColors.subSurfaceBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.borderLight),
        ),
        child: Center(
          child: Text(
            '登録済みの$sectionLabelはありません',
            style: const TextStyle(
              fontSize: AppStyles.fontSub,
              color: AppColors.slatePrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedItemSlot({
    required NoteAnimatedItemSlot slot,
    required bool isCollapsedByFold,
  }) {
    final GuestNote item = slot.item;
    final bool isEditing = editingItemId == item.id;
    final double beginT = slot.initiallyVisible ? 1.0 : 0.0;
    final double endT = (slot.isRemoving || isCollapsedByFold) ? 0.0 : 1.0;

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('slot_${item.id}'),
      duration: _itemAnimDuration,
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: beginT, end: endT),
      onEnd: () {
        if (slot.isRemoving) {
          onFinalizeRemove(item.id);
        }
      },
      builder: (context, t, child) {
        final double clamped = t.clamp(0.0, 1.0);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(height: 10.0 * clamped),
            ClipRect(
              clipBehavior: clamped < 0.995 ? Clip.hardEdge : Clip.none,
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: clamped,
                child: Opacity(opacity: clamped, child: child),
              ),
            ),
          ],
        );
      },
      child: IgnorePointer(
        ignoring: slot.isRemoving || isCollapsedByFold,
        child: AnimatedSize(
          duration: _editSizeDuration,
          curve: Curves.easeInOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: _itemAnimDuration,
            transitionBuilder: (child, animation) {
              return FadeTransition(
                opacity: animation,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.98, end: 1.0).animate(animation),
                  child: child,
                ),
              );
            },
            child: isEditing
                ? NoteEditCard(
                    key: ValueKey('edit_${item.id}'),
                    sectionLabel: sectionLabel,
                    hasServiceSelector: hasServiceSelector,
                    inventoryMap: inventoryMap,
                    initialService: item.targetService ?? defaultService,
                    initialContent: item.content,
                    hintText: inputHint,
                    accentColor: accentColor,
                    onCancel: onCancelEdit,
                    onSave: (service, text) =>
                        onCommitEdit(item.id, service, text),
                  )
                : NoteDisplayCard(
                    key: ValueKey('display_${item.id}'),
                    item: item,
                    sectionLabel: sectionLabel,
                    hasServiceSelector: hasServiceSelector,
                    inventoryMap: inventoryMap,
                    accentColor: accentColor,
                    badgeIcon: badgeIcon,
                    onEdit: () => onStartEdit(item.id),
                    onDeleteConfirmed: () => onDeleteItem(item.id),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandButtonSlot() {
    return ClipRect(
      child: AnimatedAlign(
        duration: _itemAnimDuration,
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        heightFactor: hasOverflow ? 1.0 : 0.0,
        child: AnimatedOpacity(
          duration: _itemAnimDuration,
          curve: Curves.easeOutCubic,
          opacity: hasOverflow ? 1.0 : 0.0,
          child: IgnorePointer(
            ignoring: !hasOverflow,
            child: Padding(
              padding: const EdgeInsets.only(top: 10),
              child: ProfileExpandButton(
                isExpanded: isExpanded,
                hiddenCount: hiddenCount,
                accentColor: accentColor,
                onTap: onToggleExpand,
              ),
            ),
          ),
        ),
      ),
    );
  }
}