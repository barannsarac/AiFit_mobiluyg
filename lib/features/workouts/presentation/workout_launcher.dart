import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/confirm_dialog.dart';
import '../application/workout_session_service.dart';

/// [programId] için antrenman oturumunu açar.
/// - Aynı programın bitmemiş oturumu varsa ona devam eder.
/// - Başka bir programın bitmemiş oturumu varsa kullanıcıya sorar.
/// - Yoksa yeni oturum oluşturur.
Future<void> startOrResumeWorkout(
  BuildContext context,
  WidgetRef ref, {
  required String programId,
}) async {
  final service = ref.read(workoutSessionServiceProvider);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final active = await service.fetchActive();
    if (!context.mounted) return;

    if (active != null) {
      if (active.programId == programId) {
        context.push(AppRoutes.session(active.id!));
        return;
      }
      final startNew = await showConfirmDialog(
        context,
        icon: Icons.timer_outlined,
        title: 'Devam eden antrenmanın var',
        message:
            '${active.programName ?? 'Önceki antrenman'} henüz bitmedi. '
            'Yeni antrenmana başlarsan önceki, yaptığın setlerle birlikte '
            'kaydedilip kapatılır.',
        cancelLabel: 'Ona Devam Et',
        confirmLabel: 'Yenisini Başlat',
      );
      if (!context.mounted) return;
      if (!startNew) {
        context.push(AppRoutes.session(active.id!));
        return;
      }
      await service.closeAbandoned(active);
    }

    final id = await service.start(programId);
    if (context.mounted) context.push(AppRoutes.session(id));
  } catch (e) {
    messenger.showSnackBar(
      SnackBar(
        content: Text('Antrenman başlatılamadı: ${friendlyErrorMessage(e)}'),
      ),
    );
  }
}
