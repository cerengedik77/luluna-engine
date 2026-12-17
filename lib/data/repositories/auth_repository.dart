import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/auth_error_mapper.dart';
import '../../core/test_accounts.dart';
import '../models/auth_session.dart';

/// Kimlik doğrulama arayüzü.
///
/// KVKK kayıtta istenmez; ilk giriş sonrası ayrı ekranda alınır.
abstract class AuthRepository {
  AuthSession? loadSession();

  /// Hesap oluşturur; oturum açmaz (kullanıcı giriş yapmalı).
  Future<void> registerEmail({
    required String email,
    required String password,
    String? displayName,
    String? appRole,
  });

  Future<AuthSession> signInEmail({
    required String email,
    required String password,
    bool rememberMe = true,
  });

  Future<AuthSession> signInWithGoogle({bool rememberMe = true});

  /// Şifre sıfırlama e-postası ister (Supabase). Demo'da yerel bayrak bırakır.
  /// Güvenlik: e-posta yoksa da başarı gibi davranılmalı.
  Future<void> requestPasswordReset(String email);

  /// Recovery oturumu veya demo pending e-posta ile yeni şifre yazar.
  Future<void> updatePassword(String newPassword);

  /// Reset ekranı açılınca URL'deki `code` ile oturumu kur / doğrula.
  Future<void> ensurePasswordRecoverySession();

  Future<void> updateKvkk(KvkkConsent kvkk);

  /// Yerel KVKK eksikse buluttan çeker (ikinci girişte ekranı atlamak için).
  Future<AuthSession?> syncKvkkFromRemote();

  Future<void> signOut();

  /// Hesabı ve ilişkili uygulama verilerini kalıcı olarak siler.
  Future<void> deleteAccount();
}

class LocalAuthRepository implements AuthRepository {
  LocalAuthRepository(this._prefs);

  final SharedPreferences _prefs;

  static const sessionKey = 'auth_session';
  static const _accountsKey = 'auth_accounts';
  static const _namesKey = 'auth_display_names';
  static const _kvkkByEmailKey = 'kvkk_by_email';
  static const _demoSeededKey = 'demo_test_accounts_seeded_v1';

  AuthSession? _memorySession;

  /// Eski demo / inceleme hesaplarını yerel depodan siler (şifre seed yok).
  Future<void> purgeLegacyDemoAccounts() async {
    final accounts = _accounts();
    final names = _names();
    final kvkk = _kvkkMap();
    var changed = false;
    for (final email in LegacyAuthEmails.emailsToPurge) {
      if (accounts.remove(email) != null) changed = true;
      if (names.remove(email) != null) changed = true;
      if (kvkk.remove(email) != null) changed = true;
    }
    if (changed) {
      await _saveAccounts(accounts);
      await _saveNames(names);
      await _prefs.setString(_kvkkByEmailKey, jsonEncode(kvkk));
    }
    await _prefs.remove(_demoSeededKey);
    // Aktif oturum eski demo e-postasıysa çıkış.
    final session = loadSession();
    final sessionEmail = session?.email.trim().toLowerCase() ?? '';
    if (sessionEmail.isNotEmpty &&
        LegacyAuthEmails.emailsToPurge.contains(sessionEmail)) {
      _memorySession = null;
      await _prefs.remove(sessionKey);
    }
    // “Beni hatırla” ile kalan inceleme / demo e-postasını forma doldurma.
    final remembered = RememberMePrefs.email(_prefs)?.trim().toLowerCase();
    if (remembered != null &&
        LegacyAuthEmails.emailsToPurge.contains(remembered)) {
      await _prefs.remove(RememberMePrefs.emailKey);
    }
  }

  @override
  AuthSession? loadSession() {
    if (_memorySession != null) return _memorySession;
    final raw = _prefs.getString(sessionKey);
    if (raw == null) return null;
    return AuthSession.fromJson(raw);
  }

