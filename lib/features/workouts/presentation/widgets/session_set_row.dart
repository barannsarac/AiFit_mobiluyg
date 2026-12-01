import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../application/workout_session_controller.dart';

/// Set listesinde tek satır: "1. Set | 12 tekrar | 40 kg | ✓".
/// Tekrar/ağırlığa dokununca düzenlenir, işarete dokununca tamamlanır.
class SessionSetRow extends StatelessWidget {
  const SessionSetRow({
    super.key,
    required this.set,
    required this.isNext,
    required this.onEdit,
    required this.onToggle,
  });

  final SessionSet set;

  /// Sıradaki tamamlanacak set (vurgulanır).
  final bool isNext;
  final VoidCallback onEdit;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final weight = set.weightKg;
    final muted = set.completed
        ? AppColors.textSecondary
        : AppColors.textPrimary;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isNext ? AppColors.surfaceLight : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onEdit,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 64,
                      child: Text(
                        '${set.setNumber}. Set',
                        style: theme.titleSmall?.copyWith(color: muted),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${set.reps} tekrar',
                        style: theme.bodyLarge?.copyWith(color: muted),
                      ),
                    ),
                    Text(
                      weight == null ? '— kg' : '${Fmt.decimal(weight)} kg',
                      style: theme.bodyLarge?.copyWith(color: muted),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    const Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: set.completed ? 'İşareti kaldır' : 'Seti tamamla',
            onPressed: onToggle,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: set.completed
                  ? const Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey('done'),
                      color: AppColors.primary,
                      size: 28,
                    )
                  : const Icon(
                      Icons.radio_button_unchecked_rounded,
                      key: ValueKey('todo'),
                      color: AppColors.textSecondary,
                      size: 28,
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tekrar ve ağırlık düzenleme penceresi. İptalde null döner.
/// Ağırlık boş bırakılırsa vücut ağırlığı (null) kabul edilir.
Future<({int reps, double? weightKg})?> showEditSetDialog(
  BuildContext context, {
  required int setNumber,
  required int reps,
  required double? weightKg,
}) {
  return showDialog<({int reps, double? weightKg})>(
    context: context,
    builder: (context) =>
        _EditSetDialog(setNumber: setNumber, reps: reps, weightKg: weightKg),
  );
}

class _EditSetDialog extends StatefulWidget {
  const _EditSetDialog({
    required this.setNumber,
    required this.reps,
    required this.weightKg,
  });

  final int setNumber;
  final int reps;
  final double? weightKg;

  @override
  State<_EditSetDialog> createState() => _EditSetDialogState();
}

class _EditSetDialogState extends State<_EditSetDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _reps = TextEditingController(text: '${widget.reps}');
  late final _weight = TextEditingController(
    text: widget.weightKg == null ? '' : Fmt.decimal(widget.weightKg!),
  );

  @override
  void dispose() {
    _reps.dispose();
    _weight.dispose();
    super.dispose();
  }

  double? _parseWeight(String text) {
    final t = text.trim().replaceAll(',', '.');
    return t.isEmpty ? null : double.tryParse(t);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop((
      reps: int.parse(_reps.text.trim()),
      weightKg: _parseWeight(_weight.text),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('${widget.setNumber}. Set'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _reps,
              autofocus: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Tekrar',
                suffixText: 'tekrar',
              ),
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                if (n == null || n < 0 || n > 200) {
                  return 'Geçerli bir tekrar sayısı gir.';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _weight,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Ağırlık',
                suffixText: 'kg',
                helperText: 'Vücut ağırlığıyla yapıyorsan boş bırak.',
              ),
              onFieldSubmitted: (_) => _save(),
              validator: (v) {
                if ((v ?? '').trim().isEmpty) return null;
                final w = _parseWeight(v!);
                if (w == null || w < 0 || w > 1000) {
                  return 'Geçerli bir ağırlık gir.';
                }
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Vazgeç',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(96, 44)),
          onPressed: _save,
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
