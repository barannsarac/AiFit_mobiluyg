import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// AIfit logosu: yatay dambıl + ortasında nabız çizgisi (ikonlarla çizilir)
/// ve altında "AIfit" yazısı ("AI" yeşil).
class AifitLogo extends StatelessWidget {
  const AifitLogo({
    super.key,
    this.iconSize = 96,
    this.fontSize = 44,
    this.showText = true,
  });

  final double iconSize;
  final double fontSize;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.headlineLarge?.copyWith(
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    );

    // Nabız çizgisinin dambıl çubuğundan ayrışması için arka plan
    // renginde "kontur" (gölgelerle).
    final outline = [
      for (final o in const [
        Offset(2, 0),
        Offset(-2, 0),
        Offset(0, 2),
        Offset(0, -2),
        Offset(2, 2),
        Offset(-2, -2),
        Offset(2, -2),
        Offset(-2, 2),
      ])
        Shadow(color: AppColors.background, offset: o * (iconSize / 96)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            colors: [AppColors.primary, AppColors.primaryDark],
          ).createShader(rect),
          child: SizedBox(
            width: iconSize * 1.25,
            height: iconSize * 0.8,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                // Material ikonu çapraz durur; -45° döndürerek yatay yap.
                Transform.rotate(
                  angle: -math.pi / 4,
                  child: Icon(
                    Icons.fitness_center_rounded,
                    size: iconSize,
                    color: Colors.white,
                  ),
                ),
                Icon(
                  Icons.show_chart_rounded,
                  size: iconSize * 0.48,
                  color: Colors.white,
                  shadows: outline,
                ),
              ],
            ),
          ),
        ),
        if (showText) ...[
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'AI',
                  style: style?.copyWith(color: AppColors.primary),
                ),
                TextSpan(text: 'fit', style: style),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
