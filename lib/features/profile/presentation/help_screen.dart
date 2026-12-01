import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/app_info.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/widgets.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _faq = <(String, String)>[
    (
      'Kalori hedefim nasıl hesaplanıyor?',
      'Bazal metabolizma hızın Mifflin-St Jeor formülüyle (yaş, cinsiyet, boy '
          've kilo) hesaplanır, haftalık antrenman gün sayına göre bir aktivite '
          'katsayısıyla çarpılır. Yağ yakma hedefinde 400 kcal çıkarılır, kas '
          'kazanımında 300 kcal eklenir. Profil > Hedeflerim\'den değerleri '
          'yeniden hesaplatabilir ya da elle değiştirebilirsin.',
    ),
    (
      'AI Koç hangi sorulara cevap verir?',
      'AI Koç yalnızca antrenman, egzersiz tekniği, vücut geliştirme, kas '
          'kazanımı, yağ yakma, spor beslenmesi, su, uyku ve toparlanma '
          'konularında cevap verir. Cevaplarını profiline, bugünkü beslenmene '
          've son antrenmanlarına göre kişiselleştirir. Tıbbi teşhis koymaz; '
          'ağrı ya da sağlık sorunlarında doktora danışmanı önerir.',
    ),
    (
      'Kendi programımı nasıl oluştururum?',
      'Antrenman sekmesinde "Programlarım" başlığının yanındaki '
          '"+ Program Oluştur"a bas. Ad ve kategori seç, "+ Hareket Ekle" ile '
          'kütüphaneden hareketleri ekle, set/tekrar/dinlenme değerlerini '
          'ayarla ve kaydet. Hazır bir programı "Kopyala ve Özelleştir" ile de '
          'kendine uyarlayabilirsin.',
    ),
    (
      'Antrenmanı yarıda bırakırsam ne olur?',
      'Tamamladığın her set anında kaydedilir. Uygulama kapansa bile Ana '
          'Sayfa\'daki "Antrenmana Devam Et" ile kaldığın yerden devam '
          'edebilirsin.',
    ),
    (
      'Kilomu ve ilerlememi nereden takip ederim?',
      'İlerleme sekmesinde "+ Kilo Ekle" ile kilonu kaydedebilir; haftalık, '
          'aylık ve yıllık kilo grafiğini ve antrenman istatistiklerini '
          'görebilirsin.',
    ),
    (
      'Hatırlatıcıları nasıl açarım?',
      'Profil > Bildirim Ayarları\'ndan su ve antrenman hatırlatıcılarını '
          'açabilir, saatlerini seçebilirsin. İlk açılışta bildirim izni '
          'istenir.',
    ),
  ];

  Future<void> _contact(BuildContext context) async {
    final uri = Uri(
      scheme: 'mailto',
      path: AppInfo.supportEmail,
      query: 'subject=${Uri.encodeComponent('AIfit Destek')}',
    );
    final opened = await launchUrl(uri);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'E-posta uygulaması açılamadı. Bize ${AppInfo.supportEmail} '
            'adresinden ulaşabilirsin.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Yardım ve Destek')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          Text('Sık Sorulan Sorular', style: theme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          for (final (q, a) in _faq) ...[
            AppCard(
              padding: EdgeInsets.zero,
              child: Theme(
                // ExpansionTile'ın varsayılan çizgilerini kaldır.
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    0,
                    AppSpacing.lg,
                    AppSpacing.lg,
                  ),
                  iconColor: AppColors.primary,
                  collapsedIconColor: AppColors.textSecondary,
                  expandedAlignment: Alignment.centerLeft,
                  title: Text(q, style: theme.titleSmall),
                  children: [Text(a, style: theme.bodyMedium)],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.xl),
          AppCard(
            child: Column(
              children: [
                const Icon(
                  Icons.mail_outline_rounded,
                  color: AppColors.primary,
                  size: 32,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Aradığını bulamadın mı?', style: theme.titleMedium),
                const SizedBox(height: AppSpacing.xs),
                Text(AppInfo.supportEmail, style: theme.bodyMedium),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Bize Ulaşın',
                  icon: Icons.send_rounded,
                  onPressed: () => _contact(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
