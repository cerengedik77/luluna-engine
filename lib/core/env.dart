/// Derleme / runtime yapılandırması.
///
/// Anahtarlar:
/// - `flutter run --dart-define-from-file=config/gemini.json` (veya `config/dev.json` / `config/store.json`)
/// - Şablon: `config/dev.example.json`, `config/store.example.json`
/// - Özellik bayrakları: `ENABLE_TEACHER` → [AppFeatures] (`lib/core/app_features.dart`)
///
/// API anahtarları source code'a yazılmaz. Supabase yoksa Demo Mode çalışır.
abstract final class Env {
  /// Opsiyonel log senkron uç noktası (Supabase REST / Firebase Functions).
  /// Boşsa InMemoryRemoteLogClient kullanılır.
  static const syncEndpoint = String.fromEnvironment('SYNC_ENDPOINT');

  /// Supabase Project URL (Settings → API → Project URL).
  /// `/rest/v1` eki yanlışlıkla yapıştırıldıysa temizlenir.
  static const _supabaseUrlRaw = String.fromEnvironment('SUPABASE_URL');
  static String runtimeSupabaseUrl = '';

  /// Supabase anon (public) key — istemci tarafı; RLS ile korunur.
  static const _supabaseAnonKeyDefine = String.fromEnvironment('SUPABASE_ANON_KEY');
  static String runtimeSupabaseAnonKey = '';

  static String get supabaseAnonKey {
    if (_supabaseAnonKeyDefine.isNotEmpty) return _supabaseAnonKeyDefine;
    return runtimeSupabaseAnonKey;
  }

  static String get supabaseUrl {
    var url = _supabaseUrlRaw.isNotEmpty ? _supabaseUrlRaw : runtimeSupabaseUrl;
    url = url.trim();
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    const rest = '/rest/v1';
    if (url.endsWith(rest)) {
      url = url.substring(0, url.length - rest.length);
    }
    return url;
  }

  /// Proje web sitesi.
  static const websiteUrl = String.fromEnvironment(
    'WEBSITE_URL',
    defaultValue: 'https://luluna.netlify.app/',
  );

  /// Gizlilik politikası / aydınlatma metni URL'si (mağaza ve KVKK).
  static const privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://luluna.netlify.app/privacy.html',
  );

  /// Google Cloud Console → OAuth 2.0 → **Web** istemci kimliği.
  /// Supabase Google provider + native `signInWithIdToken` için zorunlu.
  static const googleWebClientId = String.fromEnvironment(
    'GOOGLE_WEB_CLIENT_ID',
  );

  /// Google Cloud Console → OAuth 2.0 → **iOS** istemci kimliği (opsiyonel).
  static const googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
  );


  static bool get hasSyncEndpoint => syncEndpoint.isNotEmpty;

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;

  /// Supabase yapılandırması yoksa yerel Demo Mode.
  static bool get isDemoMode => !hasSupabase;

  static bool get hasGoogleSignIn => googleWebClientId.isNotEmpty;
}
