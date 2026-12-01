import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../profile/data/models/user_profile.dart';
import '../../application/nutrition_providers.dart';
import 'add_macros_sheet.dart';

Future<void> showEditGoalsSheet(BuildContext context, UserProfile? profile) {
  return showModalBottomSheet<void>(
    context: context,
    // Kök navigator: alt menü ve AI baloncuğunun da üstünde açılır.
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => _EditGoalsSheet(profile: profile),
  );
}

/// [min]–[max] aralığında tam sayı doğrulayıcısı.
String? Function(String?) _range(int min, int max, String unit) => (text) {
  final v = parseGrams(text ?? '');
  if (v == null || (text ?? '').trim().isEmpty) return 'Değer gir.';
  if (v < min || v > max) {
    return '${Fmt.integer(min)}–${Fmt.integer(max)} $unit';
  }
  return null;
};

class _EditGoalsSheet extends ConsumerStatefulWidget {
  const _EditGoalsSheet({required this.profile});

  final UserProfile? profile;

  @override
  ConsumerState<_EditGoalsSheet> createState() => _EditGoalsSheetState();
}

class _EditGoalsSheetState extends ConsumerState<_EditGoalsSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _calories = TextEditingController(
    text: '${widget.profile?.dailyCalorieGoal ?? 2000}',
  );
  late final _protein = TextEditingController(
    text: '${widget.profile?.proteinGoalG ?? 120}',
  );
  late final _carb = TextEditingController(
    text: '${widget.profile?.carbGoalG ?? 250}',
  );
  late final _fat = TextEditingController(
    text: '${widget.profile?.fatGoalG ?? 60}',
  );
  late final _water = TextEditingController(
    text: '${widget.profile?.waterGoalMl ?? 2500}',
  );
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_calories, _protein, _carb, _fat, _water]) {
      c.dispose();
    }
    super.dispose();
  }

  int _int(TextEditingController c) => (parseGrams(c.text) ?? 0).round();

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(nutritionActionsProvider)
          .updateGoals(
            calories: _int(_calories),
            proteinG: _int(_protein),
            carbG: _int(_carb),
            fatG: _int(_fat),
            waterMl: _int(_water),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kaydedilemedi: ${friendlyErrorMessage(e)}')),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Günlük Hedefler', style: theme.headlineSmall),
                const SizedBox(height: AppSpacing.lg),
                GramField(
                  controller: _calories,
                  label: 'Kalori',
                  suffix: 'kcal',
                  validator: _range(1000, 6000, 'kcal'),
                ),
                const SizedBox(height: AppSpacing.md),
                GramField(
                  controller: _protein,
                  label: 'Protein',
                  validator: _range(0, 500, 'g'),
                ),
                const SizedBox(height: AppSpacing.md),
                GramField(
                  controller: _carb,
                  label: 'Karbonhidrat',
                  validator: _range(0, 900, 'g'),
                ),
                const SizedBox(height: AppSpacing.md),
                GramField(
                  controller: _fat,
                  label: 'Yağ',
                  validator: _range(0, 300, 'g'),
                ),
                const SizedBox(height: AppSpacing.md),
                GramField(
                  controller: _water,
                  label: 'Su',
                  suffix: 'ml',
                  validator: _range(500, 8000, 'ml'),
                ),
                const SizedBox(height: AppSpacing.xl),
                PrimaryButton(
                  label: 'Kaydet',
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
