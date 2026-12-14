/// Kullanıcıya gösterilecek auth / hesap hata metinleri.
/// Ham SDK / exception mesajları UI’a düşmez.
abstract final class AuthErrorMapper {
  static const invalidEmail = 'Geçerli bir e-posta girin.';
  static const weakPassword = 'Şifre en az 6 karakter olmalı.';
  static const invalidCredentials = 'E-posta veya şifre hatalı.';
  static const emailNotConfirmed =
      'E-posta henüz doğrulanmadı. Gelen kutunuzu kontrol edin.';
  static const rateLimit =
      'Çok fazla deneme yapıldı. Biraz bekleyip tekrar deneyin.';
  static const unexpected =
      'Beklenmeyen bir hata oluştu. Tekrar deneyin.';
  static const signInFailed = 'Giriş tamamlanamadı. Tekrar deneyin.';
  static const registerFailed =
      'Kayıt tamamlanamadı. Giriş yapmayı deneyin veya şifre sıfırlayın.';
  static const resetRequestFailed = 'İstek gönderilemedi. Tekrar deneyin.';
  static const passwordUpdateFailed =
      'Şifre güncellenemedi. Linki yeniden deneyin.';
  static const recoverySessionMissing =
      'Şifre sıfırlama oturumu yok. Önce e-posta ile kod isteyin.';
  static const recoverySessionFailed =
      'Şifre sıfırlama oturumu kurulamadı. Yeni bir sıfırlama linki isteyin '
      've maildeki linke aynı tarayıcıda bir kez tıklayın.';
  static const recoveryPkceHint =
      'Eski sıfırlama linki geçersiz. Yeni bir “Şifremi unuttum” isteyin '
      've maildeki yeni linke tıklayın.';
  static const googleFailed =
      'Google girişi başarısız oldu, tekrar deneyin.';
  static const googleCancelled = 'Google girişi iptal edildi.';
  static const googleNeedsConfig =
      'Google girişi için Supabase + GOOGLE_WEB_CLIENT_ID gerekli.';
  static const accountDeleteFailed = 'Hesap silinemedi. Tekrar deneyin.';
  static const noActiveSession = 'Silinecek aktif oturum yok.';
  static const kvkkSaveFailed = 'Onay kaydedilemedi. Tekrar deneyin.';
  static const inviteCreateFailed = 'Kod oluşturulamadı. Tekrar deneyin.';
  static const inviteRedeemFailed =
      'Bağlama başarısız. Kodu kontrol edip tekrar deneyin.';

  /// Supabase / yerel auth mesajını güvenli metne çevirir.
  static String fromAuthMessage(String? raw) {
    final msg = (raw ?? '').toLowerCase();
    if (msg.isEmpty) return unexpected;

    if (msg.contains('invalid login credentials') ||
        msg.contains('invalid credentials') ||
        msg.contains('wrong password') ||
        msg.contains('e-posta veya şifre')) {
      return invalidCredentials;
    }
    if (msg.contains('email not confirmed')) {
      return emailNotConfirmed;
    }
    if (msg.contains('already registered') ||
        msg.contains('already been registered') ||
        msg.contains('user already') ||
        msg.contains('zaten kayıtlı')) {
      return registerFailed;
    }
    if (msg.contains('rate limit') || msg.contains('too many')) {
      return rateLimit;
    }
    if (msg.contains('code verifier') ||
        msg.contains('pkce') ||
        msg.contains('flow state')) {
      return recoveryPkceHint;
    }
    if (msg.contains('geçerli bir e-posta') ||
        msg.contains('valid email') ||
        msg.contains('unable to validate email')) {
      return invalidEmail;
    }
    if (msg.contains('en az 6') ||
        msg.contains('at least 6') ||
        msg.contains('password should be')) {
      return weakPassword;
    }
    if (msg.contains('şifre sıfırlama oturumu yok') ||
        msg.contains('recovery session')) {
      return recoverySessionMissing;
    }
    if (msg.contains('şifre güncellenemedi') ||
        msg.contains('password update')) {
      return passwordUpdateFailed;
    }
    if (msg.contains('google') && msg.contains('iptal')) {
      return googleCancelled;
    }
    if (msg.contains('google')) {
      return googleFailed;
    }
    if (msg.contains('silinecek aktif')) {
      return noActiveSession;
    }
    if (msg.contains('hesap silinemedi') || msg.contains('delete')) {
      return accountDeleteFailed;
    }

    // Zaten bizim güvenli metinlerimizden biri olabilir.
    if (_knownSafe.contains(raw)) return raw!;

    // Teknik / ham SDK sızıntısını engelle.
    if (_looksTechnical(msg)) return unexpected;
    // Kısa, kullanıcıya yönelik Türkçe metinlere izin ver.
    if (raw != null && raw.length <= 160 && !_looksTechnical(msg)) {
      return raw;
    }
    return unexpected;
  }

  static String fromUnknown(Object? error) {
    if (error == null) return unexpected;
    return fromAuthMessage(error.toString());
  }

  static bool _looksTechnical(String msg) {
    return msg.contains('exception') ||
        msg.contains('error:') ||
        msg.contains('postgrest') ||
        msg.contains('socket') ||
        msg.contains('http') ||
        msg.contains('status code') ||
        msg.contains('stack') ||
        msg.contains('null check') ||
        msg.contains('supabase') ||
        msg.contains('postgres') ||
        msg.contains('{') ||
        msg.contains('at ') ||
        RegExp(r'\b[a-z]+exception\b').hasMatch(msg);
  }

  static const _knownSafe = {
    invalidEmail,
    weakPassword,
    invalidCredentials,
    emailNotConfirmed,
    rateLimit,
    unexpected,
    signInFailed,
    registerFailed,
    resetRequestFailed,
    passwordUpdateFailed,
    recoverySessionMissing,
    recoverySessionFailed,
    recoveryPkceHint,
    googleFailed,
    googleCancelled,
    googleNeedsConfig,
    accountDeleteFailed,
    noActiveSession,
    kvkkSaveFailed,
    inviteCreateFailed,
    inviteRedeemFailed,
  };
}
