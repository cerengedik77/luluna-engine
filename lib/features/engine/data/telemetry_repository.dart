import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/telemetry_event.dart';

/// Oyun olaylarını yalnızca cihazda saklar (KVKK: ham veri cihazdan çıkmaz).
///
/// Her dokunuşta diske yazmamak için olaylar bellekte biriktirilir ve
/// oturum bitince, uygulama arka plana geçince ya da tampon dolunca yazılır.
class TelemetryRepository {
  TelemetryRepository(this._prefs, {this.maxEventsPerStudent = 4000});

  final SharedPreferences _prefs;
  final int maxEventsPerStudent;

  static const _prefix = 'engine_telemetry_v1_';
  static const _flushEvery = 25;

  final Map<String, List<TelemetryEvent>> _pending = {};

  static const _flushOn = {
    TelemetryEventType.sessionEnd,
    TelemetryEventType.earlyExit,
    TelemetryEventType.appPaused,
    TelemetryEventType.teacherLabel,
  };

  Future<void> record(TelemetryEvent event) async {
    if (event.studentId.isEmpty) return;
    final list = _pending.putIfAbsent(event.studentId, () => []);
    list.add(event);
    if (list.length >= _flushEvery || _flushOn.contains(event.type)) {
      await flush(event.studentId);
    }
  }

  Future<void> flush([String? studentId]) async {
    final ids = studentId == null ? [..._pending.keys] : [studentId];
    for (final id in ids) {
      final pending = _pending.remove(id);
      if (pending == null || pending.isEmpty) continue;
      final all = [..._load(id), ...pending];
      final trimmed = all.length > maxEventsPerStudent
          ? all.sublist(all.length - maxEventsPerStudent)
          : all;
      await _prefs.setString(
        '$_prefix$id',
        jsonEncode([for (final e in trimmed) e.toMap()]),
      );
    }
  }

  /// Kaydedilmiş ve henüz yazılmamış olaylar birlikte.
  List<TelemetryEvent> forStudent(String studentId) => [
        ..._load(studentId),
        ...?_pending[studentId],
      ];

  /// Veli isteğiyle ya da hesap silinirken çocuğun tüm olay kaydını siler.
  Future<void> clear(String studentId) async {
    _pending.remove(studentId);
    await _prefs.remove('$_prefix$studentId');
  }

  /// Rıza geri çekildiğinde bu cihazdaki tüm olay kayıtlarını siler.
  Future<void> clearAll() async {
    _pending.clear();
    for (final key in _prefs.getKeys().toList()) {
      if (key.startsWith(_prefix)) await _prefs.remove(key);
    }
  }

  List<TelemetryEvent> _load(String studentId) {
    final raw = _prefs.getString('$_prefix$studentId');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in list)
          if (e is Map)
            if (TelemetryEvent.fromMap(Map<String, dynamic>.from(e))
                case final event?)
              event,
      ];
    } catch (_) {
      return const [];
    }
  }
}
