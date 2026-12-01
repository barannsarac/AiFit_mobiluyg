import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/notifications/notification_providers.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/fitness_calculator.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../nutrition/presentation/widgets/add_macros_sheet.dart';
import '../data/models/user_profile.dart';
import '../data/profile_repository.dart';

class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Hedeflerim')),
      body: profile.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: ErrorRetry(
              error: e,
              onRetry: () => ref.invalidate(currentProfileProvider),
            ),
          ),
        ),
        data: (p) => p == null
            ? const Center(child: Text('Profil bulunamadı.'))
            : _GoalsForm(profile: p),
      ),
    );
  }
}

/// [min]–[max] aralığında tam sayı doğrulayıcısı.
String? Function(String?) _intRange(int min, int max, String unit) => (text) {
  final v = parseGrams(text ?? '');
  if (v == null || (text ?? '').trim().isEmpty) return 'Değer gir.';
  if (v < min || v > max) {
    return '${Fmt.integer(min)}–${Fmt.integer(max)} $unit';
  }
  return null;
};

class _GoalsForm extends ConsumerStatefulWidget {
  const _GoalsForm({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_GoalsForm> createState() => _GoalsFormState();
}

class _GoalsFormState extends ConsumerState<_GoalsForm> {
  static const _dayOptions = [2, 3, 4, 5, 6, 7];

  final _formKey = GlobalKey<FormState>();
  late FitnessGoal _goal = widget.profile.goal ?? FitnessGoal.general;
  late FitnessLevel _level = widget.profile.level ?? FitnessLevel.beginner;
  late int _days = widget.profile.weeklyWorkoutGoal.clamp(2, 7);

  late final _calories = TextEditingController(
    text: '${widget.profile.dailyCalorieGoal ?? 2000}',
  );
  late final _protein = TextEditingController(
    text: '${widget.profile.proteinGoalG ?? 120}',
  );
  late final _carb = TextEditingController(
    text: '${widget.profile.carbGoalG ?? 250}',
  );
  late final _fat = TextEditingController(
    text: '${widget.profile.fatGoalG ?? 60}',
  );
  late final _water = TextEditingController(
    text: '${widget.profile.waterGoalMl ?? 2500}',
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

  void _autoCalculate() {
    final p = widget.profile;
    if (p.gender == null ||
        p.birthDate == null ||
        p.heightCm == null ||
        p.weightKg == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Otomatik hesaplama için önce Kişisel Bilgiler\'de cinsiyet, '
            'doğum tarihi, boy ve kilonu gir.',
          ),
        ),
      );
      return;
    }
    final g = FitnessCalculator.calculateGoals(
      gender: p.gender!,
      birthDate: p.birthDate!,
      heightCm: p.heightCm!,
      weightKg: p.weightKg!,
      goal: _goal,
      workoutDaysPerWeek: _days,
    );
    setState(() {
      _calories.text = '${g.calories}';
      _protein.text = '${g.proteinG}';
      _carb.text = '${g.carbG}';
      _fat.text = '${g.fatG}';
      _water.text = '${g.waterMl}';
    });
    _formKey.currentState?.validate();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Hedefler hesaplandı. İstersen düzenleyip kaydet.'),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(profileRepositoryProvider)
          .updateGoals(
            userId,
            goal: _goal,
            level: _level,
            weeklyWorkoutGoal: _days,
            nutrition: NutritionGoals(
              calories: _int(_calories),
              proteinG: _int(_protein),
              carbG: _int(_carb),
              fatG: _int(_fat),
              waterMl: _int(_water),
            ),
          );
      // Ana Sayfa / Beslenme profili izler; hatırlatıcılar su hedefini kullanır.
      ref.invalidate(currentProfileProvider);
      await ref.read(currentProfileProvider.future);
      await ref.read(reminderSyncProvider).sync();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Hedeflerin kaydedildi')));
      context.pop();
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
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Text('Hedef', style: theme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          FilterChipRow(
            padding: EdgeInsets.zero,
            labels: [for (final g in FitnessGoal.values) g.label],
            selectedIndex: _goal.index,
            onSelected: (i) => setState(() => _goal = FitnessGoal.values[i]),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Seviye', style: theme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          FilterChipRow(
            padding: EdgeInsets.zero,
            labels: [for (final l in FitnessLevel.values) l.label],
            selectedIndex: _level.index,
            onSelected: (i) => setState(() => _level = FitnessLevel.values[i]),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Haftalık antrenman', style: theme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          FilterChipRow(
            padding: EdgeInsets.zero,
            labels: [for (final d in _dayOptions) '$d gün'],
            selectedIndex: _dayOptions.indexOf(_days),
            onSelected: (i) => setState(() => _days = _dayOptions[i]),
          ),
          const SizedBox(height: AppSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text('Günlük Hedefler', style: theme.titleMedium),
              ),
              TextButton.icon(
                onPressed: _autoCalculate,
                icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                label: const Text('Otomatik Hesapla'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          GramField(
            controller: _calories,
            label: 'Kalori',
            suffix: 'kcal',
            validator: _intRange(1000, 6000, 'kcal'),
          ),
          const SizedBox(height: AppSpacing.md),
          GramField(
            controller: _protein,
            label: 'Protein',
            validator: _intRange(0, 500, 'g'),
          ),
          const SizedBox(height: AppSpacing.md),
          GramField(
            controller: _carb,
            label: 'Karbonhidrat',
            validator: _intRange(0, 900, 'g'),
          ),
          const SizedBox(height: AppSpacing.md),
          GramField(
            controller: _fat,
            label: 'Yağ',
            validator: _intRange(0, 300, 'g'),
          ),
          const SizedBox(height: AppSpacing.md),
          GramField(
            controller: _water,
            label: 'Su',
            suffix: 'ml',
            validator: _intRange(500, 8000, 'ml'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Otomatik hesaplama: Mifflin-St Jeor + haftalık antrenman günü; '
            'yağ yakmada −400, kas kazanımında +300 kcal.',
            style: theme.bodySmall?.copyWith(color: AppColors.textMuted),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: 'Kaydet', isLoading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
