import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/env.dart';

/// Ürün sınırları — bilinen kısıtlar.
class KnownLimitationsScreen extends StatelessWidget {
  const KnownLimitationsScreen({super.key});

  static const _items = <(String, String)>[
    (
      'Aile Girişi',
      'Mail velinindir. Çocuk ayrı hesap açmaz; veli kodu ile panele dönülür.',
    ),
    (
      'Bildirimler',
      'Günlük hatırlatmalar bu cihazda çalışır. '
          'Cihazlar arası anlık bildirim henüz yoktur.',
    ),
    (
      'Çevrimdışı Çalışma',
      'Bulut yokken etkinlikler bu cihazda saklanır ve gönderim kuyruğuna alınır. '
          'İnternet gelince kuyruk boşaltılır; girişte geçmiş buluttan geri yüklenir. '
          'Aile PIN’i yalnızca bu cihazdadır.',
    ),
    (
      'Ses ve Mikrofon',
      'Mikrofon yoksa veya izin verilmezse örnek kelimelerle ilerlenir; '
          'bu klinik konuşma değerlendirmesi değildir. '
          'Ses kapalıysa sesli okuma ve AAC susar.',
    ),
    (
      'Ağ',
      'Çevrimdışıysa çocuk ve veli panellerinde uyarı çıkar. '
          'Canlı kriz izleme veya harici kamera bu sürümde yoktur.',
    ),
    (
      'Yayın İmza',
      'Android key.properties yoksa yayın derlemesi debug imza kullanır. '
          'Mağaza için gerçek yükleme anahtarı gerekir.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return EducationChromeScaffold(
      title: 'Bilinen Kısıtlar',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () => lulunaGoBack(context, fallbackLocation: '/home'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          const EducationHubIntro(
            headline: 'Ürün Sınırları',
            subtitle: 'Şeffaflık listesi.',
          ),
            for (final item in _items) ...[
              LulunaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.$1,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: LulunaColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(item.$2, style: textTheme.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            TextButton.icon(
              onPressed: () async {
                final uri = Uri.parse(Env.websiteUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              icon: const Icon(Icons.language_rounded, size: 18),
              label: const Text('Web sitesi'),
            ),
            TextButton(
              onPressed: () async {
                final uri = Uri.parse(Env.privacyPolicyUrl);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              },
              child: Text(
                'Gizlilik politikası',
                style: textTheme.bodySmall?.copyWith(
                  color: LulunaColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
