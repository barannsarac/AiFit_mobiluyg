/// Form alanı doğrulayıcıları (Türkçe hata mesajlarıyla).
abstract final class Validators {
  static final _emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'E-posta adresi gerekli.';
    if (!_emailRegex.hasMatch(v)) return 'Geçerli bir e-posta adresi gir.';
    return null;
  }

  static String? password(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Şifre gerekli.';
    if (v.length < 6) return 'Şifre en az 6 karakter olmalı.';
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Ad soyad gerekli.';
    if (v.length < 2) return 'Ad soyad en az 2 karakter olmalı.';
    return null;
  }

  static String? Function(String?) confirmPassword(String Function() original) {
    return (value) {
      if ((value ?? '').isEmpty) return 'Şifreni tekrar gir.';
      if (value != original()) return 'Şifreler eşleşmiyor.';
      return null;
    };
  }
}
