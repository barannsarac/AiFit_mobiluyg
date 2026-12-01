import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/nutrition_providers.dart';

Future<void> showAddMacrosSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    // Kök navigator: alt menü ve AI baloncuğunun da üstünde açılır.
    useRootNavigator: true,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => const _AddMacrosSheet(),
  );
}

/// Gram alanı: boşsa 0; virgül ya da nokta ondalık kabul edilir.
double? parseGrams(String text) {
  final t = text.trim().replaceAll(',', '.');
  if (t.isEmpty) return 0;
  return double.tryParse(t);
}

String? validateGrams(String? text) {
  final v = parseGrams(text ?? '');
  if (v == null) return 'Geçerli bir sayı gir.';
  if (v < 0) return 'Negatif olamaz.';
  if (v > 1000) return 'En fazla 1.000 g.';
  return null;
}

class _AddMacrosSheet extends ConsumerStatefulWidget {
  const _AddMacrosSheet();

  @override
  ConsumerState<_AddMacrosSheet> createState() => _AddMacrosSheetState();
}

class _AddMacrosSheetState extends ConsumerState<_AddMacrosSheet> {
  final _formKey = GlobalKey<FormState>();
  final _protein = TextEditingController();
  final _carb = TextEditingController();
  final _fat = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _protein.dispose();
    _carb.dispose();
    _fat.dispose();
    _note.dispose();
    super.dispose();
  }

  double _value(TextEditingController c) => parseGrams(c.text) ?? 0;

  bool get _valid =>
      validateGrams(_protein.text) == null &&
      validateGrams(_carb.text) == null &&
      validateGrams(_fat.text) == null;

  bool get _allZero =>
      _value(_protein) == 0 && _value(_carb) == 0 && _value(_fat) == 0;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || _allZero) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(nutritionActionsProvider)
          .addMacros(
            proteinG: _value(_protein),
            carbG: _value(_carb),
            fatG: _value(_fat),
            note: _note.text,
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
    final kcal = _valid
        ? NutritionActions.caloriesFor(
            proteinG: _value(_protein),
            carbG: _value(_carb),
            fatG: _value(_fat),
          )
        : 0;
    final canSave = _valid && !_allZero && !_saving;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          onChanged: () => setState(() {}),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _SheetHandle(),
                const SizedBox(height: AppSpacing.lg),
                Text('Makro Ekle', style: theme.headlineSmall),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Boş bıraktığın alanlar 0 sayılır.',
                  style: theme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                // Alt alta: dar ekranda etiketler kesilmez.
                GramField(
                  controller: _protein,
                  label: 'Protein',
                  autofocus: true,
                ),
                const SizedBox(height: AppSpacing.md),
                GramField(controller: _carb, label: 'Karbonhidrat'),
                const SizedBox(height: AppSpacing.md),
                GramField(controller: _fat, label: 'Yağ'),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _note,
                  maxLength: 40,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    hintText: 'Not (isteğe bağlı), ör. Öğle yemeği',
                    counterText: '',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                AppCard(
                  color: AppColors.surfaceLight,
                  showBorder: false,
                  child: Row(
                    children: [
                      const Icon(
                        Icons.local_fire_department_rounded,
                        color: AppColors.calorie,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text('Kalori', style: theme.titleSmall)),
                      Text(
                        '${Fmt.integer(kcal)} kcal',
                        style: theme.titleLarge,
                      ),
                    ],
                  ),
                ),
                if (_allZero) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Kaydetmek için en az bir değer gir.',
                    style: theme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Kaydet',
                  isLoading: _saving,
                  onPressed: canSave ? _save : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Gram girişi (sadece rakam, virgül ve nokta).
class GramField extends StatelessWidget {
  const GramField({
    super.key,
    required this.controller,
    required this.label,
    this.suffix = 'g',
    this.autofocus = false,
    this.validator = validateGrams,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final bool autofocus;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      autofocus: autofocus,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
      textInputAction: TextInputAction.next,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: '0',
        suffixText: suffix,
        errorMaxLines: 2,
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    ),
  );
}
