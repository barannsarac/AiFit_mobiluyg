import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/widgets.dart';

/// Ana Sayfa yüklenirken gösterilen shimmer'lı iskelet.
class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    Widget card({required double height, required List<Widget> children}) {
      return AppCard(
        child: SizedBox(
          height: height,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: children,
          ),
        ),
      );
    }

    Widget statCard() => Expanded(
      child: card(
        height: 92,
        children: const [
          Center(child: SkeletonBox(width: 28, height: 28, radius: 8)),
          Center(child: SkeletonBox(width: 72, height: 12)),
          Center(child: SkeletonBox(width: 56, height: 18)),
        ],
      ),
    );

    return Shimmer(
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 190, height: 24),
                    SizedBox(height: AppSpacing.sm),
                    SkeletonBox(width: 240, height: 14),
                  ],
                ),
              ),
              SkeletonBox(width: 52, height: 52, shape: BoxShape.circle),
            ],
          ),
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 150, height: 14),
                      SizedBox(height: AppSpacing.lg),
                      SkeletonBox(width: 170, height: 28),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBox(height: 6),
                      SizedBox(height: AppSpacing.md),
                      SkeletonBox(width: 110, height: 14),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.lg),
                const SkeletonBox(
                  width: 92,
                  height: 92,
                  shape: BoxShape.circle,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              statCard(),
              const SizedBox(width: AppSpacing.md),
              statCard(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              statCard(),
              const SizedBox(width: AppSpacing.md),
              statCard(),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          card(
            height: 150,
            children: const [
              SkeletonBox(width: 140, height: 14),
              SkeletonBox(width: 230, height: 18),
              SkeletonBox(width: 120, height: 14),
              SkeletonBox(height: 48, radius: AppRadius.md),
            ],
          ),
        ],
      ),
    );
  }
}
