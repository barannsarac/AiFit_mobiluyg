import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Büyük değer + −/+ butonları + kaydırıcı ile sayı seçme kartı
/// (boy, kilo).
class ValueAdjustCard extends StatelessWidget {
  const ValueAdjustCard({
    super.key,
    required this.label,
    required this.icon,
    required this.value,
    required this.unit,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
  });

  final String label;
  final IconData icon;
  final double value;
  final String unit;
  final double min;
  final double max;
  final double step;
  final ValueChanged<double> onChanged;

  void _set(double v) {
    // Adıma yuvarla ve sınırla (kayan nokta hatalarını önler).
    final snapped = (v / step).round() * step;
    onChanged(double.parse(snapped.clamp(min, max).toStringAsFixed(1)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 22),
              const SizedBox(width: AppSpacing.sm),
              Text(label, style: theme.titleMedium),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              _RoundIconButton(
                icon: Icons.remove_rounded,
                tooltip: 'Azalt',
                onPressed: value > min ? () => _set(value - step) : null,
              ),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: Fmt.decimal(value),
                    style: theme.headlineLarge?.copyWith(fontSize: 40),
                    children: [
                      TextSpan(text: ' $unit', style: theme.titleMedium),
                    ],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              _RoundIconButton(
                icon: Icons.add_rounded,
                tooltip: 'Artır',
                onPressed: value < max ? () => _set(value + step) : null,
              ),
            ],
          ),
          Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: ((max - min) / step).round(),
            onChanged: _set,
          ),
        ],
      ),
    );
  }
}

class _RoundIconButton extends StatelessWidget {
  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppColors.surfaceLight,
        foregroundColor: AppColors.primary,
        disabledBackgroundColor: AppColors.surfaceLight,
        disabledForegroundColor: AppColors.textMuted,
      ),
      icon: Icon(icon),
    );
  }
}
