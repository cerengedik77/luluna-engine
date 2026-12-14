import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/user_role.dart';
import '../../../data/providers.dart';
import '../../../data/repositories/family_session_repository.dart';

final familySessionRepositoryProvider = Provider<FamilySessionRepository>((ref) {
  final userId = ref.watch(authStateProvider.select((s) => s?.userId));
  return FamilySessionRepository(
    ref.watch(sharedPreferencesProvider),
    userId: userId,
  );
});

final familySurfaceProvider =
    NotifierProvider<FamilySurfaceNotifier, FamilySurface>(
  FamilySurfaceNotifier.new,
);

class FamilySurfaceNotifier extends Notifier<FamilySurface> {
  @override
  FamilySurface build() {
    return ref.watch(familySessionRepositoryProvider).loadSurface();
  }

  Future<void> setSurface(FamilySurface surface) async {
    await ref.read(familySessionRepositoryProvider).saveSurface(surface);
    state = surface;
  }
}

/// Veli hesabı + çocuğun öğrenme yüzeyi (ayrı öğrenci login’i değil).
final isFamilyChildModeProvider = Provider<bool>((ref) {
  return ref.watch(appStateProvider).role == UserRole.parent &&
      ref.watch(familySurfaceProvider) == FamilySurface.child;
});
