import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/family/data/child_registry.dart';

import '../core/app_features.dart';
import '../core/env.dart';
import '../features/engine/data/attempt_meta_store.dart';
import '../features/family/data/student_invite_repository.dart';
import 'models/auth_session.dart';
import 'models/child_profile.dart';
import 'models/family_linking.dart';
import 'models/student_profile.dart';
import 'models/user_role.dart';
import 'repositories/auth_repository.dart';
import 'repositories/education_accessibility_repository.dart';
import 'repositories/education_demo_repository.dart';
import 'repositories/education_repository.dart';
import 'repositories/profile_repository.dart';
import 'repositories/supabase_auth_repository.dart';
import 'repositories/supabase_education_repository.dart';
import 'services/connectivity_service.dart';
import 'services/education_progress_sync.dart';
import 'services/permissions_service.dart';
import 'services/progress_hydration.dart';
import 'services/speech_service.dart';

/// main() içinde gerçek instance ile override edilir.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('main() içinde override edilmeli'),
);

final connectivityServiceProvider = Provider<ConnectivityService>(
  (ref) => ConnectivityPlusService(),
);

final connectivityOnlineProvider = StreamProvider<bool>((ref) async* {
  final svc = ref.watch(connectivityServiceProvider);
  yield await svc.isOnline;
  yield* svc.onStatusChanged;
});

/// Auth öncesi giriş yolu — rol seçiminin yerine geçer.
enum LoginPath { family, teacher }

final loginPathProvider = NotifierProvider<LoginPathNotifier, LoginPath?>(
  LoginPathNotifier.new,
);

class LoginPathNotifier extends Notifier<LoginPath?> {
  @override
  LoginPath? build() => null;

  void setPath(LoginPath path) => state = path;

  void clear() => state = null;
}

/// Eski demo e-posta → rol (yalnızca testler). Üretimde kullanılmaz.
UserRole? accountRoleForEmail(String email) {
  // Gerçek hesaplarda rol giriş yolundan gelir; demo eşlemesi kapalı.
  return null;
}

bool roleMatchesLoginPath(UserRole role, LoginPath path) {
  if (path == LoginPath.teacher) {
    if (!AppFeatures.enableTeacher) return false;
    return role == UserRole.teacher || role == UserRole.admin;
  }
  return role == UserRole.student || role == UserRole.parent;
}

/// Giriş yolu + hesap e-postasına göre atanacak rol (uyumsuzsa null).
UserRole? resolveRoleForLogin({
  required String email,
  required LoginPath path,
}) {
  final fromAccount = accountRoleForEmail(email);
  if (fromAccount != null) {
    return roleMatchesLoginPath(fromAccount, path) ? fromAccount : null;
  }
  // Bilinmeyen hesap: yol ile bağla (veli/çocuk → parent; öğretmen → teacher).
  if (path == LoginPath.teacher && AppFeatures.enableTeacher) {
    return UserRole.teacher;
  }
  return UserRole.parent;
}

/// Supabase client. `Env.hasSupabase` false ise null (Demo Mode).
final supabaseClientProvider = Provider<SupabaseClient?>((ref) {
  if (!Env.hasSupabase) return null;
  return Supabase.instance.client;
});

/// Velinin seçili çocuğu. Değişince profil ve öğrenci kimliği yeniden okunur.
final activeChildProvider =
    NotifierProvider<ActiveChildNotifier, String>(ActiveChildNotifier.new);

class ActiveChildNotifier extends Notifier<String> {
  String _prefKey(String uid) => 'active_child_v1_$uid';

  @override
  String build() {
    final uid = ref.watch(authStateProvider.select((s) => s?.userId)) ?? '';
    final key =
        ref.watch(sharedPreferencesProvider).getString(_prefKey(uid)) ?? '';
    FamilyLinking.activeChildKey = key;
    return key;
  }

  Future<void> select(String key) async {
    final uid = ref.read(authStateProvider)?.userId ?? '';
    await ref.read(sharedPreferencesProvider).setString(_prefKey(uid), key);
    FamilyLinking.activeChildKey = key;
    state = key;
  }
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  ref.watch(activeChildProvider);
  final userId = ref.watch(authStateProvider.select((s) => s?.userId));
  return ProfileRepository(
    ref.watch(sharedPreferencesProvider),
    userId: userId,
    client: ref.watch(supabaseClientProvider),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseAuthRepository(prefs, client);
  return LocalAuthRepository(prefs);
});

final permissionsServiceProvider = Provider<PermissionsService>((ref) {
  final userId = ref.watch(authStateProvider.select((s) => s?.userId));
  return PermissionsService(
    ref.watch(sharedPreferencesProvider),
    userId: userId,
  );
});

