import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/fitness_enums.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/date_ranges.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/utils/fitness_calculator.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../../home/application/home_providers.dart';
import '../../progress/application/progress_providers.dart';
import '../../progress/data/weight_repository.dart';
import '../../progress/presentation/widgets/body_sheets.dart';
import '../data/models/user_profile.dart';
import '../data/profile_repository.dart';

class PersonalInfoScreen extends ConsumerWidget {
  const PersonalInfoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Kişisel Bilgiler')),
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
            : _PersonalInfoForm(profile: p),
      ),
    );
  }
}

class _PersonalInfoForm extends ConsumerStatefulWidget {
  const _PersonalInfoForm({required this.profile});

  final UserProfile profile;

  @override
  ConsumerState<_PersonalInfoForm> createState() => _PersonalInfoFormState();
}

class _PersonalInfoFormState extends ConsumerState<_PersonalInfoForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.fullName ?? '');
  late final _height = TextEditingController(
    text: widget.profile.heightCm == null
        ? ''
        : '${widget.profile.heightCm!.round()}',
  );
  late final _weight = TextEditingController(
    text: widget.profile.weightKg == null
        ? ''
        : Fmt.decimal(widget.profile.weightKg!),
  );
  late DateTime? _birthDate = widget.profile.birthDate;
  late Gender? _gender = widget.profile.gender;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    _height.dispose();
    _weight.dispose();
    super.dispose();
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _birthDate ?? DateTime(now.year - 25),
      firstDate: DateTime(now.year - 100),
      lastDate: DateTime(now.year - 13, now.month, now.day),
      initialDatePickerMode: DatePickerMode.year,
      helpText: 'Doğum tarihini seç',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
    );
    if (picked != null) setState(() => _birthDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    setState(() => _saving = true);
    try {
      final weight = parseDecimal(_weight.text);
      final roundedWeight = weight == null ? null : (weight * 10).round() / 10;
      await ref
          .read(profileRepositoryProvider)
          .updatePersonalInfo(
            userId,
            fullName: _name.text,
            birthDate: _birthDate,
            gender: _gender,
            heightCm: double.tryParse(_height.text.trim()),
            weightKg: roundedWeight,
          );
      // Kilo değiştiyse bugünün kilo kaydı da güncellenir (Ana Sayfa ve
      // İlerleme ekranı kilo kayıtlarını kullanır).
      if (roundedWeight != null && roundedWeight != widget.profile.weightKg) {
        await ref
            .read(weightRepositoryProvider)
            .saveForDay(userId, DateRange.today().start, roundedWeight);
        ref.invalidate(weightChartProvider);
        ref.invalidate(latestWeightProvider);
      }
      ref.invalidate(currentProfileProvider);
      ref.invalidate(homeDashboardProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Bilgilerin kaydedildi')));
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
          AppTextField(
            controller: _name,
            label: 'Ad Soyad',
            icon: Icons.person_outline_rounded,
            textCapitalization: TextCapitalization.words,
            validator: Validators.fullName,
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Doğum Tarihi', style: theme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          AppCard(
            onTap: _pickBirthDate,
            radius: AppRadius.md,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md + 2,
            ),
            child: Row(
              children: [
                const Icon(Icons.cake_outlined, color: AppColors.textSecondary),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    _birthDate == null ? 'Seç' : Fmt.longDate(_birthDate!),
                    style: theme.bodyLarge,
                  ),
                ),
                if (_birthDate != null)
                  Text(
                    '${FitnessCalculator.ageFromBirthDate(_birthDate!)} yaş',
                    style: theme.bodyMedium,
                  ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text('Cinsiyet', style: theme.titleSmall),
          const SizedBox(height: AppSpacing.sm),
          FilterChipRow(
            padding: EdgeInsets.zero,
            labels: [for (final g in Gender.values) g.label],
            selectedIndex: _gender?.index ?? -1,
            onSelected: (i) => setState(() => _gender = Gender.values[i]),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextFormField(
                  controller: _height,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: validateHeight,
                  decoration: const InputDecoration(
                    labelText: 'Boy',
                    suffixText: 'cm',
                    errorMaxLines: 2,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: TextFormField(
                  controller: _weight,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: validateWeight,
                  decoration: const InputDecoration(
                    labelText: 'Kilo',
                    suffixText: 'kg',
                    errorMaxLines: 2,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxl),
          PrimaryButton(label: 'Kaydet', isLoading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}
