import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/env.dart';
import '../../data/providers.dart';

/// Pilot ve gelişim motoru için velinin açık rızası.
///
/// Genel hesap rızasından (KVKK onboarding) ayrıdır: oyun içi davranış
/// verisinin işlenmesi, öğretmenle paylaşım ve kimliksizleştirilmiş
/// araştırma kullanımı ayrı ayrı sorulur.
class PilotConsent {
  const PilotConsent({
    required this.textVersion,
    required this.behavioralData,
    required this.shareWithTeacher,
    required this.researchUse,
    required this.decidedAt,
  });

  /// Metin değişince sürüm artar ve rıza yeniden sorulur.
  static const currentVersion = 'pilot-2026-12-18';

  final String textVersion;
  final bool behavioralData;
  final bool shareWithTeacher;
  final bool researchUse;
  final DateTime decidedAt;

  /// Güncel metne karar verilmiş mi (kabul ya da ret).
  bool get isCurrent => textVersion == currentVersion;

  Map<String, dynamic> toMap() => {
        'v': textVersion,
        'behavioral': behavioralData,
        'share': shareWithTeacher,
        'research': researchUse,
        'at': decidedAt.toIso8601String(),
      };

  static PilotConsent? fromMap(Map<String, dynamic> m) {
    final at = DateTime.tryParse(m['at'] as String? ?? '');
    if (at == null) return null;
    return PilotConsent(
      textVersion: m['v'] as String? ?? '',
      behavioralData: m['behavioral'] as bool? ?? false,
      shareWithTeacher: m['share'] as bool? ?? false,
      researchUse: m['research'] as bool? ?? false,
      decidedAt: at,
    );
  }
}

class PilotConsentRepository {
  PilotConsentRepository(this._prefs, this._client);

  final SharedPreferences _prefs;
  final SupabaseClient? _client;

  static String _key(String userId) => 'pilot_consent_v1_$userId';

  PilotConsent? read(String userId) {
    if (userId.isEmpty) return null;
    final raw = _prefs.getString(_key(userId));
    if (raw == null) return null;
    try {
      return PilotConsent.fromMap(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(String userId, PilotConsent consent) async {
    await _prefs.setString(_key(userId), jsonEncode(consent.toMap()));
    final client = _client;
    if (client == null) return;
    try {
      await client.from('pilot_consents').insert({
        'user_id': userId,
        'text_version': consent.textVersion,
        'behavioral_data': consent.behavioralData,
        'share_with_teacher': consent.shareWithTeacher,
        'research_use': consent.researchUse,
        'decided_at': consent.decidedAt.toUtc().toIso8601String(),
      });
    } catch (e) {
      // Tablo yoksa (migration 015) cihazdaki kayıt geçerli kalır.
      debugPrint('pilot_consents: $e');
    }
  }
}

final pilotConsentRepositoryProvider = Provider<PilotConsentRepository>((ref) {
  return PilotConsentRepository(
    ref.watch(sharedPreferencesProvider),
    ref.watch(supabaseClientProvider),
  );
});

/// Oturumdaki velinin rızası. Değişince yönlendirici yeniden değerlendirir.
class PilotConsentNotifier extends Notifier<PilotConsent?> {
  @override
  PilotConsent? build() {
    final userId = ref.watch(authStateProvider)?.userId ?? '';
    return ref.read(pilotConsentRepositoryProvider).read(userId);
  }

  Future<void> decide({
    required bool behavioralData,
    required bool shareWithTeacher,
    required bool researchUse,
  }) async {
    final userId = ref.read(authStateProvider)?.userId ?? '';
    if (userId.isEmpty) return;
    final consent = PilotConsent(
      textVersion: PilotConsent.currentVersion,
      behavioralData: behavioralData,
      shareWithTeacher: shareWithTeacher,
      researchUse: researchUse,
      decidedAt: DateTime.now(),
    );
    await ref.read(pilotConsentRepositoryProvider).save(userId, consent);
    state = consent;
  }
}

final pilotConsentProvider =
    NotifierProvider<PilotConsentNotifier, PilotConsent?>(
  PilotConsentNotifier.new,
);

/// Pilot rızası yalnızca buluta bağlı sürümlerde sorulur; yerel test
/// sürümünde veri cihazdan çıkmaz.
bool pilotConsentRequired() => Env.hasSupabase;

/// Oyun içi davranış verisi kaydedilebilir mi.
bool behavioralDataAllowed(PilotConsent? consent) =>
    !pilotConsentRequired() || (consent?.behavioralData ?? false);

/// Öğretmenle paylaşım (davet kodu) açık mı.
bool teacherSharingAllowed(PilotConsent? consent) =>
    !pilotConsentRequired() || (consent?.shareWithTeacher ?? false);

/// Yönlendirici: veli güncel metne karar vermediyse rıza ekranına gider.
bool pilotConsentPending(PilotConsent? consent) =>
    pilotConsentRequired() && !(consent?.isCurrent ?? false);
