import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/analytics/domain/analytics_models.dart';
import '../../features/education/domain/activity_models.dart';
import '../models/family_linking.dart';
import '../repositories/education_row_mapper.dart';

/// Aktivite denemelerini buluta yazma + hydrate + offline kuyruk.
abstract class EducationProgressSync {
  Future<void> pushAttempt(ActivityAttempt attempt);
  Future<void> pushSession(ActivitySessionEvent session);
  Future<void> flushQueue();
  Future<({List<ActivityAttempt> attempts, List<ActivitySessionEvent> sessions})>
      pullProgress();
}

class NoopEducationProgressSync implements EducationProgressSync {
  const NoopEducationProgressSync();

  @override
  Future<void> pushAttempt(ActivityAttempt attempt) async {}

  @override
  Future<void> pushSession(ActivitySessionEvent session) async {}

  @override
  Future<void> flushQueue() async {}

  @override
  Future<({List<ActivityAttempt> attempts, List<ActivitySessionEvent> sessions})>
      pullProgress() async => (
            attempts: <ActivityAttempt>[],
            sessions: <ActivitySessionEvent>[],
          );
}

class SupabaseEducationProgressSync implements EducationProgressSync {
  SupabaseEducationProgressSync(
    this._client,
    this._prefs, {
    this.trialFields,
    this.metaSink,
  });

  /// Buluttan gelen denemelerin ipucu düzeyi / ortam / kaynak alanları
  /// (öğretmen cihazı BEP ve MEB formunu bunlarla hesaplar).
  final Future<void> Function(Map<String, Map<String, String>> meta)? metaSink;

  final SupabaseClient _client;
  final SharedPreferences _prefs;

  /// Deneme formatı v2 alanları (skill_id, goal_id, prompt_level, context,
  /// source). Bulutta migration 014 yoksa bir kez denenir, sonra atlanır.
  final Map<String, Object?> Function(ActivityAttempt attempt)? trialFields;
  static bool _v2Unsupported = false;

  static bool _isMissingColumn(PostgrestException e) =>
      e.code == 'PGRST204' ||
      e.code == '42703' ||
      e.message.toLowerCase().contains('column');
  final Map<String, String> _studentIdCache = {};

  static const _queueKey = 'education_progress_queue_v1';

  static final _uuidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  Future<String?> _resolveStudentUuid(String localStudentId) async {
    if (localStudentId.isEmpty) return null;
    final cached = _studentIdCache[localStudentId];
    if (cached != null) return cached;
    try {
      if (_uuidRe.hasMatch(localStudentId)) {
        final byId = await _client
            .from('students')
            .select('id')
            .eq('id', localStudentId)
            .maybeSingle();
        if (byId != null && byId['id'] != null) {
          final id = byId['id'].toString();
          _studentIdCache[localStudentId] = id;
          return id;
        }
      }
      final split = FamilyLinking.splitRecordId(localStudentId);
      final byProfile = !_uuidRe.hasMatch(split.profileId)
          ? null
          : await _client
              .from('students')
              .select('id')
              .eq('profile_id', split.profileId)
              .eq('child_key', split.childKey)
              .limit(1)
              .maybeSingle();
      if (byProfile != null && byProfile['id'] != null) {
        final id = byProfile['id'].toString();
        _studentIdCache[localStudentId] = id;
        return id;
      }
      final uid = _client.auth.currentUser?.id;
      if (uid != null && split.profileId != uid) {
        final linked = await _client
            .from('students')
            .select('id')
            .eq('profile_id', uid)
            .eq('child_key', FamilyLinking.activeChildKey)
            .limit(1)
            .maybeSingle();
        if (linked != null && linked['id'] != null) {
          final id = linked['id'].toString();
          _studentIdCache[localStudentId] = id;
          return id;
        }
      }
    } catch (e) {
      debugPrint('resolveStudentUuid: $e');
    }
    return null;
  }

