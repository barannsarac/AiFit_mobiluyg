import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_restart.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/notifications/notification_settings.dart';
import '../../auth/data/auth_repository.dart';
import '../data/account_repository.dart';

/// Bu cihazdaki kullanıcıya ait yerel durumu temizler ve tüm Riverpod
/// provider'larını sıfırlar (router da yeniden kurulur → Giriş ekranı).
Future<void> _resetLocalState(BuildContext context) async {
  await NotificationService.instance.cancelAll();
  await NotificationSettings.clear();
  if (context.mounted) AppRestartScope.restart(context);
}

/// Çıkış yapar. Hata olursa [AuthFailure] fırlatır.
Future<void> signOutAndReset(BuildContext context, WidgetRef ref) async {
  await ref.read(authRepositoryProvider).signOut();
  if (context.mounted) await _resetLocalState(context);
}

/// Hesabı kalıcı olarak siler. Hata olursa [AccountDeletionException].
Future<void> deleteAccountAndReset(BuildContext context, WidgetRef ref) async {
  await ref.read(accountRepositoryProvider).deleteAccount();
  if (context.mounted) await _resetLocalState(context);
}
