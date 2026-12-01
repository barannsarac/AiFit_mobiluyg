import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_ranges.dart';
import '../../../../core/utils/error_messages.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../application/progress_providers.dart';

Future<void> _showSheet(BuildContext context, Widget child) {
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true, // alt menü ve AI baloncuğunun üstünde
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
    ),
    builder: (_) => child,
  );
}

Future<void> showAddWeightSheet(BuildContext context, {double? initialKg}) =>
    _showSheet(context, _AddWeightSheet(initialKg: initialKg));

Future<void> showEditHeightSheet(BuildContext context, {double? initialCm}) =>
    _showSheet(context, _EditHeightSheet(initialCm: initialCm));

/// "78,4" ya da "78.4" -> 78.4
double? parseDecimal(String text) =>
    double.tryParse(text.trim().replaceAll(',', '.'));

String? validateWeight(String? text) {
  final v = parseDecimal(text ?? '');
  if (v == null) return 'Geçerli bir kilo gir.';
  if (v < ProgressActions.minWeight || v > ProgressActions.maxWeight) {
    return '${Fmt.integer(ProgressActions.minWeight)}–'
        '${Fmt.integer(ProgressActions.maxWeight)} kg arasında olmalı.';
  }
  return null;
}

String? validateHeight(String? text) {
  final v = int.tryParse((text ?? '').trim());
  if (v == null) return 'Geçerli bir boy gir.';
  if (v < ProgressActions.minHeight || v > ProgressActions.maxHeight) {
    return '${ProgressActions.minHeight}–${ProgressActions.maxHeight} cm '
        'arasında olmalı.';
  }
  return null;
}

class _SheetLayout extends StatelessWidget {
  const _SheetLayout({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl,
        AppSpacing.xl + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class _AddWeightSheet extends ConsumerStatefulWidget {
  const _AddWeightSheet({this.initialKg});

  final double? initialKg;

  @override
  ConsumerState<_AddWeightSheet> createState() => _AddWeightSheetState();
}

class _AddWeightSheetState extends ConsumerState<_AddWeightSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _weight = TextEditingController(
    text: Fmt.decimal(widget.initialKg ?? 70),
  );
  DateTime _day = DateRange.today().start;
  bool _saving = false;

  @override
  void dispose() {
    _weight.dispose();
    super.dispose();
  }

  bool get _isToday => _day == DateRange.today().start;

  /// ±0,1 kg; sınırların dışına çıkmaz.
  void _step(double delta) {
    final current = parseDecimal(_weight.text) ?? widget.initialKg ?? 70;
    final next = ((current + delta) * 10).round() / 10;
    final clamped = next.clamp(
      ProgressActions.minWeight,
      ProgressActions.maxWeight,
    );
    setState(() {
      _weight.text = Fmt.decimal(clamped);
      _weight.selection = TextSelection.collapsed(offset: _weight.text.length);
    });
    _formKey.currentState?.validate();
  }

  Future<void> _pickDate() async {
    final today = DateRange.today().start;
    final picked = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: DateTime(today.year - 5),
      lastDate: today, // gelecek tarih seçilemez
      helpText: 'Tarih seç',
      cancelText: 'Vazgeç',
      confirmText: 'Seç',
    );
    if (picked != null) {
      setState(() => _day = DateTime(picked.year, picked.month, picked.day));
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final kg = (parseDecimal(_weight.text)! * 10).round() / 10;
      await ref.read(progressActionsProvider).saveWeight(_day, kg);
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
    return Form(
      key: _formKey,
      child: _SheetLayout(
        title: 'Kilo Ekle',
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _StepButton(
                icon: Icons.remove_rounded,
                tooltip: '0,1 kg azalt',
                onPressed: () => _step(-0.1),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: TextFormField(
                  controller: _weight,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: theme.headlineSmall,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  validator: validateWeight,
                  decoration: const InputDecoration(
                    suffixText: 'kg',
                    errorMaxLines: 2,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              _StepButton(
                icon: Icons.add_rounded,
                tooltip: '0,1 kg artır',
                onPressed: () => _step(0.1),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          AppCard(
            color: AppColors.surfaceLight,
            showBorder: false,
            onTap: _pickDate,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_rounded,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: Text('Tarih', style: theme.titleSmall)),
                Text(
                  _isToday ? 'Bugün' : Fmt.longDate(_day),
                  style: theme.titleSmall,
                ),
                const SizedBox(width: AppSpacing.xs),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Aynı gün için kayıt varsa üzerine yazılır.',
            style: theme.bodySmall,
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: 'Kaydet', isLoading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}

class _EditHeightSheet extends ConsumerStatefulWidget {
  const _EditHeightSheet({this.initialCm});

  final double? initialCm;

  @override
  ConsumerState<_EditHeightSheet> createState() => _EditHeightSheetState();
}

class _EditHeightSheetState extends ConsumerState<_EditHeightSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _height = TextEditingController(
    text: widget.initialCm == null ? '' : '${widget.initialCm!.round()}',
  );
  bool _saving = false;

  @override
  void dispose() {
    _height.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(progressActionsProvider)
          .saveHeight(int.parse(_height.text.trim()));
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
    return Form(
      key: _formKey,
      child: _SheetLayout(
        title: 'Boy',
        children: [
          TextFormField(
            controller: _height,
            autofocus: true,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: validateHeight,
            decoration: const InputDecoration(suffixText: 'cm'),
          ),
          const SizedBox(height: AppSpacing.xl),
          PrimaryButton(label: 'Kaydet', isLoading: _saving, onPressed: _save),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 56,
      child: IconButton.filled(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surfaceLight,
          foregroundColor: AppColors.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
        ),
        icon: Icon(icon),
      ),
    );
  }
}