final speechServiceProvider = Provider<SpeechService>(
  (ref) => FlutterTtsSpeechService(),
);

final educationRepositoryProvider = Provider<EducationRepository>((ref) {
  final demo = InMemoryEducationRepository();
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return demo;
  return FallbackEducationRepository(
    primary: SupabaseEducationRepository(client),
    fallback: demo,
  );
});

final educationDemoRepositoryProvider = educationRepositoryProvider;

final educationProgressSyncProvider = Provider<EducationProgressSync>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const NoopEducationProgressSync();
  final meta = AttemptMetaStore(ref.watch(sharedPreferencesProvider));
  return SupabaseEducationProgressSync(
    client,
    ref.watch(sharedPreferencesProvider),
    trialFields: meta.cloudFields,
    metaSink: meta.putAllMissing,
  );
});

final educationAccessibilityRepositoryProvider =
    Provider<EducationAccessibilityRepository>((ref) {
  return EducationAccessibilityRepository(
    ref.watch(sharedPreferencesProvider),
  );
});

final educationAccessibilityProvider =
    NotifierProvider<EducationAccessibilityNotifier, AccessibilitySettings>(
  EducationAccessibilityNotifier.new,
);

class EducationAccessibilityNotifier extends Notifier<AccessibilitySettings> {
  @override
  AccessibilitySettings build() {
    return ref.watch(educationAccessibilityRepositoryProvider).load();
  }

  Future<void> update(AccessibilitySettings next) async {
    state = next;
    await ref.read(educationAccessibilityRepositoryProvider).save(next);
  }
}

extension AccessibilitySettingsUi on AccessibilitySettings {
  double get textScaleFactor => switch (textSize) {
        TextScale.small => 1.0,
        TextScale.medium => 1.15,
        TextScale.large => 1.35,
      };
}

final currentStudentProfileProvider = FutureProvider.autoDispose((ref) async {
  ref.watch(activeChildProvider);
  final auth = ref.watch(authStateProvider);
  final uid = FamilyLinking.studentRecordId(
    authUserId: auth?.userId ?? '',
    email: auth?.email,
  );
  return ref.watch(educationRepositoryProvider).studentByUserId(uid);
});

final studentInviteRepositoryProvider = Provider<StudentInviteRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client != null) return SupabaseStudentInviteRepository(client);
  return LocalStudentInviteRepository(
    ref.watch(sharedPreferencesProvider),
    // Yerel modda çocuğun denemeleri velinin oturum kimliğiyle kaydedilir;
    // öğretmen bağlandığında aynı kimliği görmeli.
    studentRecordId: () {
      final auth = ref.read(authStateProvider);
      return FamilyLinking.studentRecordId(
        authUserId: auth?.userId ?? '',
        email: auth?.email,
      );
    },
  );
});

final parentInviteCodeProvider = FutureProvider.autoDispose<String?>((ref) async {
  ref.watch(appStateProvider.select((s) => s.profile?.name));
  return ref.watch(studentInviteRepositoryProvider).loadInviteCode();
});

final teacherStudentsProvider = FutureProvider.autoDispose((ref) async {
  final uid = ref.watch(authStateProvider)?.userId ?? '';
  final invite = ref.watch(studentInviteRepositoryProvider);
  if (Env.isDemoMode) {
    return invite.localLinkedStudents();
  }
  if (uid.isEmpty) return const <StudentProfile>[];
  return ref.watch(educationRepositoryProvider).studentsForTeacher(uid);
});

/// Giriş ekranında bir kez gösterilecek markalı bildirim (ör. şifre güncellendi).
final authFlashMessageProvider =
    NotifierProvider<AuthFlashMessageNotifier, String?>(
  AuthFlashMessageNotifier.new,
);

class AuthFlashMessageNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setMessage(String message) => state = message;

  String? take() {
    final value = state;
    state = null;
    return value;
  }
}

/// Şifre sıfırlama linkinden gelen recovery oturumu (normal panele gitme).
final passwordRecoveryProvider =
    NotifierProvider<PasswordRecoveryNotifier, bool>(
  PasswordRecoveryNotifier.new,
);

class PasswordRecoveryNotifier extends Notifier<bool> {
  static const _lockKey = 'auth_password_recovery_lock_v1';

  @override
  bool build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return prefs.getBool(_lockKey) ?? false;
  }

  void activate() {
    state = true;
    ref.read(sharedPreferencesProvider).setBool(_lockKey, true);
  }

  void clear() {
    state = false;
    ref.read(sharedPreferencesProvider).remove(_lockKey);
  }
}