  List<Map<String, dynamic>> _loadQueue() {
    final raw = _prefs.getString(_queueKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in list) Map<String, dynamic>.from(e as Map),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveQueue(List<Map<String, dynamic>> queue) async {
    await _prefs.setString(_queueKey, jsonEncode(queue));
  }

  Future<void> _enqueuePending(String kind, Map<String, dynamic> payload) async {
    final queue = _loadQueue();
    final id = payload['id'] as String? ?? '';
    queue.removeWhere(
      (e) => e['kind'] == kind && (e['payload'] as Map?)?['id'] == id,
    );
    queue.add({'kind': kind, 'payload': payload});
    await _saveQueue(queue);
  }

  Future<void> _upsertByClientId({
    required String table,
    required String? clientId,
    required Map<String, dynamic> body,
  }) async {
    if (clientId != null && clientId.isNotEmpty) {
      await _client.from(table).delete().eq('client_id', clientId);
    }
    await _client.from(table).insert(body);
  }

  Future<bool> _writeAttempt(ActivityAttempt attempt) async {
    final uuid = await _resolveStudentUuid(attempt.studentId);
    if (uuid == null) return false;
    final body = EducationRowMapper.attemptAnswerInsert(
      studentUuid: uuid,
      skill: attempt.skill,
      category: attempt.category,
      difficulty: attempt.difficulty,
      questionId: attempt.questionId,
      givenAnswer: attempt.givenAnswer,
      correct: attempt.correct,
      attemptedAt: attempt.attemptedAt,
      durationMs: attempt.durationMs,
      deviationScore: attempt.deviationScore,
      clientId: attempt.id.isEmpty ? null : attempt.id,
    );
    final extra = _v2Unsupported ? null : trialFields?.call(attempt);
    try {
      await _upsertByClientId(
        table: 'attempt_answers',
        clientId: attempt.id,
        body: extra == null ? body : {...body, ...extra},
      );
    } on PostgrestException catch (e) {
      if (extra == null || !_isMissingColumn(e)) rethrow;
      _v2Unsupported = true;
      debugPrint(
        'attempt_answers v2 sütunları yok (migration 014 uygulanmamış): '
        '${e.message}',
      );
      await _upsertByClientId(
        table: 'attempt_answers',
        clientId: attempt.id,
        body: body,
      );
    }
    return true;
  }

  Future<bool> _writeSession(ActivitySessionEvent session) async {
    final uuid = await _resolveStudentUuid(session.studentId);
    if (uuid == null) return false;
    final activityId =
        _uuidRe.hasMatch(session.activityId) ? session.activityId : null;
    final body = EducationRowMapper.sessionInsert(
      studentUuid: uuid,
      skill: session.skill,
      category: session.category,
      difficulty: session.difficulty,
      startedAt: session.startedAt,
      finishedAt: session.finishedAt,
      correctCount: session.correctCount,
      wrongCount: session.wrongCount,
      attemptCount: session.attemptCount,
      score: session.score,
      durationMs: session.durationMs,
      activityId: activityId,
      clientId: session.id.isEmpty ? null : session.id,
    );
    await _upsertByClientId(
      table: 'activity_attempts',
      clientId: session.id,
      body: body,
    );
    return true;
  }

  @override
  Future<void> flushQueue() async {
    final queue = List<Map<String, dynamic>>.from(_loadQueue());
    if (queue.isEmpty) return;
    await _saveQueue([]);
    final failed = <Map<String, dynamic>>[];
    for (final item in queue) {
      final kind = item['kind'] as String? ?? '';
      final payload =
          Map<String, dynamic>.from((item['payload'] as Map?) ?? const {});
      try {
        var ok = false;
        if (kind == 'attempt') {
          ok = await _writeAttempt(ActivityAttempt.fromMap(payload));
        } else if (kind == 'session') {
          ok = await _writeSession(ActivitySessionEvent.fromMap(payload));
        }
        if (!ok) failed.add(item);
      } catch (e) {
        debugPrint('flushQueue item failed: $e');
        failed.add(item);
      }
    }
    if (failed.isNotEmpty) {
      final current = _loadQueue();
      await _saveQueue([...current, ...failed]);
    }
  }

  @override
  Future<void> pushAttempt(ActivityAttempt attempt) async {
    try {
      final ok = await _writeAttempt(attempt);
      if (!ok) await _enqueuePending('attempt', attempt.toMap());
    } catch (e) {
      debugPrint('pushAttempt: $e');
      await _enqueuePending('attempt', attempt.toMap());
    }
  }

  @override
  Future<void> pushSession(ActivitySessionEvent session) async {
    try {
      final ok = await _writeSession(session);
      if (!ok) await _enqueuePending('session', session.toMap());
    } catch (e) {
      debugPrint('pushSession: $e');
      await _enqueuePending('session', session.toMap());
    }
  }

  @override
  Future<({List<ActivityAttempt> attempts, List<ActivitySessionEvent> sessions})>
      pullProgress() async {
    final uid = _client.auth.currentUser?.id;
    final attempts = <ActivityAttempt>[];
    final sessions = <ActivitySessionEvent>[];
    if (uid == null) return (attempts: attempts, sessions: sessions);
    try {
      await flushQueue();

      // 1) Bu hesaptaki seçili çocuk (veli/çocuk cihazı).
      final studentRow = await _client
          .from('students')
          .select('id')
          .eq('profile_id', uid)
          .eq('child_key', FamilyLinking.activeChildKey)
          .limit(1)
          .maybeSingle();
      final ownUuid = studentRow?['id']?.toString();
      final localId = FamilyLinking.studentRecordId(authUserId: uid);
      final targets = <String, String>{
        if (ownUuid != null) ownUuid: localId,
      };

      // 2) Öğretmene bağlı öğrenciler (öğretmen cihazı). Denemeler öğrencinin
      // bulut kimliğiyle yazılır; öğretmen ekranları bu kimliği kullanır.
      try {
        final links = await _client
            .from('teacher_student')
            .select('student_id')
            .eq('teacher_id', uid);
        for (final r in links as List) {
          final sid = (r as Map)['student_id']?.toString();
          if (sid != null && sid.isNotEmpty) targets.putIfAbsent(sid, () => sid);
        }
      } catch (e) {
        debugPrint('pullProgress teacher links: $e');
      }

      final meta = <String, Map<String, String>>{};
      for (final entry in targets.entries) {
        final sessionRows = await _client
            .from('activity_attempts')
            .select()
            .eq('student_id', entry.key)
            .order('finished_at', ascending: false)
            .limit(500);
        final answerRows = await _client
            .from('attempt_answers')
            .select()
            .eq('student_id', entry.key)
            .order('attempted_at', ascending: false)
            .limit(2000);
        for (final row in sessionRows as List) {
          sessions.add(EducationRowMapper.sessionFromRow(
            Map<String, dynamic>.from(row as Map),
            fallbackStudentId: entry.value,
          ));
        }
        for (final row in answerRows as List) {
          final m = Map<String, dynamic>.from(row as Map);
          final a = EducationRowMapper.attemptFromRow(
            m,
            fallbackStudentId: entry.value,
          );
          attempts.add(a);
          final prompt = m['prompt_level'] as String?;
          if (prompt != null) {
            meta[a.id] = {
              'prompt': prompt,
              'context': m['context'] as String? ?? 'app',
              'source': m['source'] as String? ?? 'game',
            };
          }
        }
      }
      if (meta.isNotEmpty) await metaSink?.call(meta);
      return (attempts: attempts, sessions: sessions);
    } catch (e) {
      debugPrint('pullProgress: $e');
      return (attempts: attempts, sessions: sessions);
    }
  }
}
