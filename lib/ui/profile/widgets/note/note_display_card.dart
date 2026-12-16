import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/domain/models/guest_note.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';
import 'package:venue_guest_service/ui/core/widgets/app_alert_prompts.dart';

import 'note_action_menu_button.dart';

class NoteDisplayCard extends StatelessWidget {
  final GuestNote item;
  final String sectionLabel;
  final bool hasServiceSelector;
  final Map<String, Map<String, dynamic>> inventoryMap;
  final Color accentColor;
  final IconData badgeIcon;
  final VoidCallback onEdit;
  final VoidCallback onDeleteConfirmed;

  const NoteDisplayCard({
    super.key,
    required this.item,
    required this.sectionLabel,
    required this.hasServiceSelector,
    required this.inventoryMap,
    required this.accentColor,
    required this.badgeIcon,
    required this.onEdit,
    required this.onDeleteConfirmed,
  });

  static const double _softTintAlpha = 0.11;
  static const double _badgeBoxSize = 40.0;
  static const double _badgeIconSize = 22.0;

  IconData _getServiceIcon(String? serviceKey) => switch (serviceKey) {
    'Champagne' => Icons.wine_bar_outlined,
    'Snack' => Icons.local_cafe_outlined,
    'Gift' => Icons.card_giftcard_outlined,
    _ => Icons.room_service_outlined,
  };

  Future<void> _confirmDelete(BuildContext context) async {
    final bool confirmed = await AppAlertPrompts.confirmDeleteNote(
      context,
      sectionLabel: sectionLabel,
      content: item.content,
    );
    if (confirmed) {
      onDeleteConfirmed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final serviceInfo = item.targetService != null
        ? inventoryMap[item.targetService]
        : null;
    final String? serviceLabel = serviceInfo?['label'] as String?;

    final bool isSpecificService = hasServiceSelector && serviceLabel != null;
    final IconData pillIcon = isSpecificService
        ? _getServiceIcon(item.targetService)
        : Icons.sms_outlined;
    final String pillText = isSpecificService ? serviceLabel : '会場・接遇全般';

    final Color softBadgeBg = Color.alphaBlend(
      accentColor.withValues(alpha: _softTintAlpha),
      AppColors.cardBg,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: AppStyles.displayItemDecoration,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Transform.translate(
            offset: const Offset(0, -1.0),
            child: Container(
              width: _badgeBoxSize,
              height: _badgeBoxSize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: softBadgeBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(badgeIcon, color: accentColor, size: _badgeIconSize),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3.5,
                  ),
                  decoration: BoxDecoration(
                    color: softBadgeBg,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(pillIcon, size: 13.5, color: accentColor),
                      const SizedBox(width: 4),
                      Text(
                        pillText,
                        style: TextStyle(
                          color: accentColor,
                          fontWeight: FontWeight.w700,
                          fontSize: AppStyles.fontCaption,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  item.content,
                  style: const TextStyle(
                    fontSize: AppStyles.fontBody,
                    height: 1.45,
                    color: AppColors.primaryDark,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.schedule_rounded,
                      size: 13,
                      color: AppColors.slateSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      item.createdAt,
                      style: const TextStyle(
                        fontSize: AppStyles.fontCaption,
                        color: AppColors.slatePrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          NoteActionMenuButton(
            accentColor: accentColor,
            onEdit: onEdit,
            onDelete: () => _confirmDelete(context),
          ),
        ],
      ),
    );
  }
}