bool _uriLooksLikePasswordRecovery(Uri uri) {
  if (uri.path.contains('reset-password')) return true;
  if (uri.queryParameters['type'] == 'recovery') return true;
  if (uri.fragment.contains('type=recovery')) return true;
  // Mobil deep link: #access_token=...&type=recovery
  try {
    final frag = uri.fragment;
    if (frag.isNotEmpty) {
      final params = Uri.splitQueryString(
        frag.startsWith('/') ? frag.substring(1) : frag,
      );
      if (params['type'] == 'recovery') return true;
    }
  } catch (_) {}
  return false;
}

class AuthStateNotifier extends Notifier<AuthSession?> {
  /// Çıkış sonrası loadSession'ın oturumu geri getirmesini engeller.
  var _forceSignedOut = false;

  @override
  AuthSession? build() {
    final repo = ref.watch(authRepositoryProvider);
    final client = ref.watch(supabaseClientProvider);
    // Cold start / deep link: recovery URI varsa paneli kilitle.
    if (_uriLooksLikePasswordRecovery(Uri.base)) {
      Future.microtask(
        () => ref.read(passwordRecoveryProvider.notifier).activate(),
      );
    }
    // Google OAuth (web) oturumu URL'den geldikten sonra state'i yenile.
    if (client != null) {
      final sub = client.auth.onAuthStateChange.listen((data) async {
        if (_forceSignedOut) {
          state = null;
          return;
        }
        if (data.event == AuthChangeEvent.passwordRecovery) {
          // Kilidi state’ten önce kur — AuthGate panele kaçmasın.
          ref.read(passwordRecoveryProvider.notifier).activate();
          state = await repo.syncKvkkFromRemote() ?? repo.loadSession();
          return;
        }
        if (data.session != null) {
          // Bazı ortamlarda recovery `signedIn` olarak da gelebilir.
          if (_uriLooksLikePasswordRecovery(Uri.base) ||
              ref.read(passwordRecoveryProvider)) {
            ref.read(passwordRecoveryProvider.notifier).activate();
          }
          state = await repo.syncKvkkFromRemote() ?? repo.loadSession();
        } else if (data.event == AuthChangeEvent.signedOut) {
          state = null;
        }
      });
      ref.onDispose(sub.cancel);
    }
    if (_forceSignedOut) return null;
    final initial = repo.loadSession();
    // Yerel KVKK yoksa buluttan doldur — ikinci girişte consent atlanır.
    if (initial != null && !initial.isReady) {
      Future.microtask(() async {
        if (_forceSignedOut) return;
        final synced = await repo.syncKvkkFromRemote();
        if (synced != null) state = synced;
      });
    }
    return initial;
  }

  Future<void> registerEmail({
    required String email,
    required String password,
    String? displayName,
    String? appRole,
  }) async {
    _forceSignedOut = false;
    final repo = ref.read(authRepositoryProvider);
    await repo.registerEmail(
      email: email,
      password: password,
      displayName: displayName,
      appRole: appRole,
    );
    // Supabase e-posta onayı açıksa oturum olmayabilir.
    state = await repo.syncKvkkFromRemote() ?? repo.loadSession();
  }

  Future<void> signInEmail({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    _forceSignedOut = false;
    final repo = ref.read(authRepositoryProvider);
    await repo.signInEmail(
      email: email,
      password: password,
      rememberMe: rememberMe,
    );
    state = await repo.syncKvkkFromRemote() ?? repo.loadSession();
  }

  Future<void> signInWithGoogle({bool rememberMe = true}) async {
    _forceSignedOut = false;
    final repo = ref.read(authRepositoryProvider);
    await repo.signInWithGoogle(rememberMe: rememberMe);
    state = await repo.syncKvkkFromRemote() ?? repo.loadSession();
  }

  Future<void> requestPasswordReset(String email) async {
    await ref.read(authRepositoryProvider).requestPasswordReset(email);
  }

  Future<void> ensurePasswordRecoverySession() async {
    await ref.read(authRepositoryProvider).ensurePasswordRecoverySession();
    ref.read(passwordRecoveryProvider.notifier).activate();
    state = await ref.read(authRepositoryProvider).syncKvkkFromRemote() ??
        ref.read(authRepositoryProvider).loadSession();
  }

  Future<void> updatePassword(String newPassword) async {
    await ref.read(authRepositoryProvider).updatePassword(newPassword);
    ref.read(passwordRecoveryProvider.notifier).clear();
  }

  Future<void> updateKvkk(KvkkConsent kvkk) async {
    await ref.read(authRepositoryProvider).updateKvkk(kvkk);
    state = ref.read(authRepositoryProvider).loadSession();
  }

  /// İkinci girişte KVKK ekranını atlamak için bulut senkronu.
  Future<void> ensureKvkkSynced() async {
    if (_forceSignedOut) return;
    final synced = await ref.read(authRepositoryProvider).syncKvkkFromRemote();
    if (synced != null) state = synced;
  }

  Future<void> signOut() async {
    _forceSignedOut = true;
    state = null;
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {}
    state = null;
  }

  Future<void> deleteAccount() async {
    _forceSignedOut = true;
    await ref.read(authRepositoryProvider).deleteAccount();
    state = null;
  }
}

final authStateProvider = NotifierProvider<AuthStateNotifier, AuthSession?>(
  AuthStateNotifier.new,
);

class AppState {
  const AppState({this.role, this.profile});

