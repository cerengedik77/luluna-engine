import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app/app.dart';
import 'app/widgets/lottie_prefetch.dart';
import 'core/env.dart';
import 'core/runtime_config.dart';
import 'data/providers.dart';
import 'data/repositories/auth_repository.dart';
import 'features/daily_life/data/routine_sequence_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Web: /auth/reset-password?code=... path'i hash (#/auth) ile ezilmesin.
  if (kIsWeb) {
    usePathUrlStrategy();
  }
  await loadRuntimeConfig();

  // Supabase: URL + anon key --dart-define / config/gemini.json ile gelir.
  // Anahtar yoksa yerel demo modu devam eder (testler bozulmaz).
  if (Env.hasSupabase) {
    // Not: eski `anon` JWT anahtarı da publishableKey olarak geçerlidir.
    // Web: şifre sıfırlama e-posta linki PKCE code_verifier'a bağlı;
    // port/tarayıcı değişince düşüyor. Implicit token fragment ile daha sağlam.
    // Mobil: PKCE (Google / deep link) kalsın.
    await Supabase.initialize(
      url: Env.supabaseUrl,
      publishableKey: Env.supabaseAnonKey,
      authOptions: FlutterAuthClientOptions(
        authFlowType:
            kIsWeb ? AuthFlowType.implicit : AuthFlowType.pkce,
        detectSessionInUri: true,
      ),
    );
    debugPrint('Supabase initialized: ${Env.supabaseUrl}');
  } else {
    debugPrint(
      'Supabase atlandı — config/gemini.json içine SUPABASE_URL ve '
      'SUPABASE_ANON_KEY ekleyip --dart-define-from-file ile çalıştırın.',
    );
  }

  final prefs = await SharedPreferences.getInstance();

  // Eski cihazlarda kalmış demo hesap / şifreleri temizle — giriş yalnızca Supabase.
  await LocalAuthRepository(prefs).purgeLegacyDemoAccounts();


  // Beni hatırla kapalıysa soğuk açılışta oturum açılmaz.
  // OAuth dönüşünde (Google) URL'de token/code varken çıkış yapma.
  if (!RememberMePrefs.isEnabled(prefs)) {
    await prefs.remove(LocalAuthRepository.sessionKey);
    if (Env.hasSupabase) {
      final uri = Uri.base;
      final oauthReturn = uri.fragment.contains('access_token') ||
          uri.queryParameters.containsKey('code') ||
          uri.fragment.contains('refresh_token');
      if (!oauthReturn) {
        try {
          await Supabase.instance.client.auth.signOut();
        } catch (_) {}
      }
    }
  }

  // Öğretmenin eklediği özel rutinleri geri yükle.
  RoutineSequenceCatalog.hydrateFromPrefs(prefs);

  // Tebrikler / tekrar dene Lottie’lerini ilk gösterimde bekletme.
  await LulunaLottiePrefetch.warmUp();

  // Kayıtlı oturum korunur; çıkış yalnızca kullanıcı çıkış yaptığında yapılır.
  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const LulunaApp(),
    ),
  );
}
