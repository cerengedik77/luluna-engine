import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/skill_phase.dart';

/// Öğretmenin BEP'ten girdiği ölçütler: öğrenci → kategori → eşik.
///
/// Girilmeyen alanlarda varsayılan ölçüt (%80, art arda 3 oturum) geçerlidir.
class BepCriteriaStore {
  BepCriteriaStore(this._prefs);

  final SharedPreferences _prefs;

  static String _key(String studentId) => 'bep_criteria_v1_$studentId';

  Map<String, ({double rate, int sessions})> forStudent(String studentId) {
    final raw = _prefs.getString(_key(studentId));
    if (raw == null || raw.isEmpty) return const {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in m.entries)
          e.key: (
            rate: ((e.value as Map)['rate'] as num).toDouble(),
            sessions: ((e.value as Map)['sessions'] as num).toInt(),
          ),
      };
    } catch (_) {
      return const {};
    }
  }

  Map<String, PhaseCriteria> overrides(String studentId) => {
        for (final e in forStudent(studentId).entries)
          e.key: const PhaseCriteria()
              .withAcquisition(rate: e.value.rate, sessions: e.value.sessions),
      };

  Future<void> set(
    String studentId,
    String category, {
    required double rate,
    required int sessions,
  }) async {
    final all = {
      for (final e in forStudent(studentId).entries)
        e.key: {'rate': e.value.rate, 'sessions': e.value.sessions},
    };
    all[category] = {'rate': rate, 'sessions': sessions};
    await _prefs.setString(_key(studentId), jsonEncode(all));
  }
}
