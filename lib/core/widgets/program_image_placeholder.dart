import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Program kartları için telifsiz geçici görsel: gradient + ikon.
/// Gerçek görseller Supabase Storage'a yüklendiğinde `imageUrl`
/// verilirse ağdan yüklenir, hata olursa yine placeholder gösterilir.
class ProgramImagePlaceholder extends StatelessWidget {
  const ProgramImagePlaceholder({
    super.key,
    required this.category,
    this.imageUrl,
    this.width = 110,
    this.height = 90,
    this.radius = AppRadius.md,
  });

  /// muscle_gain / fat_loss / general
  final String category;
  final String? imageUrl;
  final double width;
  final double height;
  final double radius;

  static ({List<Color> colors, IconData icon}) _styleFor(String category) =>
      switch (category) {
        'muscle_gain' => (
          colors: const [Color(0xFF0F4C5C), Color(0xFF1DE9B6)],
          icon: Icons.fitness_center_rounded,
        ),
        'fat_loss' => (
          colors: const [Color(0xFF5C1F2E), Color(0xFFFF7A3D)],
          icon: Icons.local_fire_department_rounded,
        ),
        _ => (
          colors: const [Color(0xFF1E2A6B), Color(0xFF4FC3F7)],
          icon: Icons.directions_run_rounded,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final style = _styleFor(category);
    final placeholder = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: style.colors,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -10,
            child: Icon(
              style.icon,
              size: height * 0.9,
              color: Colors.white.withValues(alpha: 0.12),
            ),
          ),
          Center(
            child: Icon(
              style.icon,
              size: height * 0.4,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: width,
        height: height,
        child: imageUrl == null || imageUrl!.isEmpty
            ? placeholder
            : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => placeholder,
              ),
      ),
    );
  }
}
