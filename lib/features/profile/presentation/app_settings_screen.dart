import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../../ai_coach/application/ai_coach_controller.dart';
import '../../ai_coach/data/ai_coach_repository.dart';

final _packageInfoProvider = FutureProvider<PackageInfo>(
  (ref) => PackageInfo.fromPlatform(),
);

class AppSettingsScreen extends ConsumerStatefulWidget {
  const AppSettingsScreen({super.key});

  @override
  ConsumerState<AppSettingsScreen> createState() => _AppSettingsScreenState();
}

class _AppSettingsScreenState extends ConsumerState<AppSettingsScreen> {
  bool _clearing = false;

  Future<void> _clearChat() async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.delete_sweep_outlined,
      destructive: true,
      title: 'Sohbet geçmişini temizle',
      message:
          'AI Koç ile tüm sohbet geçmişin silinecek. Bu işlem geri alınamaz.',
      confirmLabel: 'Temizle',
    );
    if (!ok) return;
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    setState(() => _clearing = true);
    try {
      await ref.read(aiCoachRepositoryProvider).clearHistory(userId);
      ref.invalidate(aiCoachControllerProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('AI Koç sohbet geçmişi temizlendi')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Temizlenemedi: ${friendlyErrorMessage(e)}')),
      );
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final info = ref.watch(_packageInfoProvider).value;

    return Scaffold(
      appBar: AppBar(title: const Text('Uygulama Ayarları')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          AppCard(
            onTap: _clearing ? null : _clearChat,
            child: Row(
              children: [
                const Icon(Icons.smart_toy_outlined, color: AppColors.primary),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Koç sohbet geçmişini temizle',
                        style: theme.titleSmall,
                      ),
                      Text(
                        'Tüm mesajlar kalıcı olarak silinir.',
                        style: theme.bodySmall,
                      ),
                    ],
                  ),
                ),
                _clearing
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(
                        Icons.chevron_right_rounded,
                        color: AppColors.textSecondary,
                      ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AppCard(
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Text('Uygulama sürümü', style: theme.titleSmall),
                ),
                Text(
                  info == null ? '—' : '${info.version} (${info.buildNumber})',
                  style: theme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
