import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../education/domain/activity_models.dart';
import '../domain/skill_map.dart';
import '../domain/trial.dart';

/// Bir denemenin deneme formatı v2 alanları (ipucu düzeyi, ortam, kaynak).
///
/// Motor cevabı gördüğü anda yazar; bulut senkronu denemeyi gönderirken okur.
class AttemptMetaStore {
  AttemptMetaStore(this._prefs, {this.maxEntries = 2000});

  final SharedPreferences _prefs;
  final int maxEntries;

  static const _key = 'engine_attempt_meta_v1';

  Map<String, Map<String, String>>? _cache;

  Map<String, Map<String, String>> get _all {
    final cached = _cache;
    if (cached != null) return cached;
    final raw = _prefs.getString(_key);
    final loaded = <String, Map<String, String>>{};
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        for (final e in map.entries) {
          loaded[e.key] = Map<String, String>.from(e.value as Map);
        }
      } catch (_) {}
    }
    return _cache = loaded;
  }

  Future<void> put(
    String attemptId, {
    required PromptLevel prompt,
    TrialContext context = TrialContext.app,
    TrialSource source = TrialSource.game,
  }) async {
    if (attemptId.isEmpty) return;
    final all = _all;
    all.remove(attemptId);
    all[attemptId] = {
      'prompt': prompt.name,
      'context': context.name,
      'source': source.name,
    };
    while (all.length > maxEntries) {
      all.remove(all.keys.first);
    }
    await _prefs.setString(_key, jsonEncode(all));
  }

  Map<String, String>? get(String attemptId) => _all[attemptId];

  /// Buluttan gelen alanları ekler (cihazda olanın üstüne yazmaz).
  Future<void> putAllMissing(Map<String, Map<String, String>> entries) async {
    final all = _all;
    var changed = false;
    for (final e in entries.entries) {
      if (e.key.isEmpty || all.containsKey(e.key)) continue;
      all[e.key] = e.value;
      changed = true;
    }
    if (!changed) return;
    while (all.length > maxEntries) {
      all.remove(all.keys.first);
    }
    await _prefs.setString(_key, jsonEncode(all));
  }

  /// Bulut satırına eklenecek v2 alanları (`attempt_answers`, migration 014).
  Map<String, Object?> cloudFields(ActivityAttempt attempt) {
    final meta = get(attempt.id);
    final skill = SkillMap.v1.resolve(
      category: attempt.category,
      questionId: attempt.questionId,
    );
    return {
      'skill_id': skill?.id,
      'goal_id': skill == null || skill.goals.isEmpty
          ? null
          : skill.goals.first.id,
      'context': meta?['context'] ?? TrialContext.app.name,
      'source': meta?['source'] ?? TrialSource.game.name,
      'prompt_level': meta?['prompt'] ?? PromptLevel.independent.name,
    };
  }
}
