/// Derleme zamanı özellik bayrakları.
///
/// Örnek:
/// - Geliştirme: `--dart-define=ENABLE_TEACHER=true`
/// - Mağaza: `--dart-define-from-file=config/store.json` (`ENABLE_TEACHER=false`)
///
/// Kod silinmez; store build'de giriş ve rotalar kapanır.
abstract final class AppFeatures {
  /// Öğretmen girişi, paneli, davet kodu ve öğretmene bağlı yüzeyler.
  /// Varsayılan: mağaza (kapalı). Geliştirmede `--dart-define=ENABLE_TEACHER=true`.
  static const enableTeacher = bool.fromEnvironment(
    'ENABLE_TEACHER',
    defaultValue: false,
  );
}
