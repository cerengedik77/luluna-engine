import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../data/models/child_profile.dart';
import '../../../data/models/family_linking.dart';
import '../../../data/models/student_profile.dart';

class StudentInviteResult {
  const StudentInviteResult({
    required this.studentId,
    required this.inviteCode,
    required this.childName,
  });

  final String studentId;
  final String inviteCode;
  final String childName;
}

/// Veli davet kodu + öğretmen redeem.
abstract class StudentInviteRepository {
  Future<StudentInviteResult> ensureParentChildInvite(ChildProfile profile);

  Future<String?> loadInviteCode();

  Future<StudentProfile> redeemAsTeacher(String code);

  /// Demo Mode’da öğretmenin bağladığı yerel öğrenciler.
  List<StudentProfile> localLinkedStudents();
}

class SupabaseStudentInviteRepository implements StudentInviteRepository {
  SupabaseStudentInviteRepository(this._client);

  final SupabaseClient _client;

  @override
  List<StudentProfile> localLinkedStudents() => const [];

  @override
  Future<StudentInviteResult> ensureParentChildInvite(
    ChildProfile profile,
  ) async {
    dynamic rows;
    try {
      rows = await _client.rpc(
        'ensure_parent_child_invite_v2',
        params: {
          'p_child_key': FamilyLinking.activeChildKey,
          'p_child_name': profile.name.trim(),
          'p_profile_json': profile.toMap(),
        },
      );
    } on PostgrestException catch (e) {
      // Eski veritabanı (migration 016 yok): tek çocuklu eski fonksiyon.
      if (FamilyLinking.activeChildKey.isNotEmpty) rethrow;
      debugPrint('ensure_parent_child_invite_v2: $e');
      rows = await _client.rpc(
        'ensure_parent_child_invite',
        params: {
          'p_child_name': profile.name.trim(),
          'p_profile_json': profile.toMap(),
        },
      );
    }
    final list = rows is List ? rows : const [];
    if (list.isEmpty) {
      throw StateError('Davet kodu oluşturulamadı.');
    }
    final row = Map<String, dynamic>.from(list.first as Map);
    return StudentInviteResult(
      studentId: row['student_id'].toString(),
      inviteCode: (row['invite_code'] as String? ?? '').toUpperCase(),
      childName: row['child_name'] as String? ?? profile.name,
    );
  }

  @override
  Future<String?> loadInviteCode() async {
    final uid = _client.auth.currentUser?.id;
    if (uid == null) return null;
    try {
      final student = await _client
          .from('students')
          .select('id')
          .eq('profile_id', uid)
          .eq('child_key', FamilyLinking.activeChildKey)
          .limit(1)
          .maybeSingle();
      final sid = student?['id']?.toString();
      if (sid == null) return null;
      final row = await _client
          .from('student_invite_codes')
          .select('code')
          .eq('student_id', sid)
          .limit(1)
          .maybeSingle();
      return (row?['code'] as String?)?.toUpperCase();
    } catch (e) {
      debugPrint('loadInviteCode: $e');
      return null;
    }
  }

  @override
  Future<StudentProfile> redeemAsTeacher(String code) async {
    final normalized = code.trim().toUpperCase();
    if (normalized.length < 4) {
      throw ArgumentError('Geçerli bir davet kodu girin.');
    }
    try {
      final rows = await _client.rpc(
        'redeem_student_invite',
        params: {'invite_code': normalized},
      );
      final list = rows is List ? rows : const [];
      if (list.isEmpty) {
        throw StateError('Kod geçersiz veya bulunamadı.');
      }
      final row = Map<String, dynamic>.from(list.first as Map);
      return StudentProfile(
        id: row['student_id'].toString(),
        name: row['child_name'] as String? ?? 'Öğrenci',
        skillLevels: const [],
        teacherIds: const [],
      );
    } on PostgrestException catch (e) {
      final msg = e.message;
      if (msg.contains('invalid_invite_code')) {
        throw StateError('Kod geçersiz. Veliden aldığınız kodu kontrol edin.');
      }
      throw StateError('Bağlama başarısız. Kodu kontrol edip tekrar deneyin.');
    }
  }
}

