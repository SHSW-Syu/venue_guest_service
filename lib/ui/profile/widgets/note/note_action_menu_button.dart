import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 要望・フィードバックカード右上の「…」ボタン左隣へ横展開するアクションメニュー
class NoteActionMenuButton extends StatefulWidget {
  final Color accentColor;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const NoteActionMenuButton({
    super.key,
    required this.accentColor,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  State<NoteActionMenuButton> createState() => _NoteActionMenuButtonState();
}

class _NoteActionMenuButtonState extends State<NoteActionMenuButton>
    with SingleTickerProviderStateMixin {
  static const double _triggerWidth = 30.0;
  static const double _triggerHeight = 26.0;
  static const double _menuWidth = 132.0;
  static const Duration _openDuration = Duration(milliseconds: 180);
  static const Duration _closeDuration = Duration(milliseconds: 140);

  final OverlayPortalController _portalController = OverlayPortalController();
  final LayerLink _anchorLink = LayerLink();

  late final AnimationController _animController;
  late final Animation<double> _fadeAnim;
  late final Animation<double> _scaleAnim;
  late final Animation<Offset> _slideAnim;

  bool _isTriggerHovered = false;

  bool get _isMenuActive =>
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
    _scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(_fadeAnim);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.06, 0.0),
      end: Offset.zero,
    ).animate(_fadeAnim);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _toggleMenu() {
    if (!_portalController.isShowing) {
      setState(() => _portalController.show());
      _animController.forward(from: 0.0);
    } else {
      _closeMenu();
    }
  }

  void _closeMenu({VoidCallback? onClosedAction}) {
    if (!_portalController.isShowing) return;
    setState(() {});
    _animController.reverse().then((_) {
      if (mounted &&
          _animController.isDismissed &&
          _portalController.isShowing) {
        setState(() => _portalController.hide());
      }
      onClosedAction?.call();
    });
  }

  void _setTriggerHovered(bool hovered) =>
      setState(() => _isTriggerHovered = hovered);

  @override
  Widget build(BuildContext context) {
    final bool isOpen = _isMenuActive;
    final Color triggerBg = isOpen
        ? Color.alphaBlend(
            widget.accentColor.withValues(alpha: 0.13),
            AppColors.cardBg,
          )
        : (_isTriggerHovered
              ? Color.alphaBlend(
                  widget.accentColor.withValues(alpha: 0.07),
                  AppColors.cardBg,
                )
              : Colors.transparent);

    final Color triggerIconColor = isOpen || _isTriggerHovered
        ? widget.accentColor
        : AppColors.slatePrimary;

    return OverlayPortal(
      controller: _portalController,
      overlayChildBuilder: (_) => _buildOverlayMenu(),
      child: CompositedTransformTarget(
        link: _anchorLink,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => _setTriggerHovered(true),
          onExit: (_) => _setTriggerHovered(false),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleMenu,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              curve: Curves.easeOut,
              width: _triggerWidth,
              height: _triggerHeight,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: triggerBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isOpen
                      ? Color.alphaBlend(
                          widget.accentColor.withValues(alpha: 0.28),
                          AppColors.cardBg,
                        )
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                Icons.more_horiz_rounded,
                size: 20,
                color: triggerIconColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayMenu() {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: _closeMenu,
            child: const ColoredBox(color: Colors.transparent),
          ),
        ),
        CompositedTransformFollower(
          link: _anchorLink,
          showWhenUnlinked: false,
          targetAnchor: Alignment.topLeft,
          followerAnchor: Alignment.topRight,
          offset: const Offset(-6, -2),
          child: FadeTransition(
            opacity: _fadeAnim,
            child: SlideTransition(
              position: _slideAnim,
              child: ScaleTransition(
                scale: _scaleAnim,
                alignment: Alignment.topRight,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: _menuWidth,
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: AppColors.cardBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderLight),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.12),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _MenuActionTile(
                          icon: Icons.edit_outlined,
                          label: '編集する',
                          foregroundColor: widget.accentColor,
                          iconColor: widget.accentColor,
                          hoverTint: widget.accentColor,
                          onTap: () =>
                              _closeMenu(onClosedAction: widget.onEdit),
                        ),
                        const SizedBox(height: 2),
                        _MenuActionTile(
                          icon: Icons.delete_outline_rounded,
                          label: '削除する',
                          foregroundColor: AppColors.slatePrimary,
                          iconColor: AppColors.slateSecondary,
                          hoverTint: AppColors.slateSecondary,
                          onTap: () =>
                              _closeMenu(onClosedAction: widget.onDelete),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MenuActionTile extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color foregroundColor;
  final Color iconColor;
  final Color hoverTint;
  final VoidCallback onTap;

  const _MenuActionTile({
    required this.icon,
    required this.label,
    required this.foregroundColor,
    required this.iconColor,
    required this.hoverTint,
    required this.onTap,
  });

  @override
  State<_MenuActionTile> createState() => _MenuActionTileState();
}

class _MenuActionTileState extends State<_MenuActionTile> {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final Color bg = _isPressed
        ? Color.alphaBlend(
            widget.hoverTint.withValues(alpha: 0.14),
            AppColors.cardBg,
          )
        : (_isHovered
              ? Color.alphaBlend(
                  widget.hoverTint.withValues(alpha: 0.08),
                  AppColors.cardBg,
                )
              : AppColors.cardBg);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _isPressed = true),
        onTapUp: (_) => setState(() => _isPressed = false),
        onTapCancel: () => setState(() => _isPressed = false),
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 16.5, color: widget.iconColor),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: TextStyle(
                  fontSize: AppStyles.fontSub,
                  fontWeight: FontWeight.w600,
                  color: widget.foregroundColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}