  Future<void> _saveSession(AuthSession session, {required bool persist}) async {
    _memorySession = session;
    if (persist) {
      await _prefs.setString(sessionKey, session.toJson());
    } else {
      await _prefs.remove(sessionKey);
    }
  }

  Map<String, String> _accounts() {
    final raw = _prefs.getString(_accountsKey);
    if (raw == null) return {};
    return Map<String, String>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveAccounts(Map<String, String> accounts) =>
      _prefs.setString(_accountsKey, jsonEncode(accounts));

  Map<String, String> _names() {
    final raw = _prefs.getString(_namesKey);
    if (raw == null) return {};
    return Map<String, String>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveNames(Map<String, String> names) =>
      _prefs.setString(_namesKey, jsonEncode(names));

  Map<String, dynamic> _kvkkMap() {
    final raw = _prefs.getString(_kvkkByEmailKey);
    if (raw == null) return {};
    return Map<String, dynamic>.from(jsonDecode(raw) as Map);
  }

  Future<void> _saveKvkkForEmail(String email, KvkkConsent kvkk) async {
    final map = _kvkkMap();
    map[email] = kvkk.toMap();
    await _prefs.setString(_kvkkByEmailKey, jsonEncode(map));
  }

  KvkkConsent _loadKvkkForEmail(String email) {
    final entry = _kvkkMap()[email];
    if (entry is! Map) return const KvkkConsent();
    return KvkkConsent.fromMap(Map<String, dynamic>.from(entry));
  }

  static String hashPassword(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  static const _pendingPasswordResetKey = 'pending_password_reset_email';

  @override
  Future<void> requestPasswordReset(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      throw AuthException(AuthErrorMapper.invalidEmail);
    }
    // Enumeration yok: hesap olsun/olmasın aynı pending yolu (demo UX).
    await _prefs.setString(_pendingPasswordResetKey, normalized);
  }

  /// Demo: pending e-posta varsa true (sıfırlama ekranına geçilebilir).
  bool get hasPendingPasswordReset =>
      (_prefs.getString(_pendingPasswordResetKey) ?? '').isNotEmpty;

  @override
  Future<void> updatePassword(String newPassword) async {
    if (newPassword.length < 6) {
      throw AuthException(AuthErrorMapper.weakPassword);
    }
    final pending = _prefs.getString(_pendingPasswordResetKey)?.trim() ?? '';
    if (pending.isEmpty) {
      throw AuthException(AuthErrorMapper.recoverySessionMissing);
    }
    final accounts = _accounts();
    if (!accounts.containsKey(pending)) {
      await _prefs.remove(_pendingPasswordResetKey);
      // Hesap yok — enumeration yok; genel hata.
      throw AuthException(AuthErrorMapper.passwordUpdateFailed);
    }
    accounts[pending] = hashPassword(newPassword);
    await _saveAccounts(accounts);
    await _prefs.remove(_pendingPasswordResetKey);
  }

  @override
  Future<void> ensurePasswordRecoverySession() async {
    if (!hasPendingPasswordReset) {
      throw AuthException(AuthErrorMapper.recoverySessionMissing);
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
    // Eski demo e-postaları yerelde yeniden oluşturulamaz.
    if (LegacyAuthEmails.emailsToPurge.contains(normalized)) {
      throw AuthException(AuthErrorMapper.registerFailed);
    }

    final accounts = _accounts();
    if (accounts.containsKey(normalized)) {
      // Enumeration yok: oturum açma; UI aynı “kayıt alındı” yolunu gösterir.
      return;
    }
    accounts[normalized] = hashPassword(password);
    await _saveAccounts(accounts);

    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      final names = _names()..[normalized] = name;
      await _saveNames(names);
    }

    // Kayıt sonrası doğrudan oturum — KVKK akışına devam.
    await signInEmail(
      email: normalized,
      password: password,
      rememberMe: true,
    );
  }

  @override
  Future<AuthSession> signInEmail({
    required String email,
    required String password,
    bool rememberMe = true,
  }) async {
    final normalized = email.trim().toLowerCase();
    // Eski demo e-postaları ile yerel giriş kapalı.
    if (LegacyAuthEmails.emailsToPurge.contains(normalized)) {
      throw AuthException(AuthErrorMapper.invalidCredentials);
    }
    final accounts = _accounts();
    final stored = accounts[normalized];
    // Hesap yok / şifre yanlış — aynı mesaj (e-posta enumeration yok).
    if (stored == null || stored != hashPassword(password)) {
      throw AuthException(AuthErrorMapper.invalidCredentials);
    }

    final session = AuthSession(
      userId: 'email_${normalized.hashCode.abs()}',
      email: normalized,
      displayName: _names()[normalized],
      provider: AuthProviderType.email,
      signedInAt: DateTime.now(),
      kvkk: _loadKvkkForEmail(normalized),
    );
    await _saveSession(session, persist: rememberMe);
    await RememberMePrefs.save(
      _prefs,
      enabled: rememberMe,
      email: normalized,
    );
    return session;
  }

  @override
  Future<AuthSession> signInWithGoogle({bool rememberMe = true}) async {
    if (!kDebugMode) {
      throw AuthException(AuthErrorMapper.googleNeedsConfig);
    }
    const email = 'demo.user@gmail.com';
    final session = AuthSession(
      userId: 'google_demo_${email.hashCode.abs()}',
      email: email,
      displayName: 'Google Demo',
      provider: AuthProviderType.google,
      signedInAt: DateTime.now(),
      kvkk: _loadKvkkForEmail(email),
    );
    await _saveSession(session, persist: rememberMe);
    await RememberMePrefs.save(
      _prefs,
      enabled: rememberMe,
      email: email,
    );
    return session;
  }

  @override
  Future<void> updateKvkk(KvkkConsent kvkk) async {
    final current = loadSession();
    if (current == null) return;
    final stamped = kvkk.copyWith(consentedAt: DateTime.now());
    await _saveKvkkForEmail(current.email, stamped);
    final persist = _prefs.containsKey(sessionKey);
    await _saveSession(current.copyWith(kvkk: stamped), persist: persist);
  }

  @override
  Future<AuthSession?> syncKvkkFromRemote() async => loadSession();

  @override
  Future<void> signOut() async {
    _memorySession = null;
    await _prefs.remove(sessionKey);
  }

  @override
  Future<void> deleteAccount() async {
    final session = loadSession();
    if (session == null) {
      throw AuthException(AuthErrorMapper.noActiveSession);
    }
    final email = session.email.toLowerCase();
    final accounts = _accounts()..remove(email);
    final names = _names()..remove(email);
    final kvkk = _kvkkMap()..remove(email);
    await _saveAccounts(accounts);
    await _saveNames(names);
    await _prefs.setString(_kvkkByEmailKey, jsonEncode(kvkk));
    _memorySession = null;
    await _prefs.remove(sessionKey);
  }
}

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Girişteki “Beni Hatırla” — oturum ve son e-posta (şifre saklanmaz).
abstract final class RememberMePrefs {
  static const enabledKey = 'auth_remember_me_v1';
  static const emailKey = 'auth_remembered_email_v1';

  static bool isEnabled(SharedPreferences prefs) =>
      prefs.getBool(enabledKey) ?? true;

  static String? email(SharedPreferences prefs) => prefs.getString(emailKey);

  static Future<void> save(
    SharedPreferences prefs, {
    required bool enabled,
    String? email,
  }) async {
    await prefs.setBool(enabledKey, enabled);
    final trimmed = email?.trim().toLowerCase() ?? '';
    if (enabled && trimmed.isNotEmpty) {
      // Demo / inceleme e-postaları hatırlanmaz.
      if (LegacyAuthEmails.emailsToPurge.contains(trimmed)) {
        await prefs.remove(emailKey);
      } else {
        await prefs.setString(emailKey, trimmed);
      }
    } else if (!enabled) {
      await prefs.remove(emailKey);
    }
  }
}