/// Demo Mode — kod ve bağlantılar SharedPreferences’ta.
class LocalStudentInviteRepository implements StudentInviteRepository {
  LocalStudentInviteRepository(this._prefs, {this.studentRecordId});

  final SharedPreferences _prefs;

  /// Çocuğun denemelerinin kaydedildiği kimlik (veli oturumu). Verilmezse
  /// eski davranış: isimden türetilen kimlik.
  final String Function()? studentRecordId;
  static String get _codeKey =>
      'local_invite_code_v1${FamilyLinking.childSuffix}';
  static String get _studentKey =>
      'local_invite_student_v1${FamilyLinking.childSuffix}';
  static const _allStudentsKey = 'local_invite_students_v2';
  static const _linksKey = 'local_teacher_links_v1';

  static String _genCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  @override
  Future<StudentInviteResult> ensureParentChildInvite(
    ChildProfile profile,
  ) async {
    var code = _prefs.getString(_codeKey);
    code ??= _genCode();
    final recordId = studentRecordId?.call() ?? '';
    final studentId = recordId.isNotEmpty
        ? recordId
        : 'local-student-${profile.name.hashCode.abs()}';
    await _prefs.setString(_codeKey, code);
    final entry = {
      'id': studentId,
      'name': profile.name.trim(),
      'code': code,
      'profile': profile.toMap(),
    };
    await _prefs.setString(_studentKey, jsonEncode(entry));
    // Aynı cihazda birden çok çocuğun kodu: öğretmen hangisini girerse o.
    final all = _allLocalInvites()
      ..removeWhere((e) => e['code'] == code || e['id'] == studentId)
      ..add(entry);
    await _prefs.setString(_allStudentsKey, jsonEncode(all));
    return StudentInviteResult(
      studentId: studentId,
      inviteCode: code,
      childName: profile.name.trim(),
    );
  }

  @override
  Future<String?> loadInviteCode() async => _prefs.getString(_codeKey);

  @override
  Future<StudentProfile> redeemAsTeacher(String code) async {
    final normalized = code.trim().toUpperCase();
    final candidates = [..._allLocalInvites()];
    final raw = _prefs.getString(_studentKey);
    if (raw != null && raw.isNotEmpty) {
      candidates.add(Map<String, dynamic>.from(jsonDecode(raw) as Map));
    }
    if (candidates.isEmpty) {
      throw StateError(
        'Bu cihazda bu kod yok. Bulut modunda velinin ürettiği kodu kullanın.',
      );
    }
    final map = candidates.firstWhere(
      (e) => (e['code'] as String? ?? '').toUpperCase() == normalized,
      orElse: () =>
          throw StateError('Kod geçersiz. Veliden aldığınız kodu kontrol edin.'),
    );
    final student = StudentProfile(
      id: map['id'] as String? ?? 'local-student',
      name: map['name'] as String? ?? 'Öğrenci',
      skillLevels: const [],
      teacherIds: const [],
    );
    final links = localLinkedStudents();
    if (!links.any((e) => e.id == student.id)) {
      links.add(student);
      await _prefs.setString(
        _linksKey,
        jsonEncode([
          for (final e in links) {'id': e.id, 'name': e.name},
        ]),
      );
    }
    return student;
  }

  List<Map<String, dynamic>> _allLocalInvites() {
    final raw = _prefs.getString(_allStudentsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return [
        for (final e in jsonDecode(raw) as List)
          Map<String, dynamic>.from(e as Map),
      ];
    } catch (_) {
      return [];
    }
  }

  @override
  List<StudentProfile> localLinkedStudents() {
    final raw = _prefs.getString(_linksKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return [
        for (final e in list)
          StudentProfile(
            id: (e as Map)['id'] as String? ?? '',
            name: e['name'] as String? ?? '',
            skillLevels: const [],
            teacherIds: const [],
          ),
      ];
    } catch (_) {
      return [];
    }
  }
}
