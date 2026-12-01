import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Yuvarlak avatar. Görsel yoksa (ya da yüklenemezse) adın baş harfi.
class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    required this.initial,
    this.imageUrl,
    this.size = 48,
    this.onTap,
  });

  final String initial;
  final String? imageUrl;
  final double size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        initial,
        style: TextStyle(
          color: AppColors.onPrimary,
          fontSize: size * 0.42,
          fontWeight: FontWeight.w800,
        ),
      ),
    );

    final hasImage = imageUrl != null && imageUrl!.isNotEmpty;

    return Semantics(
      button: onTap != null,
      label: 'Profil',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: size,
          height: size,
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 1.5),
          ),
          child: ClipOval(
            child: ColoredBox(
              color: AppColors.primary,
              child: hasImage
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      width: size,
                      height: size,
                      errorBuilder: (_, _, _) => fallback,
                    )
                  : fallback,
            ),
          ),
        ),
      ),
    );
  }
}
