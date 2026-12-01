import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Egzersiz / program görseli.
/// - `assets/...`  -> Image.asset (uygulamaya gömülü görsel)
/// - `http...`     -> Image.network (ör. Supabase Storage)
/// - boş / hatalı  -> kas grubuna göre ikonlu gradient placeholder
class ExerciseImage extends StatelessWidget {
  const ExerciseImage({
    super.key,
    required this.imageUrl,
    this.muscleGroup,
    this.width,
    this.height,
    this.radius = AppRadius.md,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final String? muscleGroup;
  final double? width;
  final double? height;
  final double radius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    final placeholder = _MusclePlaceholder(muscleGroup: muscleGroup);

    // Bellek için görseli gösterileceği boyutta çöz.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // (Genişlik verilmemiş ya da sonsuzsa — ör. double.infinity — çözme
    // boyutu sınırlanmaz.)
    final w = width;
    final cacheWidth = w == null || !w.isFinite ? null : (w * dpr).round();

    Widget image;
    if (url.startsWith('assets/')) {
      image = Image.asset(
        url,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => placeholder,
      );
    } else if (url.startsWith('http')) {
      image = Image.network(
        url,
        fit: fit,
        width: width,
        height: height,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => placeholder,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : placeholder,
      );
    } else {
      image = placeholder;
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(width: width, height: height, child: image),
    );
  }
}

class _MusclePlaceholder extends StatelessWidget {
  const _MusclePlaceholder({required this.muscleGroup});

  final String? muscleGroup;

  static ({Color color, IconData icon}) styleFor(
    String? group,
  ) => switch (group) {
    'Göğüs' => (
      color: AppColors.primaryDark,
      icon: Icons.fitness_center_rounded,
    ),
    'Sırt' => (color: AppColors.water, icon: Icons.rowing_rounded),
    'Bacak' => (color: AppColors.carb, icon: Icons.directions_run_rounded),
    'Omuz' => (
      color: AppColors.proteinEnd,
      icon: Icons.sports_gymnastics_rounded,
    ),
    'Biceps' ||
    'Triceps' ||
    'Kol' => (color: AppColors.fat, icon: Icons.sports_mma_rounded),
    'Karın' => (color: AppColors.warning, icon: Icons.self_improvement_rounded),
    _ => (color: AppColors.primary, icon: Icons.local_fire_department_rounded),
  };

  @override
  Widget build(BuildContext context) {
    final style = styleFor(muscleGroup);
    return LayoutBuilder(
      builder: (context, c) {
        final side = c.biggest.shortestSide.isFinite
            ? c.biggest.shortestSide
            : 80.0;
        return DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.surfaceLight,
                style.color.withValues(alpha: 0.85),
              ],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                right: -side * 0.1,
                bottom: -side * 0.1,
                child: Icon(
                  style.icon,
                  size: side * 0.9,
                  color: AppColors.textPrimary.withValues(alpha: 0.08),
                ),
              ),
              Center(
                child: Icon(
                  style.icon,
                  size: side * 0.4,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
