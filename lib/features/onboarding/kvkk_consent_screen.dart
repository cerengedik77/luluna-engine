import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/widgets/education_hub_ui.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../core/auth_error_mapper.dart';
import '../../data/models/auth_session.dart';
import '../../data/providers.dart';

/// İlk giriş sonrası KVKK / aydınlatma açık rızası (bir kez).
class KvkkConsentScreen extends ConsumerStatefulWidget {
  const KvkkConsentScreen({super.key});

  @override
  ConsumerState<KvkkConsentScreen> createState() => _KvkkConsentScreenState();
}

class _KvkkConsentScreenState extends ConsumerState<KvkkConsentScreen> {
  var _accepted = false;
  var _busy = false;
  var _textExpanded = false;
  String? _error;

  Future<void> _continue() async {
    if (!_accepted) {
      setState(() => _error = 'Devam etmek için onay kutusunu işaretleyin.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final kvkk = KvkkConsent(
        privacyNotice: true,
        dataProcessing: true,
        healthData: true,
        micCamera: true,
        consentedAt: DateTime.now(),
      );
      await ref.read(authStateProvider.notifier).updateKvkk(kvkk);
      if (mounted) context.go('/onboarding/permissions');
    } catch (_) {
      setState(() => _error = AuthErrorMapper.kvkkSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final canSubmit = _accepted && !_busy;

    return EducationChromeScaffold(
      title: 'Açık Rıza',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () {
        // Önce auth'a çık; signOut yavaş olsa bile redirect /auth'a izin verir.
        context.go('/auth');
        Future<void>(() async {
          try {
            await ref.read(appStateProvider.notifier).clearRole();
            await ref.read(authStateProvider.notifier).signOut();
            ref.read(loginPathProvider.notifier).clear();
          } catch (_) {
            // Geri navigasyon zaten yapıldı.
          }
        });
      },
      bottomBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LulunaCard(
                elevated: false,
                padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Checkbox(
                      value: _accepted,
                      onChanged: (v) => setState(() => _accepted = v ?? false),
                      activeColor: LulunaColors.button,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 6),
                        child: RichText(
                          text: TextSpan(
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 13,
                              height: 1.4,
                              color: const Color(0xFF334155),
                            ),
                            children: const [
                              TextSpan(
                                text: 'Aydınlatma metnini okudum / okuma fırsatım oldu. ',
                                style: TextStyle(fontWeight: FontWeight.w700),
                              ),
                              TextSpan(
                                text: 'Hesap, profil, ilerleme ve (izin verirsem) mikrofon verilerimin öğrenme için işlenmesine ',
                              ),
                              TextSpan(
                                text: 'açık rıza veriyorum.',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF253974),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: const TextStyle(
                    color: LulunaColors.error,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              LulunaPrimaryButton(
                label: 'Onayla ve Devam Et',
                icon: Icons.arrow_forward_rounded,
                busy: _busy,
                onPressed: canSubmit ? _continue : null,
              ),
            ],
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          // Rozet & Başlık
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFEEF2FB),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF4458AC),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'İlk Giriş Bilgilendirmesi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF4458AC),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'KVKK ve Açık Rıza Onayı',
            style: textTheme.headlineSmall?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: LulunaColors.onSurface,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 16),

          // Bilgilendirme Kartı (Tek seferlik onay)
          LulunaCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: Color(0xFFD1FAE5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Color(0xFF059669),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: textTheme.bodyMedium?.copyWith(
                        color: const Color(0xFF334155),
                        height: 1.45,
                        fontSize: 13.5,
                      ),
                      children: const [
                        TextSpan(
                          text: 'Öğrenme hizmeti için verilerinizin işlenmesine ',
                        ),
                        TextSpan(
                          text: 'yalnızca bir kez',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        TextSpan(
                          text: ' onay veriyorsunuz. Sonraki girişlerde tekrar sorulmaz.',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Aydınlatma Metnini İncele Kartı
          LulunaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => setState(() => _textExpanded = !_textExpanded),
                  borderRadius: BorderRadius.circular(12),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEEF2FB),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.description_outlined,
                          color: Color(0xFF4458AC),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Aydınlatma Metnini İncele',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                                color: LulunaColors.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Özel eğitim ve veri koruma ilkeleri',
                              style: textTheme.bodySmall?.copyWith(
                                color: LulunaColors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: Color(0xFFF8FAFC),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _textExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                const SizedBox(height: 16),

                // Özet maddeler
                const _BulletPoint(
                  title: 'Öğrenci Gelişim Takibi',
                  description:
                      'Özel eğitim programı kapsamındaki bireysel ilerleme, etkinlik performansları ve rozet kayıtları güvenle tutulur.',
                ),
                const SizedBox(height: 12),
                const _BulletPoint(
                  title: 'Mikrofon ve Ses İzni',
                  description:
                      'Yalnızca telaffuz, dil terapisi ve konuşma egzersizlerinde anlık geri bildirim için kullanılır; ham ses kaydı depolanmaz.',
                ),
                const SizedBox(height: 12),
                const _BulletPoint(
                  title: 'Üçüncü Taraflar',
                  description:
                      'Bilgileriniz asla ticari reklam, pazarlama amacıyla üçüncü şahıs veya kurumlarla paylaşılmaz.',
                ),
                const SizedBox(height: 12),
                const _BulletPoint(
                  title: 'Veri Güvenliği ve Saklama',
                  description:
                      'Tüm verileriniz şifreli bulut altyapısında barındırılır. Dilediğiniz zaman profilinizden verilerinizin silinmesini talep edebilirsiniz.',
                ),
                const SizedBox(height: 12),
                const _BulletPoint(
                  title: 'Pedagojik İçerik Uyarlaması',
                  description:
                      'Sunulan etkinlikler tamamen çocuğun gelişim seviyesine uyarlanır; veriler harici ticari amaçlarla kullanılmaz.',
                ),

                // Genişletildiğinde tam hukuki aydınlatma metni
                if (_textExpanded) ...[
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFE2E8F0)),
                  const SizedBox(height: 16),
                  Text(
                    'Detaylı KVKK Aydınlatma Metni',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: LulunaColors.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _KvkkFullLegalText(textTheme: textTheme),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Maddeli metin satırı
class _BulletPoint extends StatelessWidget {
  const _BulletPoint({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 6,
          height: 6,
          margin: const EdgeInsets.only(top: 6, right: 10),
          decoration: const BoxDecoration(
            color: Color(0xFF4458AC),
            shape: BoxShape.circle,
          ),
        ),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(
                fontSize: 13,
                height: 1.45,
                color: Color(0xFF475569),
              ),
              children: [
                TextSpan(
                  text: '$title: ',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                TextSpan(text: description),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Genişletilmiş tam kanuni metin
class _KvkkFullLegalText extends StatelessWidget {
  const _KvkkFullLegalText({required this.textTheme});

  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final headingStyle = textTheme.labelLarge?.copyWith(
      fontWeight: FontWeight.w700,
      color: LulunaColors.onSurface,
    );
    final bodyStyle = textTheme.bodySmall?.copyWith(
      color: const Color(0xFF64748B),
      height: 1.45,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('1. Veri Sorumlusunun Kimliği', style: headingStyle),
        const SizedBox(height: 4),
        Text(
          'LuLuna olarak, 6698 sayılı KVKK kapsamında kişisel verileriniz veri sorumlusu '
          'sıfatıyla işlenmektedir. Amacımız, özel eğitime gereksinim duyan bireyler için '
          'öğrenme süreçlerini şeffaf, güvenli ve pedagojik olarak sunmaktır.',
          style: bodyStyle,
        ),
        const SizedBox(height: 10),
        Text('2. İşlenen Veriler ve Amaçları', style: headingStyle),
        const SizedBox(height: 4),
        Text(
          'Hesap bilgileri, çocuk profil tercihleri, öğrenme modu, başarı yüzdeleri ve '
          'yalnızca izin verilen egzersizlerde anlık telaffuz doğrulaması için mikrofon verisi işlenir.',
          style: bodyStyle,
        ),
        const SizedBox(height: 10),
        Text('3. Veri Güvenliği ve Haklarınız', style: headingStyle),
        const SizedBox(height: 4),
        Text(
          'Verileriniz güvenli sunucularda tutulur; KVKK m.11 kapsamındaki tüm haklarınızı '
          'Profil sayfasındaki Hesap ve Veri menüsünden ya da iletisim.luluna@gmail.com adresinden kullanabilirsiniz.',
          style: bodyStyle,
        ),
      ],
    );
  }
}
