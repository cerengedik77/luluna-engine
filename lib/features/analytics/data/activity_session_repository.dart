import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/analytics_models.dart';

class ActivitySessionRepository {
  ActivitySessionRepository(
    this._prefs, {
    this.onAppended,
  });

  final SharedPreferences _prefs;
  final Future<void> Function(ActivitySessionEvent event)? onAppended;
  static const _key = 'activity_sessions_v1';

  List<ActivitySessionEvent> loadAll() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in list)
          ActivitySessionEvent.fromMap(Map<String, dynamic>.from(e as Map)),
      ];
    } catch (_) {
      return const [];
    }
  }

  Future<void> append(ActivitySessionEvent event) async {
    final all = [...loadAll(), event];
    await _prefs.setString(
      _key,
      jsonEncode(all.map((e) => e.toMap()).toList()),
    );
    await onAppended?.call(event);
  }

  Future<void> mergeAll(Iterable<ActivitySessionEvent> remote) async {
    final byId = <String, ActivitySessionEvent>{
      for (final s in loadAll())
        if (s.id.isNotEmpty) s.id: s,
    };
    for (final s in remote) {
      if (s.id.isEmpty) continue;
      byId[s.id] = s;
    }
    await _prefs.setString(
      _key,
      jsonEncode(byId.values.map((e) => e.toMap()).toList()),
    );
  }

  List<ActivitySessionEvent> forStudent(String studentId) =>
      loadAll().where((e) => e.studentId == studentId).toList();
}
