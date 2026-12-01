import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// Her onboarding adımının ortak düzeni: başlık, açıklama, içerik.
class StepLayout extends StatelessWidget {
  const StepLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.lg,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      children: [
        Text(title, style: theme.headlineMedium),
        const SizedBox(height: AppSpacing.sm),
        Text(subtitle, style: theme.bodyMedium),
        const SizedBox(height: AppSpacing.xl),
        ...children,
      ],
    );
  }
}
