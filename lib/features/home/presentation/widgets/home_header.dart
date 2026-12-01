import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profile/data/models/user_profile.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.profile,
    required this.onAvatarTap,
  });

  final UserProfile? profile;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final name = profile?.firstName ?? 'Sporcu';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Merhaba, $name 👋',
                style: theme.headlineSmall?.copyWith(fontSize: 24),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Hedeflerine bir adım daha yaklaştın!',
                style: theme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        UserAvatar(
          initial: profile?.initial ?? '?',
          imageUrl: profile?.avatarUrl,
          size: 52,
          onTap: onAvatarTap,
        ),
      ],
    );
  }
}
