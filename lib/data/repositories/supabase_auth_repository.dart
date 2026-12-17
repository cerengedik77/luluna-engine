import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../core/auth_error_mapper.dart';
import '../../core/auth_redirect.dart';
import '../../core/env.dart';
import '../../core/text_utils.dart';
import '../models/auth_session.dart';
import 'auth_repository.dart';

/// Gerçek Supabase Auth.
/// KVKK kayıtta istenmez; ilk giriş sonrası consent ekranında alınır.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._prefs, this._client);

  final SharedPreferences _prefs;
  final sb.SupabaseClient _client;

  static String _kvkkUserKey(String userId) => 'kvkk_$userId';
  static String _kvkkEmailKey(String email) => 'kvkk_email_$email';

  KvkkConsent _loadKvkkLocal({String? userId, String? email}) {
    if (userId != null) {
      final raw = _prefs.getString(_kvkkUserKey(userId));
      if (raw != null) {
        return KvkkConsent.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      }
    }
    if (email != null) {
      final raw = _prefs.getString(_kvkkEmailKey(email.trim().toLowerCase()));
      if (raw != null) {
        return KvkkConsent.fromMap(
          Map<String, dynamic>.from(jsonDecode(raw) as Map),
        );
      }
    }
    return const KvkkConsent();
  }

  Future<void> _saveKvkkLocal({
    required String userId,
    required String email,
    required KvkkConsent kvkk,
  }) async {
    final json = jsonEncode(kvkk.toMap());
    await _prefs.setString(_kvkkUserKey(userId), json);
    await _prefs.setString(_kvkkEmailKey(email.trim().toLowerCase()), json);
  }

  @override
  AuthSession? loadSession() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _toSession(user);
  }

  AuthSession _toSession(sb.User user) {
    final providerMeta = user.appMetadata['provider'] as String?;
    final providers = user.appMetadata['providers'];
    final isGoogle = providerMeta == 'google' ||
        (providers is List && providers.contains('google'));
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final rawDisplayName = meta['full_name'] as String? ??
        meta['name'] as String? ??
        meta['display_name'] as String?;
    final displayName = TextUtils.fixTurkish(rawDisplayName);
    return AuthSession(
      userId: user.id,
      email: user.email ?? '',
      displayName: displayName.isNotEmpty ? displayName : null,
      provider: isGoogle ? AuthProviderType.google : AuthProviderType.email,
      signedInAt: DateTime.tryParse(user.lastSignInAt ?? '') ?? DateTime.now(),
      kvkk: _loadKvkkLocal(userId: user.id, email: user.email),
    );
  }

  Future<void> _upsertProfileRow(
    sb.User user, {
    String? displayName,
    String role = 'parent',
  }) async {
    final meta = user.userMetadata ?? const <String, dynamic>{};
    final name = displayName ??
        meta['display_name'] as String? ??
        meta['full_name'] as String? ??
        meta['name'] as String?;
    await _client.from('profiles').upsert({
      'id': user.id,
      'role': role,
      'email': user.email,
      'full_name': name,
      'display_name': name,
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> _upsertCloudRecords(sb.User user, KvkkConsent kvkk) async {
    try {
      await _upsertProfileRow(user);
      if (kvkk.isComplete) {
        await _client.from('kvkk_consents').upsert({
          'user_id': user.id,
          'privacy_notice': kvkk.privacyNotice,
          'data_processing': kvkk.dataProcessing,
          'health_data': kvkk.healthData,
          'mic_camera': kvkk.micCamera,
          'consented_at': (kvkk.consentedAt ?? DateTime.now())
              .toIso8601String(),
        });
      }
    } catch (e) {
      debugPrint('Supabase profil/KVKK upsert ertelendi: $e');
    }
  }

  Future<KvkkConsent?> _fetchKvkkFromCloud(String userId) async {
    try {
      final row = await _client
          .from('kvkk_consents')
          .select()
          .eq('user_id', userId)
          .maybeSingle();
      if (row == null) return null;
      return KvkkConsent(
        privacyNotice: row['privacy_notice'] as bool? ?? false,
        dataProcessing: row['data_processing'] as bool? ?? false,
        healthData: row['health_data'] as bool? ?? false,
        micCamera: row['mic_camera'] as bool? ?? false,
        consentedAt: row['consented_at'] != null
            ? DateTime.tryParse(row['consented_at'] as String)
            : null,
      );
    } catch (e) {
      debugPrint('KVKK buluttan okunamadı: $e');
      return null;
    }
  }

  @override
  Future<void> registerEmail({
    required String email,
    required String password,
    String? displayName,
    String? appRole,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      throw AuthException(AuthErrorMapper.invalidEmail);
    }
    if (password.length < 6) {
      throw AuthException(AuthErrorMapper.weakPassword);
    }

    try {
      final res = await _client.auth.signUp(
        email: normalized,
        password: password,
        data: {
          if (displayName != null && displayName.trim().isNotEmpty)
            'display_name': displayName.trim(),
          // Veritabanı profili doğru rolle açılsın (öğretmen veli sanılmasın).
          if (appRole != null) 'app_role': appRole,
        },
      );
      if (res.user == null) {
        throw AuthException(AuthErrorMapper.registerFailed);
      }
      // Oturum açıldıysa kal — KVKK akışına devam (çıkış yapma).
      if (res.session != null) {
        try {
          await _upsertProfileRow(
            res.user!,
            displayName: displayName?.trim(),
          );
        } catch (e) {
          debugPrint('Kayıt profil upsert: $e');
        }
        await RememberMePrefs.save(
          _prefs,
          enabled: true,
          email: normalized,
        );
      }
    } on sb.AuthApiException catch (e) {
      final mapped = _friendly(e);
      // Enumeration yok: “zaten kayıtlı” → sessiz (oturumsuz başarı yolu).
      if (mapped == AuthErrorMapper.registerFailed) return;
      throw AuthException(mapped);
    } on sb.AuthException catch (e) {
      final mapped = AuthErrorMapper.fromAuthMessage(e.message);
      if (mapped == AuthErrorMapper.registerFailed) return;
      throw AuthException(mapped);
    }
  }

  @override
  Future<AuthSession> signInEmail({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalized = email.trim().toLowerCase();
    try {
      final res = await _client.auth.signInWithPassword(
        email: normalized,
        password: password,
      );
      final user = res.user;
      if (user == null) {
        throw AuthException(AuthErrorMapper.invalidCredentials);
      }

      var kvkk = _loadKvkkLocal(userId: user.id, email: normalized);
      if (!kvkk.isComplete) {
        final remote = await _fetchKvkkFromCloud(user.id);
        if (remote != null && remote.isComplete) {
          kvkk = remote;
          await _saveKvkkLocal(userId: user.id, email: normalized, kvkk: kvkk);
        }
      }

      try {
        await _upsertProfileRow(user);
      } catch (e) {
        debugPrint('Profil upsert ertelendi: $e');
      }

      await RememberMePrefs.save(
        _prefs,
        enabled: rememberMe,
        email: normalized,
      );
      return _toSession(user);
    } on sb.AuthApiException catch (e) {
      throw AuthException(_friendly(e));
    } on sb.AuthException catch (e) {
      throw AuthException(AuthErrorMapper.fromAuthMessage(e.message));
    }
  }

  Future<AuthSession> _finalizeGoogleUser(
    sb.User user, {
    required bool rememberMe,
  }) async {
    var kvkk = _loadKvkkLocal(userId: user.id, email: user.email);
    if (!kvkk.isComplete) {
      final remote = await _fetchKvkkFromCloud(user.id);
      if (remote != null && remote.isComplete) {
        kvkk = remote;
        await _saveKvkkLocal(
          userId: user.id,
          email: user.email ?? '',
          kvkk: kvkk,
        );
      }
    }

    try {
      await _upsertProfileRow(user);
    } catch (e) {
      debugPrint('Profil upsert ertelendi: $e');
    }

    await RememberMePrefs.save(
      _prefs,
      enabled: rememberMe,
      email: user.email,
    );
    return _toSession(user);
  }

  @override
  Future<AuthSession> signInWithGoogle({bool rememberMe = true}) async {
    if (!Env.hasGoogleSignIn && !kIsWeb) {
      throw AuthException(AuthErrorMapper.googleNeedsConfig);
    }

    try {
      // Chrome / web: google_sign_in.authenticate desteklenmez → Supabase OAuth.
      if (kIsWeb) {
        if (!Env.hasSupabase) {
          throw AuthException(AuthErrorMapper.googleNeedsConfig);
        }
        // Zaten oturum varsa tekrar OAuth açma.
        final existing = _client.auth.currentUser;
        if (existing != null) {
          return _finalizeGoogleUser(existing, rememberMe: rememberMe);
        }
        // Redirect öncesi Beni Hatırla — aksi halde dönüşte oturum silinebilir.
        await RememberMePrefs.save(_prefs, enabled: true, email: null);
        final redirect = Uri.base.origin;
        final ok = await _client.auth.signInWithOAuth(
          sb.OAuthProvider.google,
          redirectTo: redirect,
          authScreenLaunchMode: sb.LaunchMode.platformDefault,
        );
        if (!ok) {
          throw AuthException(AuthErrorMapper.googleFailed);
        }
        // Tam sayfa redirect olursa bu kod çalışmaz; AuthGate oturumu yakalar.
        // Popup modunda oturumu bekle.
        for (var i = 0; i < 90; i++) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          final user = _client.auth.currentUser;
          if (user != null) {
            return _finalizeGoogleUser(user, rememberMe: rememberMe);
          }
        }
        throw AuthException(AuthErrorMapper.googleFailed);
      }

      final google = GoogleSignIn.instance;
      // Android: clientId null + serverClientId = Web client (idToken için).
      // iOS: clientId = iOS client, serverClientId = Web client.
      await google.initialize(
        clientId:
            Env.googleIosClientId.isEmpty ? null : Env.googleIosClientId,
        serverClientId: Env.googleWebClientId,
      );

      final account = await google.authenticate(
        scopeHint: const ['email', 'profile'],
      );
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthException(AuthErrorMapper.googleFailed);
      }

      String? accessToken;
      try {
        final silent = await account.authorizationClient
            .authorizationForScopes(const ['email', 'profile']);
        accessToken = silent?.accessToken;
        if (accessToken == null) {
          final prompted = await account.authorizationClient.authorizeScopes(
            const ['email', 'profile'],
          );
          accessToken = prompted.accessToken;
        }
      } catch (e) {
        debugPrint('Google accessToken alınamadı (idToken yeterli): $e');
      }

      final res = await _client.auth.signInWithIdToken(
        provider: sb.OAuthProvider.google,
        idToken: idToken,
        accessToken: accessToken,
      );
      final user = res.user;
      if (user == null) {
        throw AuthException(AuthErrorMapper.googleFailed);
      }
      return _finalizeGoogleUser(user, rememberMe: rememberMe);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw AuthException(AuthErrorMapper.googleCancelled);
      }
      throw AuthException(AuthErrorMapper.googleFailed);
    } on sb.AuthApiException catch (e) {
      throw AuthException(_friendly(e));
    } on sb.AuthException catch (e) {
      throw AuthException(AuthErrorMapper.fromAuthMessage(e.message));
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException(AuthErrorMapper.googleFailed);
    }
  }

  @override
  Future<void> requestPasswordReset(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      throw AuthException(AuthErrorMapper.invalidEmail);
    }
    try {
      await _client.auth.resetPasswordForEmail(
        normalized,
        redirectTo: AuthRedirect.passwordResetRedirectTo(),
      );
    } on sb.AuthApiException catch (e) {
      throw AuthException(_friendly(e));
    } on sb.AuthException catch (e) {
      throw AuthException(AuthErrorMapper.fromAuthMessage(e.message));
    }
  }

  @override
  Future<void> ensurePasswordRecoverySession() async {
    if (_client.auth.currentUser != null) return;

    // detectSessionInUri bazen biraz gecikir.
    for (var i = 0; i < 12; i++) {
      if (_client.auth.currentUser != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }

    final uri = Uri.base;
    final hasCode = uri.queryParameters.containsKey('code');
    final hasTokens = uri.fragment.contains('access_token') ||
        uri.queryParameters.containsKey('access_token') ||
        uri.fragment.contains('refresh_token');

    if (hasCode || hasTokens) {
      try {
        await _client.auth.getSessionFromUrl(uri);
      } on sb.AuthException catch (e) {
        throw AuthException(AuthErrorMapper.fromAuthMessage(e.message));
      } catch (_) {
        throw AuthException(AuthErrorMapper.recoverySessionFailed);
      }
    }

    for (var i = 0; i < 16; i++) {
      if (_client.auth.currentUser != null) return;
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }

    throw AuthException(AuthErrorMapper.recoverySessionFailed);
  }

  @override
  Future<void> updatePassword(String newPassword) async {
    if (newPassword.length < 6) {
      throw AuthException(AuthErrorMapper.weakPassword);
    }
    await ensurePasswordRecoverySession();
    try {
      final res = await _client.auth.updateUser(
        sb.UserAttributes(password: newPassword),
      );
      if (res.user == null) {
        throw AuthException(AuthErrorMapper.passwordUpdateFailed);
      }
    } on sb.AuthApiException catch (e) {
      throw AuthException(_friendly(e));
    } on sb.AuthException catch (e) {
      throw AuthException(AuthErrorMapper.fromAuthMessage(e.message));
    }
  }

  @override
  Future<void> updateKvkk(KvkkConsent kvkk) async {
    final user = _client.auth.currentUser;
    if (user == null) return;
    final stamped = kvkk.copyWith(consentedAt: DateTime.now());
    await _saveKvkkLocal(
      userId: user.id,
      email: user.email ?? '',
      kvkk: stamped,
    );
    await _upsertCloudRecords(user, stamped);
  }

  @override
  Future<AuthSession?> syncKvkkFromRemote() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    var kvkk = _loadKvkkLocal(userId: user.id, email: user.email);
    if (!kvkk.isComplete) {
      final remote = await _fetchKvkkFromCloud(user.id);
      if (remote != null && remote.isComplete) {
        kvkk = remote;
        await _saveKvkkLocal(
          userId: user.id,
          email: user.email ?? '',
          kvkk: kvkk,
        );
      }
    }
    return _toSession(user);
  }

  @override
  Future<void> signOut() async {
    try {
      await GoogleSignIn.instance
          .signOut()
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Web'de initialize edilmemiş olabilir / zaman aşımı — devam.
    }
    try {
      await _client.auth.signOut().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Yerel state yine temizlenecek.
    }
  }
  @override
  Future<void> deleteAccount() async {
    final user = _client.auth.currentUser;
    if (user == null) {
      throw AuthException(AuthErrorMapper.noActiveSession);
    }
    final email = user.email ?? '';
    try {
      await _client.rpc('delete_own_account');
    } on sb.PostgrestException catch (_) {
      throw AuthException(AuthErrorMapper.accountDeleteFailed);
    } on sb.AuthException catch (e) {
      throw AuthException(AuthErrorMapper.fromAuthMessage(e.message));
    }
    await _prefs.remove(_kvkkUserKey(user.id));
    if (email.isNotEmpty) {
      await _prefs.remove(_kvkkEmailKey(email));
    }
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Hesap zaten silinmiş olabilir.
    }
  }

  static String _friendly(sb.AuthApiException e) =>
      AuthErrorMapper.fromAuthMessage(e.message);
}
