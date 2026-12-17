import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/meb_form_engine.dart';
import '../domain/meb_form_models.dart';

/// Formun bir değerlendirme turu (formda 5 tur sütunu var).
class MebRound {
  const MebRound(this.date, this.marks, this.suggestedModules);
  final DateTime date;

  /// kod → "+" / "−"
  final Map<String, MebMark> marks;
  final List<int> suggestedModules;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'marks': {for (final e in marks.entries) e.key: e.value.name},
        'modules': suggestedModules,
      };

  static MebRound fromJson(Map<String, dynamic> j) => MebRound(
        DateTime.parse(j['date'] as String),
        {
          for (final e in (j['marks'] as Map).entries)
            e.key as String: MebMark.values.byName(e.value as String),
        },
        [for (final v in (j['modules'] as List)) (v as num).toInt()],
      );
}

/// Öğretmen işaretleri ve kaydedilmiş değerlendirme turları (bu cihaz).
class MebMarkStore {
  MebMarkStore(this._prefs);
  final SharedPreferences _prefs;

  static String _markKey(String s) => 'meb_form_marks_v1_$s';
  static String _roundKey(String s) => 'meb_form_rounds_v1_$s';

  Map<String, MebManualMark> teacherMarks(String studentId) {
    final raw = _prefs.getString(_markKey(studentId));
    if (raw == null) return const {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return {
        for (final e in m.entries)
          e.key: MebManualMark(
            MebMark.values.byName((e.value as Map)['mark'] as String),
            MebMarkSource.teacher,
            DateTime.parse((e.value as Map)['date'] as String),
            note: ((e.value as Map)['note'] as String?) ?? '',
          ),
      };
    } catch (_) {
      return const {};
    }
  }

  Future<void> setTeacherMark(
    String studentId,
    String code,
    MebMark? mark,
  ) async {
    final all = {
      for (final e in teacherMarks(studentId).entries)
        e.key: {
          'mark': e.value.mark.name,
          'date': e.value.date.toIso8601String(),
          'note': e.value.note,
        },
    };
    if (mark == null) {
      all.remove(code);
    } else {
      all[code] = {
        'mark': mark.name,
        'date': DateTime.now().toIso8601String(),
        'note': '',
      };
    }
    await _prefs.setString(_markKey(studentId), jsonEncode(all));
  }

  List<MebRound> rounds(String studentId) {
    final raw = _prefs.getString(_roundKey(studentId));
    if (raw == null) return const [];
    try {
      return [
        for (final r in jsonDecode(raw) as List)
          MebRound.fromJson(r as Map<String, dynamic>),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Turu kaydeder; formdaki gibi en fazla 5 tur tutulur (en eski düşer).
  Future<void> addRound(String studentId, MebRound round) async {
    final list = [...rounds(studentId), round];
    final keep = list.length > 5 ? list.sublist(list.length - 5) : list;
    await _prefs.setString(
      _roundKey(studentId),
      jsonEncode([for (final r in keep) r.toJson()]),
    );
  }

  static String _ramKey(String s) => 'meb_ram_report_end_v1_$s';

  /// RAM destek eğitim raporunun bitiş tarihi (öğretmen girer).
  DateTime? ramReportEnd(String studentId) {
    final raw = _prefs.getString(_ramKey(studentId));
    return raw == null ? null : DateTime.tryParse(raw);
  }

  Future<void> setRamReportEnd(String studentId, DateTime? date) async {
    if (date == null) {
      await _prefs.remove(_ramKey(studentId));
    } else {
      await _prefs.setString(_ramKey(studentId), date.toIso8601String());
    }
  }
}
