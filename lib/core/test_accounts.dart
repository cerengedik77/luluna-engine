/// Yerelde kalmış eski demo / inceleme e-postaları.
///
/// Uygulamada hesap, şifre veya rol eşlemesi yok — yalnızca prefs temizliği
/// ve “Beni hatırla” / yerel giriş engeli için kullanılır.
abstract final class LegacyAuthEmails {
  static const emailsToPurge = <String>{
    'student@demo.com',
    'teacher@demo.com',
    'veli@demo.com',
    'veli.inceleme@luluna.app',
    'ogretmen.inceleme@luluna.app',
  };
}
