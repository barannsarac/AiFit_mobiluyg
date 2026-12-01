import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/error_messages.dart';
import '../../../core/widgets/widgets.dart';
import '../../auth/data/auth_repository.dart';
import '../application/session_actions.dart';
import '../data/account_repository.dart';
import '../data/avatar_repository.dart';
import '../data/models/user_profile.dart';
import '../data/profile_repository.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _avatarBusy = false;
  bool _busy = false;

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------------------------------------------------------------------------
  // Profil fotoğrafı
  // ---------------------------------------------------------------------------

  Future<void> _showAvatarOptions(UserProfile? profile) async {
    final hasPhoto = profile?.avatarUrl?.isNotEmpty ?? false;
    final choice = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: const Text('Galeriden Seç'),
                onTap: () => Navigator.of(sheet).pop('pick'),
              ),
              if (hasPhoto)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.error,
                  ),
                  title: const Text('Fotoğrafı Kaldır'),
                  onTap: () => Navigator.of(sheet).pop('remove'),
                ),
            ],
          ),
        ),
      ),
    );
    if (choice == 'pick') await _pickAvatar();
    if (choice == 'remove') await _removeAvatar();
  }

  Future<void> _pickAvatar() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    try {
      // 512x512'ye küçültülür ve sıkıştırılır (JPEG kalite 80).
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 512,
        maxHeight: 512,
        imageQuality: 80,
      );
      if (file == null) return;
      setState(() => _avatarBusy = true);
      final bytes = await file.readAsBytes();
      final lower = file.name.toLowerCase();
      final contentType = lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.webp')
          ? 'image/webp'
          : 'image/jpeg';
      final url = await ref
          .read(avatarRepositoryProvider)
          .upload(userId, bytes, contentType: contentType);
      await ref.read(profileRepositoryProvider).updateAvatarUrl(userId, url);
      // Ana Sayfa'daki avatar da profili izlediği için güncellenir.
      ref.invalidate(currentProfileProvider);
      _snack('Profil fotoğrafı güncellendi');
    } catch (e) {
      _snack('Fotoğraf yüklenemedi: ${friendlyErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  Future<void> _removeAvatar() async {
    final userId = ref.read(currentUserIdProvider);
    if (userId == null) return;
    setState(() => _avatarBusy = true);
    try {
      await ref.read(avatarRepositoryProvider).remove(userId);
      await ref.read(profileRepositoryProvider).updateAvatarUrl(userId, null);
      ref.invalidate(currentProfileProvider);
      _snack('Profil fotoğrafı kaldırıldı');
    } catch (e) {
      _snack('Fotoğraf kaldırılamadı: ${friendlyErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _avatarBusy = false);
    }
  }

  // ---------------------------------------------------------------------------
  // Çıkış / hesap silme
  // ---------------------------------------------------------------------------

  Future<void> _confirmSignOut() async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.logout_rounded,
      title: 'Çıkış yap',
      message: 'Hesabından çıkış yapmak istediğine emin misin?',
      confirmLabel: 'Çıkış Yap',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = true);
    try {
      await signOutAndReset(context, ref);
    } on AuthFailure catch (e) {
      _snack(e.message);
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final first = await showConfirmDialog(
      context,
      icon: Icons.warning_amber_rounded,
      destructive: true,
      title: 'Hesabını silmek üzeresin',
      message:
          'Profilin, antrenman ve beslenme kayıtların, programların, AI Koç '
          'sohbetlerin ve profil fotoğrafın kalıcı olarak silinecek. '
          'Bu işlem geri alınamaz.',
      confirmLabel: 'Devam Et',
    );
    if (!first || !mounted) return;

    final typed = await showDialog<bool>(
      context: context,
      builder: (_) => const _TypeToConfirmDialog(),
    );
    if (typed != true || !mounted) return;

    setState(() => _busy = true);
    try {
      await deleteAccountAndReset(context, ref);
    } on AccountDeletionException catch (e) {
      _snack(e.message);
      if (mounted) setState(() => _busy = false);
    }
  }

  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final profile = ref.watch(currentProfileProvider).value;
    final email = ref.watch(currentUserProvider)?.email ?? '';
    final name = profile?.fullName?.trim().isNotEmpty == true
        ? profile!.fullName!
        : 'İsimsiz Sporcu';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        actions: [
          IconButton(
            tooltip: 'Uygulama Ayarları',
            onPressed: () => context.push(AppRoutes.appSettings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            110, // AI baloncuğu için boşluk
          ),
          children: [
            Center(
              child: _EditableAvatar(
                profile: profile,
                busy: _avatarBusy,
                onTap: () => _showAvatarOptions(profile),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(name, style: theme.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.xs),
            Text(email, style: theme.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                if (profile?.goal != null)
                  _InfoChip(
                    icon: profile!.goal!.icon,
                    label: profile.goal!.label,
                  ),
                if (profile?.level != null)
                  _InfoChip(
                    icon: Icons.signal_cellular_alt_rounded,
                    label: profile!.level!.label,
                  ),
                if (profile != null)
                  _InfoChip(
                    icon: Icons.calendar_month_rounded,
                    label: 'Haftada ${profile.weeklyWorkoutGoal} gün',
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Column(
                children: [
                  _MenuItem(
                    icon: Icons.person_outline_rounded,
                    title: 'Kişisel Bilgiler',
                    onTap: () => context.push(AppRoutes.personalInfo),
                  ),
                  const _MenuDivider(),
                  _MenuItem(
                    icon: Icons.track_changes_rounded,
                    title: 'Hedeflerim',
                    onTap: () => context.push(AppRoutes.goals),
                  ),
                  const _MenuDivider(),
                  _MenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: 'Bildirim Ayarları',
                    onTap: () => context.push(AppRoutes.notificationSettings),
                  ),
                  const _MenuDivider(),
                  _MenuItem(
                    icon: Icons.settings_outlined,
                    title: 'Uygulama Ayarları',
                    onTap: () => context.push(AppRoutes.appSettings),
                  ),
                  const _MenuDivider(),
                  _MenuItem(
                    icon: Icons.help_outline_rounded,
                    title: 'Yardım ve Destek',
                    onTap: () => context.push(AppRoutes.help),
                  ),
                  const _MenuDivider(),
                  _MenuItem(
                    icon: Icons.logout_rounded,
                    title: 'Çıkış Yap',
                    onTap: _confirmSignOut,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            // Hesabı Sil: diğerlerinden ayrı, kırmızı.
            AppCard(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: _MenuItem(
                icon: Icons.delete_forever_outlined,
                title: 'Hesabı Sil',
                color: AppColors.error,
                onTap: _confirmDeleteAccount,
              ),
            ),
            if (_busy) ...[
              const SizedBox(height: AppSpacing.lg),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}

/// Büyük avatar + sağ altta kamera rozeti.
class _EditableAvatar extends StatelessWidget {
  const _EditableAvatar({
    required this.profile,
    required this.busy,
    required this.onTap,
  });

  final UserProfile? profile;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Profil fotoğrafını değiştir',
      child: GestureDetector(
        onTap: busy ? null : onTap,
        child: Stack(
          children: [
            UserAvatar(
              initial: profile?.initial ?? '?',
              imageUrl: profile?.avatarUrl,
              size: 116,
            ),
            if (busy)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.backgroundDeep.withValues(alpha: 0.6),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(child: CircularProgressIndicator()),
                ),
              ),
            Positioned(
              right: 2,
              bottom: 2,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.background, width: 3),
                ),
                child: const Icon(
                  Icons.photo_camera_rounded,
                  size: 18,
                  color: AppColors.onPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

/// Menü satırı: ikon + başlık + sağ ok.
class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.color = AppColors.textPrimary,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md + 2,
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: color == AppColors.textPrimary ? AppColors.primary : color,
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleSmall
                    ?.copyWith(color: color),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: color == AppColors.textPrimary
                  ? AppColors.textSecondary
                  : color,
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: AppSpacing.lg, endIndent: AppSpacing.lg);
}

/// Hesap silme 2. onay: kullanıcı "SİL" yazmalı.
class _TypeToConfirmDialog extends StatefulWidget {
  const _TypeToConfirmDialog();

  @override
  State<_TypeToConfirmDialog> createState() => _TypeToConfirmDialogState();
}

class _TypeToConfirmDialogState extends State<_TypeToConfirmDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// "SİL" (Türkçe klavye) ya da "SIL" kabul edilir.
  bool get _matches {
    final t = _controller.text.trim();
    return t == 'SİL' || t == 'SIL';
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(
        Icons.delete_forever_rounded,
        color: AppColors.error,
        size: 40,
      ),
      title: const Text('Son onay', textAlign: TextAlign.center),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Hesabını kalıcı olarak silmek için aşağıya büyük harflerle '
            'SİL yaz.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _controller,
            autofocus: true,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'SİL'),
          ),
        ],
      ),
      actionsPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Vazgeç'),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.error,
                  foregroundColor: AppColors.textPrimary,
                ),
                onPressed: _matches
                    ? () => Navigator.of(context).pop(true)
                    : null,
                child: const Text('Hesabı Sil'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
