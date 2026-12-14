import 'package:flutter/foundation.dart';

/// Supabase Auth e-posta linkleri (şifre sıfırlama / OAuth) dönüş adresi.
///
/// Supabase Dashboard → Authentication → URL Configuration → Redirect URLs
/// listesine eklenmeli:
/// - `com.luluna.app://login-callback/`
/// - Web için site origin + `/auth/reset-password` (ör. localhost)
abstract final class AuthRedirect {
  static const mobileScheme = 'com.luluna.app';
  static const mobileHost = 'login-callback';

  /// Deep link / web callback URL.
  static String passwordResetRedirectTo() {
    if (kIsWeb) {
      final origin = Uri.base.origin;
      return '$origin/auth/reset-password';
    }
    return '$mobileScheme://$mobileHost/';
  }
}
