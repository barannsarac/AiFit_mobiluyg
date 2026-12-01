import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'app_card.dart';

/// İkon + başlık + değer içeren küçük kart
/// (ör. "Protein 95 / 130 g").
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.title,
    required this.value,
    this.unit,
    this.iconColor = AppColors.primary,
    this.onTap,
  });

  final IconData icon;
  final String title;

  /// Kalın gösterilen ana değer (ör. "95").
  final String value;

  /// Değerin yanında ince gösterilen kısım (ör. "/ 130 g").
  final String? unit;
  final Color iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 26),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            style: theme.bodyMedium?.copyWith(color: AppColors.textPrimary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text.rich(
            TextSpan(
              text: value,
              style: theme.titleLarge,
              children: [
                if (unit != null)
                  TextSpan(
                    text: ' $unit',
                    style: theme.bodyMedium?.copyWith(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