  final UserRole? role;
  final ChildProfile? profile;

  bool get onboardingComplete {
    if (role == null) return false;
    if (role == UserRole.student ||
        role == UserRole.teacher ||
        role == UserRole.admin ||
        role == UserRole.parent) {
      return true;
    }
    return profile != null;
  }
}

class AppStateNotifier extends Notifier<AppState> {
  @override
  AppState build() {
    final repo = ref.watch(profileRepositoryProvider);
    ref.listen<AsyncValue<bool>>(connectivityOnlineProvider, (prev, next) {
      final online = next.asData?.value;
      if (online == true) {
        Future.microtask(() async {
          await ref.read(educationProgressSyncProvider).flushQueue();
          await hydrateProgressFromCloud();
        });
      }
    });
    _syncRemoteIfAvailable(repo);
    return AppState(
      role: repo.loadRole(),
      profile: repo.loadProfile(),
    );
  }

  void _syncRemoteIfAvailable(ProfileRepository repo) {
    Future.microtask(() async {
      final remoteRole = await repo.fetchRemoteRole();
      if (remoteRole != null && state.role == null) {
        await repo.saveRole(remoteRole);
        state = AppState(role: remoteRole, profile: state.profile);
      }
      final remote = await repo.fetchRemoteProfile();
      if (remote != null) {
        state = AppState(role: state.role ?? remoteRole, profile: remote);
      }
      await hydrateProgressFromCloud();
    });
  }

  /// Buluttaki etkinlik geçmişini yerel analitik cache'e yazar.
  Future<void> hydrateProgressFromCloud() async {
    final changed = await hydrateLocalProgress(
      prefs: ref.read(sharedPreferencesProvider),
      sync: ref.read(educationProgressSyncProvider),
    );
    if (changed) {
      // Analitik ekranları yeniden okusun (provider bump opsiyonel).
      state = AppState(role: state.role, profile: state.profile);
    }
  }

  Future<void> refreshProfile() async {
    final remote = await ref.read(profileRepositoryProvider).fetchRemoteProfile();
    if (remote != null) {
      state = AppState(role: state.role, profile: remote);
    }
  }

  Future<void> selectRole(UserRole role) async {
    await ref.read(profileRepositoryProvider).saveRole(role);
    state = AppState(role: role, profile: state.profile);
    final client = ref.read(supabaseClientProvider);
    final userId = client?.auth.currentUser?.id;
    if (client != null && userId != null) {
      try {
        await client.from('profiles').upsert({
          'id': userId,
          'role': role.name,
          'full_name': state.profile?.name,
          'display_name': state.profile?.name,
          'updated_at': DateTime.now().toIso8601String(),
        });
      } catch (_) {
        // Yerel rol yeterli; bulut senkronu sonra tekrar dener.
      }
    }
  }

  Future<void> clearRole() async {
    await ref.read(profileRepositoryProvider).clearRole();
    state = AppState(profile: state.profile);
  }

  Future<void> saveProfile(ChildProfile profile) async {
    await ref.read(profileRepositoryProvider).saveProfile(profile);
    state = AppState(role: state.role, profile: profile);
    // Çocuk listesindeki adı güncel tut (birden çok çocuklu veli).
    final uid = ref.read(authStateProvider)?.userId ?? '';
    final registry = ChildRegistry(ref.read(sharedPreferencesProvider), uid);
    final key = FamilyLinking.activeChildKey;
    await registry.rename(
      key,
      profile.name.trim(),
      firstChildName: key.isEmpty ? profile.name.trim() : '',
    );
    if (state.role == UserRole.parent &&
        ref.read(supabaseClientProvider) != null) {
      await ref
          .read(studentInviteRepositoryProvider)
          .ensureParentChildInvite(profile);
    }
  }

  Future<void> reset() async {
    await ref.read(profileRepositoryProvider).clear();
    state = const AppState();
  }
}

final appStateProvider = NotifierProvider<AppStateNotifier, AppState>(
  AppStateNotifier.new,
);
