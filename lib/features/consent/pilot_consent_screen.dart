import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/widgets/education_hub_ui.dart';
import '../engine/presentation/engine_providers.dart';
import 'kvkk_document.dart';
import 'kvkk_text.dart';
import 'pilot_consent.dart';

/// Velinin KVKK onayı (güncel metin) ve gerektiğinde rızanın geri çekilmesi.
///
/// Metin güncellenince bir kez yeniden sorulur. Profil sayfasından açılınca
/// metni gösterir ve rızayı geri çekme seçeneği sunar.
class PilotConsentScreen extends ConsumerStatefulWidget {
  const PilotConsentScreen({super.key});

  @override
  ConsumerState<PilotConsentScreen> createState() => _PilotConsentScreenState();
}

class _PilotConsentScreenState extends ConsumerState<PilotConsentScreen> {
  var _accepted = false;
  var _busy = false;

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/parent');
    }
  }

  Future<void> _accept() async {
    setState(() => _busy = true);
    await ref.read(pilotConsentProvider.notifier).decide(
          behavioralData: true,
          shareWithTeacher: true,
          researchUse: false,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    _leave();
  }

  Future<void> _withdraw() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rızayı geri çek'),
        content: const Text(
          'Bundan sonra çocuğunuzun cevapları buluta gönderilmez, öğretmenle '
          'paylaşılmaz ve gelişim göstergesi üretilmez. Oyunlar çalışmaya '
          'devam eder. Daha önce kaydedilen verilerin silinmesi için hesabınızı '
          'silebilir ya da ${KvkkText.contactEmail} adresine yazabilirsiniz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Geri çek'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(pilotConsentProvider.notifier).decide(
          behavioralData: false,
          shareWithTeacher: false,
          researchUse: false,
        );
    await ref.read(telemetryRepositoryProvider).clearAll();
    if (mounted) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(pilotConsentProvider);
    final given = (current?.isCurrent ?? false) &&
        (current?.behavioralData ?? false);

    return EducationChromeScaffold(
      title: 'KVKK Aydınlatma Metni',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: _leave,
      bottomBar: given
          ? Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: SafeArea(
                top: false,
                child: Row(
                  children: [
                    const Icon(Icons.check_circle,
                        color: LulunaColors.button, size: 20),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Onay verdiniz.',
                        style: TextStyle(fontSize: 13),
                      ),
                    ),
                    TextButton(
                      onPressed: _withdraw,
                      child: const Text('Rızamı geri çek'),
                    ),
                  ],
                ),
              ),
            )
          : KvkkAcceptBar(
              accepted: _accepted,
              onChanged: (v) => setState(() => _accepted = v),
              onSubmit: _accept,
              busy: _busy,
              label: KvkkText.acceptParent,
            ),
      body: const Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: KvkkDocument(),
      ),
    );
  }
}
