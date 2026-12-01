import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/widgets.dart';
import '../data/auth_repository.dart';
import 'widgets/auth_scaffold.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _passwordAgain = TextEditingController();
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _passwordAgain.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(authRepositoryProvider)
          .signUp(
            fullName: _name.text,
            email: _email.text,
            password: _password.text,
          );
      TextInput.finishAutofillContext();
      if (!mounted) return;
      if (result == SignUpResult.confirmationRequired) {
        await _showConfirmationDialog();
        if (mounted) context.go(AppRoutes.login);
      }
      // signedIn: router oturumu görüp onboarding'e yönlendirir.
    } on AuthFailure catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _showConfirmationDialog() {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        icon: const Icon(
          Icons.mark_email_read_rounded,
          color: AppColors.primary,
          size: 40,
        ),
        title: const Text('E-postanı doğrula'),
        content: Text(
          '${_email.text.trim()} adresine bir doğrulama bağlantısı gönderdik. '
          'Bağlantıya tıkladıktan sonra giriş yapabilirsin.',
          textAlign: TextAlign.center,
        ),
        actions: [
          PrimaryButton(
            label: 'Tamam',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return AuthScaffold(
      title: 'Hesap oluştur',
      subtitle: 'Birkaç adımda sana özel planını hazırlayalım.',
      children: [
        Form(
          key: _formKey,
          child: AutofillGroup(
            child: Column(
              children: [
                if (_error != null) ...[
                  FormErrorBanner(message: _error!),
                  const SizedBox(height: AppSpacing.lg),
                ],
                AppTextField(
                  controller: _name,
                  label: 'Ad Soyad',
                  hint: 'Ahmet Yılmaz',
                  icon: Icons.person_outline_rounded,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.name],
                  validator: Validators.fullName,
                  enabled: !_loading,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _email,
                  label: 'E-posta',
                  hint: 'ornek@eposta.com',
                  icon: Icons.mail_outline_rounded,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  validator: Validators.email,
                  enabled: !_loading,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _password,
                  label: 'Şifre',
                  hint: 'En az 6 karakter',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: Validators.password,
                  enabled: !_loading,
                ),
                const SizedBox(height: AppSpacing.lg),
                AppTextField(
                  controller: _passwordAgain,
                  label: 'Şifre (tekrar)',
                  hint: 'Şifreni tekrar gir',
                  icon: Icons.lock_outline_rounded,
                  isPassword: true,
                  textInputAction: TextInputAction.done,
                  validator: Validators.confirmPassword(() => _password.text),
                  enabled: !_loading,
                  onSubmitted: (_) => _submit(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(
          label: 'Kayıt Ol',
          isLoading: _loading,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Zaten hesabın var mı?', style: theme.bodyMedium),
            TextButton(
              onPressed: _loading ? null : () => context.go(AppRoutes.login),
              child: const Text(
                'Giriş Yap',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
