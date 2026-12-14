import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme.dart';
import '../../app/widgets/education_hub_ui.dart';
import '../../app/widgets/luluna_ui.dart';
import '../../data/models/user_role.dart';
import '../../data/providers.dart';
import '../../data/repositories/family_session_repository.dart';
import '../family/presentation/family_session_providers.dart';

/// Onboarding — isteğe bağlı ses / bildirim izinleri.
class PermissionsIntroScreen extends ConsumerStatefulWidget {
  const PermissionsIntroScreen({super.key});

  @override
  ConsumerState<PermissionsIntroScreen> createState() =>
      _PermissionsIntroScreenState();
}

class _PermissionsIntroScreenState
    extends ConsumerState<PermissionsIntroScreen> {
  var _busy = false;
  String? _status;

  Future<void> _request() async {
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      final snap = await ref.read(permissionsServiceProvider).requestAll();
      if (!mounted) return;
      final granted = [
        if (snap.microphone.isGranted) 'Mikrofon',
        if (snap.notification.isGranted) 'Bildirim',
      ];
      setState(() {
        _status = granted.isEmpty
            ? 'İzin verilmedi; Ayarlar’dan sonra açabilirsiniz. Devam ediliyor…'
            : 'Verildi: ${granted.join(', ')}';
      });
    } catch (_) {
      // Servis zaten yutar; yine de güvenli tarafta kal.
      await ref.read(permissionsServiceProvider).markIntroSeen();
      if (!mounted) return;
      setState(() {
        _status =
            'İzinler alınamadı; şimdilik geçiliyor. İstediğiniz zaman '
            'Ayarlar’dan açabilirsiniz.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (mounted) _continueFlow();
  }

  Future<void> _skip() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(permissionsServiceProvider).markIntroSeen();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (mounted) _continueFlow();
  }

  /// Rol seçim ekranına gitme — o ekran oturumu kapatır.
  /// Rol zaten auth’ta atanır; ana ekrana yönlendir.
  void _continueFlow() {
    final role = ref.read(appStateProvider).role;
    if (role == UserRole.teacher || role == UserRole.admin) {
      context.go('/teacher');
    } else if (role == UserRole.parent) {
      final childSurface =
          ref.read(familySurfaceProvider) == FamilySurface.child;
      final hasPin = ref.read(familySessionRepositoryProvider).hasPin;
      context.go(childSurface && hasPin ? '/student' : '/parent');
    } else {
      context.go('/student');
    }
  }

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: 'İzinler',
      wrapAccessibility: false,
      pinHeader: false,
      onBack: () async {
        await ref.read(authStateProvider.notifier).signOut();
        if (context.mounted) context.go('/auth');
      },
      bottomBar: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            LulunaPrimaryButton(
              label: 'İzinleri Ver',
              busy: _busy,
              onPressed: _busy ? null : _request,
            ),
            const SizedBox(height: 12),
            LulunaSecondaryButton(
              label: 'Şimdilik Geç',
              onPressed: _busy ? null : _skip,
            ),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
          const EducationHubIntro(
            headline: 'Daha İyi Bir Deneyim İçin',
            pillLabel: 'İsteğe Bağlı',
            subtitle:
                'Sesli yönerge ve hatırlatmalar için isteğe bağlı izinler. '
                'Şimdilik geçebilirsiniz.',
          ),
          const _PermRow(
            icon: Icons.volume_up_outlined,
            title: 'Mikrofon / Ses',
            subtitle: 'Sesli yönergeler (isteğe bağlı)',
          ),
          const SizedBox(height: 12),
          const _PermRow(
            icon: Icons.notifications_outlined,
            title: 'Bildirimler',
            subtitle: 'Çalışma hatırlatmaları (isteğe bağlı)',
          ),
          // Kamera satırı (Nesneleri Tanıma) şimdilik gizlendi.
          if (_status != null) ...[
            const SizedBox(height: 16),
            Text(
              _status!,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          ],
        ),
      ),
    );
  }
}

class _PermRow extends StatelessWidget {
  const _PermRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return LulunaCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          LulunaIconBadge(
            icon: icon,
            size: 48,
            backgroundColor:
                LulunaColors.primaryContainer.withValues(alpha: 0.1),
            foregroundColor: LulunaColors.primaryContainer,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
