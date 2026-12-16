import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// フィールドと完全同幅で直下へ展開し、選択中項目をテーマカラー背景で強調するサービス選択バー
class NoteServiceSelector extends StatefulWidget {
  final String selectedService;
  final Map<String, Map<String, dynamic>> inventoryMap;
  final Color accentColor;
  final VoidCallback? onBeforeOpen;
  final ValueChanged<String> onChanged;

  const NoteServiceSelector({
    super.key,
    required this.selectedService,
    required this.inventoryMap,
    required this.accentColor,
    this.onBeforeOpen,
    required this.onChanged,
  });

  @override
  State<NoteServiceSelector> createState() => _NoteServiceSelectorState();
}

class _NoteServiceSelectorState extends State<NoteServiceSelector>
    with SingleTickerProviderStateMixin {
  static const double _fieldRadius = 12.0;
  static const double _badgeBoxSize = 38.0;
  static const double _badgeIconSize = 21.0;
  static const Duration _openDuration = Duration(milliseconds: 190);
  static const Duration _closeDuration = Duration(milliseconds: 150);

  final OverlayPortalController _portalController = OverlayPortalController();
  final LayerLink _anchorLink = LayerLink();

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;

  double _measuredWidth = 280.0;
  bool _isTriggerPressed = false;
  String? _pressedOptionKey;

  bool get _isDropdownActive =>
      _portalController.isShowing &&
      _animController.status != AnimationStatus.reverse &&
      _animController.status != AnimationStatus.dismissed;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: _openDuration,
      reverseDuration: _closeDuration,
    );
    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    _scaleAnim = Tween<double>(begin: 0.97, end: 1.0).animate(_fadeAnim);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  IconData _getServiceIcon(String serviceKey) => switch (serviceKey) {
    'Champagne' => Icons.wine_bar_outlined,
    'Snack' => Icons.local_cafe_outlined,
    'Gift' => Icons.card_giftcard_outlined,
    _ => Icons.room_service_outlined,
  };

  String _getServiceLabel(String serviceKey) {
    final Object? raw = widget.inventoryMap[serviceKey]?['label'];
    return (raw is String && raw.isNotEmpty) ? raw : serviceKey;
  }

  void _toggleDropdown() {
    if (!_portalController.isShowing) {
      widget.onBeforeOpen?.call();
      final RenderObject? renderObj = context.findRenderObject();
      if (renderObj is RenderBox && renderObj.hasSize) {
        _measuredWidth = renderObj.size.width;
      }
      setState(() => _portalController.show());
      _animController.forward(from: 0.0);
    } else {
      _closeDropdown();
    }
  }

  void _closeDropdown() {
    if (!_portalController.isShowing) return;
    _pressedOptionKey = null;
    setState(() {});
    _animController.reverse().then((_) {
      if (mounted &&
          _animController.isDismissed &&
          _portalController.isShowing) {
        setState(() => _portalController.hide());
      }
    });
  }

  void _selectItem(String key) {
    widget.onChanged(key);
    _closeDropdown();
  }

  void _setPressedOption(String? key) {
    if (_pressedOptionKey == key) return;
    setState(() => _pressedOptionKey = key);
  }

  @override
  Widget build(BuildContext context) {
    final bool isOpen = _isDropdownActive;
    final Color borderColor = isOpen
        ? widget.accentColor
        : (_isTriggerPressed
              ? Color.alphaBlend(
                  widget.accentColor.withValues(alpha: 0.45),
                  AppColors.cardBg,
                )
              : AppColors.borderLight);
    final Color bgColor = isOpen
        ? AppColors.cardBg
        : (_isTriggerPressed
              ? Color.alphaBlend(
                  widget.accentColor.withValues(alpha: 0.06),
                  AppColors.subSurfaceBg,
                )
              : AppColors.subSurfaceBg);
    final Color softIconBg = Color.alphaBlend(
      widget.accentColor.withValues(alpha: 0.11),
      AppColors.cardBg,
    );

    return OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: (_) => _buildDropdownOverlay(),
      child: CompositedTransformTarget(
        link: _anchorLink,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => setState(() => _isTriggerPressed = true),
            onTapUp: (_) => setState(() => _isTriggerPressed = false),
            onTapCancel: () => setState(() => _isTriggerPressed = false),
            onTap: _toggleDropdown,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(_fieldRadius),
                border: Border.all(
                  color: borderColor,
                  width: isOpen ? 1.4 : 1.0,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: _badgeBoxSize,
                    height: _badgeBoxSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: softIconBg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getServiceIcon(widget.selectedService),
                      size: _badgeIconSize,
                      color: widget.accentColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '対象サービス項目',
                          style: TextStyle(
                            fontSize: AppStyles.fontCaption,
                            fontWeight: FontWeight.w600,
                            height: 1.2,
                            color: AppColors.slatePrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _getServiceLabel(widget.selectedService),
                          style: const TextStyle(
                            fontSize: AppStyles.fontBody,
                            fontWeight: FontWeight.w700,
                            height: 1.3,
                            color: AppColors.primaryDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: isOpen ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOutCubic,
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 22,
                      color: isOpen
                          ? widget.accentColor
                          : AppColors.slatePrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdownOverlay() {
    final entries = widget.inventoryMap.entries.toList();
    final Color menuBorder = Color.alphaBlend(
      widget.accentColor.withValues(alpha: 0.28),
      AppColors.cardBg,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _closeDropdown,
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
        CompositedTransformFollower(
          link: _anchorLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.bottomLeft,
          followerAnchor: Alignment.topLeft,
          offset: const Offset(0, 5),
          child: FadeTransition(
            opacity: _fadeAnim,
            child: ScaleTransition(
              scale: _scaleAnim,
              alignment: Alignment.topCenter,
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: _measuredWidth,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: AppColors.cardBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: menuBorder),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.13),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (int i = 0; i < entries.length; i++) ...[
                        if (i > 0) const SizedBox(height: 3),
                        _buildOptionRow(
                          serviceKey: entries[i].key,
                          label: '${entries[i].value['label']}',
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionRow({required String serviceKey, required String label}) {
    final bool sel = serviceKey == widget.selectedService;
    final bool pressed = _pressedOptionKey == serviceKey;
    final Color fg = sel ? widget.accentColor : AppColors.primaryDark;
    final Color bg = sel || pressed
        ? Color.alphaBlend(
            widget.accentColor.withValues(alpha: sel ? 0.13 : 0.08),
            AppColors.cardBg,
          )
        : AppColors.cardBg;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _setPressedOption(serviceKey),
        onTapUp: (_) => _setPressedOption(null),
        onTapCancel: () => _setPressedOption(null),
        onTap: () => _selectItem(serviceKey),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8.5),
          ),
          child: Row(
            children: [
              Icon(
                _getServiceIcon(serviceKey),
                size: 19,
                color: sel ? widget.accentColor : AppColors.slatePrimary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: AppStyles.fontSub,
                    fontWeight: sel ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
              if (sel) Icon(Icons.check_rounded, size: 18, color: fg),
            ],
          ),
        ),
      ),
    );
  }
}