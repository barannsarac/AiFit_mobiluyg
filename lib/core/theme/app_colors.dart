import 'package:material_ui/material_ui.dart';

/// AIfit renk paleti (koyu lacivert + neon mint).
abstract final class AppColors {
  // Arka planlar
  static const Color background = Color(0xFF0B1220);
  static const Color backgroundDeep = Color(0xFF070C16);
  static const Color surface = Color(0xFF131C2B); // kartlar
  static const Color surfaceLight = Color(
    0xFF1B2638,
  ); // kart içi kutular, pasif çip
  static const Color border = Color(0xFF243146);
  static const Color navBar = Color(0xFF0E1625);

  // Vurgu
  static const Color primary = Color(0xFF1DE9B6);
  static const Color primaryDark = Color(0xFF14B890);
  static const Color onPrimary = Color(0xFF04201A);
  static const Color primaryMuted = Color(0x331DE9B6); // %20 opak

  // Metinler
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF8E9AB0);
  static const Color textMuted = Color(0xFF5D6A80);

  // Makrolar
  static const Color protein = Color(0xFF1DE9B6);
  static const Color proteinEnd = Color(0xFF2F80ED);
  static const Color carb = Color(0xFFFF9F43);
  static const Color carbEnd = Color(0xFFFF5252);
  static const Color fat = Color(0xFFFFB648);
  static const Color fatEnd = Color(0xFFFF7A3D);

  // Diğer
  static const Color water = Color(0xFF4FC3F7);
  static const Color calorie = Color(0xFFFF7A3D);
  static const Color success = Color(0xFF1DE9B6);
  static const Color error = Color(0xFFFF5C6C);
  static const Color warning = Color(0xFFFFC145);
  static const Color premium = Color(0xFFFFC145);

  static const LinearGradient proteinGradient = LinearGradient(
    colors: [protein, proteinEnd],
  );
  static const LinearGradient carbGradient = LinearGradient(
    colors: [carb, carbEnd],
  );
  static const LinearGradient fatGradient = LinearGradient(
    colors: [fat, fatEnd],
  );
}
