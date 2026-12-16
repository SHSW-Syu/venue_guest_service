import 'package:material_ui/material_ui.dart';

/// 操作バー背面の方向付きフェザー展開グラデーション背景（ShaderMask 光学マスク）
class ControlGradientBackdrop extends StatelessWidget {
  final bool isActive;
  final bool fromRight;
  final List<Color> bgGradient;
  final List<Color> borderGradient;

  const ControlGradientBackdrop({
    super.key,
    required this.isActive,
    required this.fromRight,
    required this.bgGradient,
    required this.borderGradient,
  });

  static const Duration _backdropAnimDuration = Duration(milliseconds: 650);
  static const Duration _colorMorphDuration = Duration(milliseconds: 420);

  Shader _buildSoftEdgeShader(Rect bounds, double progress) {
    const double featherSpan = 1.15;
    final double head = progress * (1.0 + featherSpan);
    final double tail = head - featherSpan;

    const List<double> samplePoints = [0.0, 0.2, 0.4, 0.55, 0.7, 0.85, 1.0];
    final List<Color> colors = [];
    final List<double> stops = [];

    for (final t in samplePoints) {
      final double smoothT = t * t * (3.0 - 2.0 * t);
      final double alpha = (1.0 - smoothT).clamp(0.0, 1.0);
      final double pos = (tail + t * featherSpan).clamp(0.0, 1.0);

      colors.add(Colors.white.withValues(alpha: alpha));
      stops.add(pos);
    }

    return LinearGradient(
      begin: fromRight ? Alignment.centerRight : Alignment.centerLeft,
      end: fromRight ? Alignment.centerLeft : Alignment.centerRight,
      colors: colors,
      stops: stops,
    ).createShader(bounds);
  }

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: TweenAnimationBuilder<double>(
        duration: _backdropAnimDuration,
        curve: Curves.easeInOutCubic,
        tween: Tween<double>(begin: 0.0, end: isActive ? 1.0 : 0.0),
        builder: (context, progress, _) {
          if (progress <= 0.001) return const SizedBox.shrink();

          final Duration morphDuration = progress > 0.02
              ? _colorMorphDuration
              : Duration.zero;

          return ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (Rect bounds) =>
                _buildSoftEdgeShader(bounds, progress),
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedContainer(
                    duration: morphDuration,
                    curve: Curves.easeInOutSine,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: bgGradient,
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 2,
                  child: AnimatedContainer(
                    duration: morphDuration,
                    curve: Curves.easeInOutSine,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: borderGradient,
                        stops: const [0.0, 0.5, 1.0],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}