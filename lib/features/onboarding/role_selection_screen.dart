import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/app_features.dart';
import '../../data/models/user_role.dart';
import '../../data/providers.dart';

/// Eski rol seçim ekranı — giriş yolu auth’ta belirlenir.
/// Buraya düşülürse güvenli varsayılan rol atanır (çıkış YAPILMAZ).
class RoleSelectionScreen extends ConsumerStatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  ConsumerState<RoleSelectionScreen> createState() =>
      _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends ConsumerState<RoleSelectionScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final path = ref.read(loginPathProvider);
      final role = (!AppFeatures.enableTeacher || path != LoginPath.teacher)
          ? UserRole.parent
          : UserRole.teacher;
      try {
        await ref.read(appStateProvider.notifier).selectRole(role);
      } catch (_) {
        // Yerel rol yine de yazılmış olabilir; yönlendir.
      }
      if (!mounted) return;
      final auth = ref.read(authStateProvider);
      if (auth == null) {
        context.go('/auth');
        return;
      }
      if (!auth.isReady) {
        context.go('/onboarding/consent');
        return;
      }
      context.go('/onboarding/permissions');
    });
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator()),
    );
  }
}
