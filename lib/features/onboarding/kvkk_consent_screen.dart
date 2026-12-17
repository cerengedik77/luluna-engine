import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/widgets/education_hub_ui.dart';
import '../../core/auth_error_mapper.dart';
import '../../data/models/auth_session.dart';
import '../../data/models/user_role.dart';
import '../../data/providers.dart';
import '../consent/kvkk_document.dart';
import '../consent/kvkk_text.dart';
import '../consent/pilot_consent.dart';

/// İlk girişte KVKK aydınlatma metni ve açık rıza (bir kez).
///
/// Yaygın uygulamalardaki gibi: kaydırılabilir tam metin ve tek onay.
class KvkkConsentScreen extends ConsumerStatefulWidget {
  const KvkkConsentScreen({super.key});

  @override
  ConsumerState<KvkkConsentScreen> createState() => _KvkkConsentScreenState();
}

class _KvkkConsentScreenState extends ConsumerState<KvkkConsentScreen> {
  var _accepted = false;
  var _busy = false;
  String? _error;

  bool get _isTeacher {
    final role = ref.read(appStateProvider).role;
    return role == UserRole.teacher || role == UserRole.admin;
  }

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
        healthData: !_isTeacher,
        // Mikrofon izni ayrıca telefonun kendi izin penceresiyle sorulur.
        micCamera: true,
        consentedAt: DateTime.now(),
      );
      await ref.read(authStateProvider.notifier).updateKvkk(kvkk);
      // Velinin tek onayı gelişim takibini ve öğretmenle paylaşımı da kapsar;
      // ayrı bir rıza ekranı açılmaz.
      if (!_isTeacher) {
        await ref.read(pilotConsentProvider.notifier).decide(
              behavioralData: true,
              shareWithTeacher: true,
              researchUse: false,
            );
      }
      if (mounted) context.go('/onboarding/permissions');
    } catch (_) {
      setState(() => _error = AuthErrorMapper.kvkkSaveFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(appStateProvider).role;
    final teacher = role == UserRole.teacher || role == UserRole.admin;
    return EducationChromeScaffold(
      title: 'KVKK Aydınlatma Metni',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () {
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
      bottomBar: KvkkAcceptBar(
        accepted: _accepted,
        onChanged: (v) => setState(() => _accepted = v),
        onSubmit: _continue,
        busy: _busy,
        error: _error,
        label: teacher ? KvkkText.acceptTeacher : KvkkText.acceptParent,
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        child: KvkkDocument(teacher: teacher),
      ),
    );
  }
}
