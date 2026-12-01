import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// İnce yatay makro barı: "Protein ......... 100 / 130 g".
class MacroProgressBar extends StatelessWidget {
  const MacroProgressBar({
    super.key,
    required this.label,
    required this.current,
    required this.goal,
    this.unit = 'g',
    this.gradient = AppColors.proteinGradient,
    this.height = 6,
  });

  final String label;
  final num current;
  final num goal;
  final String unit;
  final Gradient gradient;
  final double height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final ratio = goal <= 0 ? 0.0 : (current / goal).clamp(0.0, 1.0).toDouble();
    // Hedef aşıldıysa bar dolu kalır, değer turuncu görünür.
    final over = goal > 0 && current > goal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text(label, style: theme.titleSmall)),
            Text(
              '${_fmt(current)} / ${_fmt(goal)} $unit',
              style: theme.bodyMedium?.copyWith(
                color: over ? AppColors.calorie : AppColors.textPrimary,
                fontWeight: over ? FontWeight.w700 : null,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: SizedBox(
            width: double.infinity, // bar her zaman tam genişlikte
            height: height,
            child: Stack(
              children: [
                const Positioned.fill(
                  child: ColoredBox(color: AppColors.surfaceLight),
                ),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: ratio),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) => FractionallySizedBox(
                    widthFactor: value,
                    heightFactor: 1,
                    alignment: Alignment.centerLeft,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: gradient,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Türkçe biçim: 1.250, 95,5
  static String _fmt(num v) => Fmt.decimal(v);
}
