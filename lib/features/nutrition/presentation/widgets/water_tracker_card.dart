import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';

/// Su takibi: bardak sayacı (ya da çok bardak varsa dairesel gösterge),
/// +250 / +500 / − butonları ve hedefe ulaşınca kutlama.
class WaterTrackerCard extends StatefulWidget {
  const WaterTrackerCard({
    super.key,
    required this.totalMl,
    required this.goalMl,
    required this.canRemove,
    required this.busy,
    required this.onAdd,
    required this.onRemoveLast,
    this.allowCelebration = true,
  });

  final int totalMl;
  final int goalMl;
  final bool canRemove;
  final bool busy;
  final ValueChanged<int> onAdd;
  final VoidCallback onRemoveLast;

  /// Tarih değişip veri yeniden yüklenirken false; böylece yalnızca kullanıcı
  /// su eklediğinde hedefe ulaşma kutlaması oynar.
  final bool allowCelebration;

  static const glassMl = 250;

  /// Bundan fazla bardak varsa ikon yerine dairesel gösterge kullanılır.
  static const maxGlassIcons = 16;

  @override
  State<WaterTrackerCard> createState() => _WaterTrackerCardState();
}

class _WaterTrackerCardState extends State<WaterTrackerCard> {
  /// Hedefe az önce ulaşıldıysa tik animasyonu oynatılır.
  bool _celebrate = false;

  bool get _reached => widget.goalMl > 0 && widget.totalMl >= widget.goalMl;

  @override
  void didUpdateWidget(WaterTrackerCard old) {
    super.didUpdateWidget(old);
    final wasReached = old.goalMl > 0 && old.totalMl >= old.goalMl;
    if (!wasReached && _reached && old.allowCelebration) {
      _celebrate = true;
      HapticFeedback.heavyImpact();
    } else if (!_reached) {
      _celebrate = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final glasses = widget.goalMl <= 0
        ? 0
        : (widget.goalMl / WaterTrackerCard.glassMl).ceil();
    final filled = widget.totalMl ~/ WaterTrackerCard.glassMl;
    final progress = widget.goalMl <= 0 ? 0.0 : widget.totalMl / widget.goalMl;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.water_drop_rounded, color: AppColors.water),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text('Su Takibi', style: theme.titleMedium)),
              Text.rich(
                TextSpan(
                  text: Fmt.litersFromMl(widget.totalMl),
                  style: theme.titleMedium?.copyWith(color: AppColors.water),
                  children: [
                    TextSpan(
                      text: ' / ${Fmt.litersFromMl(widget.goalMl)} L',
                      style: theme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (glasses > 0 && glasses <= WaterTrackerCard.maxGlassIcons)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < glasses; i++)
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, a) =>
                        ScaleTransition(scale: a, child: child),
                    child: Icon(
                      Icons.local_drink_rounded,
                      key: ValueKey(i < filled),
                      size: 30,
                      color: i < filled
                          ? AppColors.water
                          : AppColors.surfaceLight,
                    ),
                  ),
              ],
            )
          else
            Center(
              child: CircularProgressRing(
                progress: progress,
                size: 120,
                lineWidth: 10,
                color: AppColors.water,
                center: Text(
                  '%${(progress * 100).round()}',
                  style: theme.titleLarge,
                ),
              ),
            ),
          if (_reached) ...[
            const SizedBox(height: AppSpacing.lg),
            _GoalReached(animate: _celebrate),
          ],
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(
                child: _WaterButton(
                  label: '+250 ml',
                  onPressed: widget.busy ? null : () => widget.onAdd(250),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _WaterButton(
                  label: '+500 ml',
                  onPressed: widget.busy ? null : () => widget.onAdd(500),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox.square(
                dimension: 48,
                child: IconButton.outlined(
                  tooltip: 'Son su girişini geri al',
                  onPressed: widget.busy || !widget.canRemove
                      ? null
                      : widget.onRemoveLast,
                  style: IconButton.styleFrom(
                    side: const BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                  icon: const Icon(Icons.remove_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterButton extends StatelessWidget {
  const _WaterButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        foregroundColor: AppColors.water,
        side: BorderSide(color: AppColors.water.withValues(alpha: 0.5)),
      ),
      child: Text(label),
    );
  }
}

/// Hedefe ulaşıldı: yeşil tik (ilk ulaşışta büyüyerek gelir) + mesaj.
class _GoalReached extends StatelessWidget {
  const _GoalReached({required this.animate});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: animate ? 0 : 1, end: 1),
      duration: const Duration(milliseconds: 700),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppColors.primaryMuted,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Günlük su hedefine ulaştın! 💧',
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: AppColors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
