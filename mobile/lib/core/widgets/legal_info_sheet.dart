import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

enum LegalDocType { privacy, terms }

Future<void> showLegalInfoSheet(
  BuildContext context, {
  required LegalDocType type,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _LegalInfoSheet(type: type),
  );
}

class _LegalInfoSheet extends ConsumerWidget {
  final LegalDocType type;

  const _LegalInfoSheet({required this.type});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final isTr = s.isTr;
    final textTheme = Theme.of(context).textTheme;

    final title =
        type == LegalDocType.privacy ? s.privacyPolicy : s.termsOfUse;

    final sections = type == LegalDocType.privacy
        ? (isTr ? _privacyTr : _privacyEn)
        : (isTr ? _termsTr : _termsEn);

    return FractionallySizedBox(
      heightFactor: 0.78,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  type == LegalDocType.privacy
                      ? Icons.privacy_tip_outlined
                      : Icons.gavel_rounded,
                  color: AppColors.secondary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const Divider(color: AppColors.border),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: sections.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (ctx, idx) {
                  final sec = sections[idx];
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec.$1,
                        style: textTheme.titleMedium?.copyWith(
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        sec.$2,
                        style: textTheme.bodyMedium?.copyWith(height: 1.45),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const List<(String, String)> _privacyTr = [
  (
    '1. Toplanan Veriler',
    'MyParkZone; e-posta adresiniz, kullanıcı adınız, boy/pozisyon/avatar tercihleriniz ve yalnızca uygulamayı kullanırken yakınınızdaki basketbol sahalarını göstermek amacıyla konum bilginizi işler.'
  ),
  (
    '2. Konum Verisinin Kullanımı',
    'Konum veriniz yalnızca harita radarında yakın sahaları listelemek ve yol tarifi açmak için kullanılır. Konumunuz izniniz olmadan arka planda takip edilmez veya üçüncü taraflara satılmaz.'
  ),
  (
    '3. Sohbet ve Topluluk İçerikleri',
    'Maç sohbet mesajlarınız ve eklediğiniz saha bilgileri diğer oyuncular tarafından görülebilir. Uygunsuz içerikler uygulama içinden şikayet edilebilir ve engellenebilir.'
  ),
  (
    '4. Hesap Silme Hakkı',
    'Profil ekranındaki "Hesabı Sil" butonunu kullanarak hesabınızı, avatarınızı ve kişisel verilerinizi istediğiniz zaman kalıcı olarak silebilirsiniz.'
  ),
];

const List<(String, String)> _privacyEn = [
  (
    '1. Data We Collect',
    'MyParkZone collects your email address, username, optional basketball profile stats/avatar, and location data solely while using the app to show nearby basketball courts.'
  ),
  (
    '2. Location Usage',
    'Your location is used exclusively to display nearby streetball courts and open turn-by-turn directions. We never sell your location data or track you in the background without consent.'
  ),
  (
    '3. Community & Chat Content',
    'Match lobby chat messages and community-submitted court details are visible to other players. Abusive messages or users can be reported and blocked directly inside the chat.'
  ),
  (
    '4. Account Deletion',
    'You can permanently delete your MyParkZone account and associated personal data at any time from the Baller Profile screen.'
  ),
];

const List<(String, String)> _termsTr = [
  (
    '1. Topluluk Kuralları',
    'MyParkZone sokak basketbolu topluluğunda saygılı iletişim esastır. Hakaret, nefret söylemi, spam veya yanıltıcı saha/skor bildirimleri yasaktır.'
  ),
  (
    '2. Güvenlik ve Saha Kullanımı',
    'Açık hava sahalarındaki fiziksel maçlara katılım tamamen oyuncuların kendi sorumluluğundadır. Gece ışıklandırması ve zemin durumu topluluk bildirimlerine dayanır.'
  ),
  (
    '3. Hesap Güvenliği',
    'Hesap şifrenizin gizliliğinden siz sorumlusunuz. Kuralları ihlal eden hesaplar uyarılmaksızın askıya alınabilir.'
  ),
];

const List<(String, String)> _termsEn = [
  (
    '1. Community Conduct',
    'Respectful sportsmanship is required across MyParkZone. Harassment, hate speech, spam, or fraudulent court/score submissions are strictly prohibited.'
  ),
  (
    '2. Physical Safety & Courts',
    'Participation in outdoor pickup games is at your own risk. Court lighting, net status, and surface ratings are community-reported estimates.'
  ),
  (
    '3. Account Responsibility',
    'You are responsible for safeguarding your account credentials. Accounts violating community guidelines may be suspended.'
  ),
];
