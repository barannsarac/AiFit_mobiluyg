import 'package:material_ui/material_ui.dart';
import 'package:percent_indicator/percent_indicator.dart';

import '../theme/app_colors.dart';

/// Kalori / yüzde için dairesel ilerleme halkası.
class CircularProgressRing extends StatelessWidget {
  const CircularProgressRing({
    super.key,
    required this.progress,
    this.size = 120,
    this.lineWidth = 10,
    this.center,
    this.color = AppColors.primary,
    this.backgroundColor = AppColors.surfaceLight,
    this.animate = true,
  });

  /// 0.0 - 1.0 arası; dışındaki değerler kırpılır.
  final double progress;
  final double size;
  final double lineWidth;
  final Widget? center;
  final Color color;
  final Color backgroundColor;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    return CircularPercentIndicator(
      radius: size / 2,
      lineWidth: lineWidth,
      percent: progress.clamp(0.0, 1.0),
      animation: animate,
      animationDuration: 900,
      animateFromLastPercent: true,
      circularStrokeCap: CircularStrokeCap.round,
      progressColor: color,
      backgroundColor: backgroundColor,
      center: center,
    );
  }
}
