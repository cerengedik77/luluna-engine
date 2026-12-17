import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../core/env.dart';
import '../engine/presentation/engine_providers.dart';
import 'kvkk_text.dart';
import 'pilot_consent.dart';

/// Pilot uygulaması ve gelişim motoru için velinin açık rıza ekranı.
///
/// Üç ayrı karar alınır; hiçbirini işaretlemeden de devam edilebilir
/// (rıza özgür iradeyle verilmelidir). İşaretlenmeyen amaç için veri
/// işlenmez.
class PilotConsentScreen extends ConsumerStatefulWidget {
  const PilotConsentScreen({super.key});

  @override
  ConsumerState<PilotConsentScreen> createState() => _PilotConsentScreenState();
}

class _PilotConsentScreenState extends ConsumerState<PilotConsentScreen> {
  late bool _behavioral;
  late bool _share;
  late bool _research;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    final current = ref.read(pilotConsentProvider);
    _behavioral = current?.behavioralData ?? false;
    _share = current?.shareWithTeacher ?? false;
    _research = current?.researchUse ?? false;
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final before = ref.read(pilotConsentProvider);
    await ref.read(pilotConsentProvider.notifier).decide(
          behavioralData: _behavioral,
          shareWithTeacher: _share,
          researchUse: _research,
        );
    // Davranış verisi rızası geri çekildiyse cihazdaki kayıtlar silinir.
    if (!_behavioral && (before?.behavioralData ?? false)) {
      await ref.read(telemetryRepositoryProvider).clearAll();
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/parent');
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final bullet = text.bodyMedium?.copyWith(height: 1.4);

    Widget point(String title, String body) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: RichText(
            text: TextSpan(
              style: bullet?.copyWith(color: LulunaColors.onSurface),
              children: [
                TextSpan(
                  text: '$title: ',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextSpan(text: body),
              ],
            ),
          ),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Pilot Uygulama Rızası')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Text(
              'LuLuna, çocuğunuzun oyun içindeki cevaplarından eğitsel gelişim '
              'göstergeleri üretir. Bu göstergeler tanı değildir. Aşağıdaki '
              'kararları ayrı ayrı verebilir, istediğiniz zaman Profil → '
              'Pilot Uygulama Rızası bölümünden değiştirebilirsiniz.',
              style: text.bodyLarge?.copyWith(height: 1.4),
            ),
            const SizedBox(height: 20),
            Text(
              'Aydınlatma',
              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            point('Veri sorumlusu', 'LuLuna (pilot aşamasındaki girişim). '
                'İletişim: ${KvkkText.contactEmail}. Tam metin: '
                '${Env.privacyPolicyUrl}'),
            point(
              'İşlenen veriler',
              'Cevaplar, cevap süreleri, ipucu ve yönerge tekrarı kullanımı, '
                  'dokunma ve duraksama zamanları. Kamera görüntüsü ve ses '
                  'kaydı bu amaçla kullanılmaz.',
            ),
            point(
              'Amaç',
              'Çocuğunuzun beceri gelişimini izlemek, oyunun zorluğunu ve ekran '
                  'uyaranını ona göre ayarlamak, öğretmene seans önerisi sunmak.',
            ),
            point(
              'Saklama',
              'Dokunma ve duraksama kayıtları yalnızca bu cihazda tutulur. '
                  'Cevaplar ve göstergeler Almanya’daki (Frankfurt, AB) Supabase '
                  'sunucularında şifreli saklanır; hesabınızı silince silinir.',
            ),
            point(
              'Aktarım',
              'Yalnızca davet kodu verdiğiniz öğretmenle ve aşağıda izin '
                  'verirseniz kimliksizleştirilmiş olarak pilot araştırma '
                  'ekibiyle paylaşılır. Reklam ya da ticari amaçla paylaşılmaz.',
            ),
            point(
              'Haklarınız',
              'KVKK 11. madde kapsamında verilere erişme, düzeltme, silme ve '
                  'rızanızı geri çekme hakkınız vardır. Gelişim takibi ya da '
                  'öğretmenle paylaşım kapalıysa yeni cevaplar buluta '
                  'gönderilmez, yalnızca bu cihazda kalır. Daha önce '
                  'kaydedilenlerin silinmesini ayrıca isteyebilirsiniz.',
            ),
            const SizedBox(height: 8),
            const Divider(),
            _ConsentTile(
              value: _behavioral,
              onChanged: (v) => setState(() => _behavioral = v),
              title: 'Gelişim takibi',
              body: 'Çocuğumun oyun içi davranış verilerinin eğitsel gelişim '
                  'gözlemi amacıyla işlenmesine açık rıza veriyorum.',
            ),
            _ConsentTile(
              value: _share,
              onChanged: (v) => setState(() => _share = v),
              title: 'Öğretmenle paylaşım',
              body: 'Bu verilerden üretilen göstergelerin, davet kodu verdiğim '
                  'öğretmenle paylaşılmasına açık rıza veriyorum.',
            ),
            _ConsentTile(
              value: _research,
              onChanged: (v) => setState(() => _research = v),
              title: 'Pilot araştırma (isteğe bağlı)',
              body: 'Kimliksizleştirilmiş verilerin pilot çalışmanın akademik '
                  'değerlendirmesinde kullanılmasına izin veriyorum.',
            ),
            const SizedBox(height: 8),
            if (!_behavioral)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Gelişim takibine izin vermezseniz oyunlar çalışır, ancak '
                  'göstergeler ve öneriler üretilmez.',
                  style: text.bodySmall?.copyWith(
                    color: LulunaColors.onSurfaceVariant,
                  ),
                ),
              ),
            LulunaPrimaryButton(
              label: 'Kararımı Kaydet',
              busy: _busy,
              onPressed: _busy ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}

class _ConsentTile extends StatelessWidget {
  const _ConsentTile({
    required this.value,
    required this.onChanged,
    required this.title,
    required this.body,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: value,
      onChanged: (v) => onChanged(v ?? false),
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(body),
    );
  }
}
