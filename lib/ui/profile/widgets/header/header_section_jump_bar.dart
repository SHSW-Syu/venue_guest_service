import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/theme/app_styles.dart';

/// 顧客詳細画面の5セクション連動スライド式ジャンプタブバー（ClipPath 2層白文字反転アニメーション）
class HeaderSectionJumpBar extends StatefulWidget {
  final int activeIndex;
  final Color themeColor;
  final ValueChanged<int> onSelectSection;

  const HeaderSectionJumpBar({
    super.key,
    required this.activeIndex,
    required this.themeColor,
    required this.onSelectSection,
  });

  @override
  State<HeaderSectionJumpBar> createState() => _HeaderSectionJumpBarState();
}

class _HeaderSectionJumpBarState extends State<HeaderSectionJumpBar>
    with SingleTickerProviderStateMixin {
  static const List<({String label, IconData icon})> _navItems = [
    (label: '基本情報', icon: Icons.badge_outlined),
    (label: 'サービス利用状況', icon: Icons.room_service_outlined),
    (label: '特別要望', icon: Icons.sticky_note_2_outlined),
    (label: 'フィードバック', icon: Icons.sms_outlined),
    (label: '参加履歴', icon: Icons.history_edu_outlined),
  ];

  static const Duration _animDuration = Duration(milliseconds: 380);
  static const Curve _animCurve = Curves.easeInOutCubic;
  static const double _topTrackGap = 2.5;
  static const double _tabHeight = 42.0;
  static const double _bottomBorderWidth = 1.5;
  static const double _barTotalHeight =
      _topTrackGap + _tabHeight + _bottomBorderWidth;
  static const double _collapsedTabWidth = 50.0;
  static const double _collapsedIconSize = 23.0;
  static const double _expandedIconSize = 19.5;
  static const double _tabGap = 6.0;
  static const double _horizontalPadding = 24.0;
  static const double _expandedSidePadding = 15.0;
  static const double _iconTextGap = 6.0;

  static const TextStyle _activeLabelStyle = TextStyle(
    fontSize: AppStyles.fontSub,
    fontWeight: FontWeight.w700,
    color: Colors.white,
    height: 1.0,
    letterSpacing: 0.2,
  );
  static const TextHeightBehavior _centeredTextBehavior = TextHeightBehavior(
    applyHeightToFirstAscent: false,
    applyHeightToLastDescent: false,
  );

  late final AnimationController _controller;
  late final Animation<double> _curvedAnim;
  late List<double> _startRatios;
  late List<double> _targetRatios;
  double _startCardIndex = 0.0;
  double _targetCardIndex = 0.0;
  int _fromIndex = 0;
  int _toIndex = 0;
  double? _startCardWidthOverride;
  List<double>? _lastExpandedWidths;

  static double _lerp(double a, double b, double t) => a + (b - a) * t;
  static double _restingCardLeftForIndex(double index) =>
      _horizontalPadding + index * (_collapsedTabWidth + _tabGap);

  @override
  void initState() {
    super.initState();
    final int initial = widget.activeIndex;
    _fromIndex = initial;
    _toIndex = initial;
    _startCardIndex = initial.toDouble();
    _targetCardIndex = initial.toDouble();
    _startRatios = List<double>.generate(
      _navItems.length,
      (i) => i == initial ? 1.0 : 0.0,
    );
    _targetRatios = List<double>.of(_startRatios);
    _controller = AnimationController(vsync: this, duration: _animDuration)
      ..value = 1.0;
    _curvedAnim = CurvedAnimation(parent: _controller, curve: _animCurve);
  }

  @override
  void didUpdateWidget(covariant HeaderSectionJumpBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeIndex != widget.activeIndex) {
      final double currentT = _curvedAnim.value;
      for (int i = 0; i < _navItems.length; i++) {
        _startRatios[i] = _lerp(_startRatios[i], _targetRatios[i], currentT);
        _targetRatios[i] = i == widget.activeIndex ? 1.0 : 0.0;
      }
      final List<double>? widths = _lastExpandedWidths;
      _startCardWidthOverride = widths != null
          ? _lerp(
              _startCardWidthOverride ?? widths[_fromIndex],
              widths[_toIndex],
              currentT,
            )
          : null;
      _startCardIndex = _lerp(_startCardIndex, _targetCardIndex, currentT);
      _targetCardIndex = widget.activeIndex.toDouble();
      _fromIndex = oldWidget.activeIndex;
      _toIndex = widget.activeIndex;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double _measureExpandedWidth(BuildContext context, String label) {
    final TextPainter painter = TextPainter(
      text: TextSpan(text: label, style: _activeLabelStyle),
      textHeightBehavior: _centeredTextBehavior,
      maxLines: 1,
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    return _expandedSidePadding * 2 +
        _expandedIconSize +
        _iconTextGap +
        painter.width;
  }

  @override
  Widget build(BuildContext context) {
    final List<double> expandedWidths = [
      for (final item in _navItems) _measureExpandedWidth(context, item.label),
    ];
    _lastExpandedWidths = expandedWidths;
    final Color bottomBorderColor = Color.alphaBlend(
      widget.themeColor.withValues(alpha: 0.28),
      AppColors.cardBg,
    );

    return Container(
      width: double.infinity,
      height: _barTotalHeight,
      padding: const EdgeInsets.only(top: _topTrackGap),
      decoration: BoxDecoration(
        color: AppColors.cardBg,
        border: Border(
          bottom: BorderSide(
            color: bottomBorderColor,
            width: _bottomBorderWidth,
          ),
        ),
      ),
      child: AnimatedBuilder(
        animation: _curvedAnim,
        builder: (context, _) {
          final double t = _curvedAnim.value;
          final List<double> currentRatios = List<double>.generate(
            _navItems.length,
            (i) => _lerp(_startRatios[i], _targetRatios[i], t).clamp(0.0, 1.0),
          );
          final List<double> currentWidths = List<double>.generate(
            _navItems.length,
            (i) =>
                _lerp(_collapsedTabWidth, expandedWidths[i], currentRatios[i]),
          );
          final double cardLeft = _restingCardLeftForIndex(
            _lerp(_startCardIndex, _targetCardIndex, t),
          );
          final double startCardW =
              _startCardWidthOverride ?? expandedWidths[_fromIndex];
          final Rect activeCardRect = Rect.fromLTWH(
            cardLeft,
            0,
            _lerp(startCardW, expandedWidths[_toIndex], t),
            _tabHeight,
          );

          return Stack(
            alignment: Alignment.bottomLeft,
            children: [
              _buildTabRow(
                currentWidths: currentWidths,
                currentRatios: currentRatios,
                foregroundColor: AppColors.slatePrimary,
                isInteractive: true,
              ),
              Positioned.fromRect(
                rect: activeCardRect,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      color: widget.themeColor,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(10),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: widget.themeColor.withValues(alpha: 0.16),
                          blurRadius: 6,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: ClipPath(
                    clipper: _ActiveCardClipper(cardRect: activeCardRect),
                    child: _buildTabRow(
                      currentWidths: currentWidths,
                      currentRatios: currentRatios,
                      foregroundColor: Colors.white,
                      isInteractive: false,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabRow({
    required List<double> currentWidths,
    required List<double> currentRatios,
    required Color foregroundColor,
    required bool isInteractive,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _horizontalPadding),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (int i = 0; i < _navItems.length; i++) ...[
            if (i > 0) const SizedBox(width: _tabGap),
            _buildSingleTabSlot(
              index: i,
              currentWidth: currentWidths[i],
              expandRatio: currentRatios[i],
              foregroundColor: foregroundColor,
              isInteractive: isInteractive,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSingleTabSlot({
    required int index,
    required double currentWidth,
    required double expandRatio,
    required Color foregroundColor,
    required bool isInteractive,
  }) {
    final double iconSize = _lerp(
      _collapsedIconSize,
      _expandedIconSize,
      expandRatio,
    );
    final double iconLeft = _lerp(
      (_collapsedTabWidth - _collapsedIconSize) / 2.0,
      _expandedSidePadding,
      expandRatio,
    );

    final Widget slotContent = SizedBox(
      width: currentWidth,
      height: _tabHeight,
      child: ClipRect(
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              left: iconLeft,
              child: Icon(
                _navItems[index].icon,
                size: iconSize,
                color: foregroundColor,
              ),
            ),
            if (expandRatio > 0.01)
              Positioned(
                left: iconLeft + iconSize + _iconTextGap,
                child: Opacity(
                  opacity: expandRatio,
                  child: Text(
                    _navItems[index].label,
                    maxLines: 1,
                    softWrap: false,
                    style: _activeLabelStyle.copyWith(color: foregroundColor),
                    textHeightBehavior: _centeredTextBehavior,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    if (!isInteractive) return slotContent;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onSelectSection(index),
        child: slotContent,
      ),
    );
  }
}

class _ActiveCardClipper extends CustomClipper<Path> {
  final Rect cardRect;
  const _ActiveCardClipper({required this.cardRect});

  @override
  Path getClip(Size size) => Path()
    ..addRRect(
      RRect.fromRectAndCorners(
        cardRect,
        topLeft: const Radius.circular(10),
        topRight: const Radius.circular(10),
      ),
    );

  @override
  bool shouldReclip(covariant _ActiveCardClipper oldClipper) =>
      oldClipper.cardRect != cardRect;
}