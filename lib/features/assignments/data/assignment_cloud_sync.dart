import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/assignment_models.dart';

/// Ödevi bulutla eşitler (en iyi çaba). Demo Mode’da no-op.
///
/// Öğretmen cihazı ödevi yazar; çocuk cihazı (veli hesabı) ödevi okur ve
/// tamamladığında durumunu günceller; öğretmen cihazı durumu geri okur.
abstract class AssignmentCloudSync {
  Future<void> push(HomeworkAssignment assignment);
  Future<void> delete(String assignmentId);

  /// Bu öğrencilerin bu ödevi tamamladığını yazar.
  Future<void> markCompleted(String assignmentId, Iterable<String> studentIds);

  /// Bu hesabın görebildiği ödevler (öğretmen: verdikleri; veli: çocuğuna
  /// verilenler) ve tamamlanma durumları.
  Future<List<HomeworkAssignment>> pull();
}

class NoopAssignmentCloudSync implements AssignmentCloudSync {
  const NoopAssignmentCloudSync();

  @override
  Future<void> push(HomeworkAssignment assignment) async {}

  @override
  Future<void> delete(String assignmentId) async {}

  @override
  Future<void> markCompleted(
    String assignmentId,
    Iterable<String> studentIds,
  ) async {}

  @override
  Future<List<HomeworkAssignment>> pull() async => const [];
}

class SupabaseAssignmentCloudSync implements AssignmentCloudSync {
  SupabaseAssignmentCloudSync(this._client);

  final SupabaseClient _client;

  static final _uuidRe = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  static bool _isUuid(String id) => _uuidRe.hasMatch(id);

  @override
  Future<void> push(HomeworkAssignment assignment) async {
    if (!_isUuid(assignment.id)) return;
    try {
      await _client.from('assignments').upsert({
        'id': assignment.id,
        'teacher_id': assignment.teacherId,
        'title': assignment.title,
        'skill': assignment.skill.name,
        'category': assignment.category,
        'difficulty': assignment.difficulty.name,
        'question_count': assignment.questionCount,
        'due_at': assignment.dueAt?.toIso8601String(),
        'created_at': assignment.createdAt.toIso8601String(),
        // Sütun boş olamaz: hazır içerikte boş liste.
        'embedded_questions': [
          for (final q in assignment.customQuestions) q.toMap(),
        ],
      });
      for (final sid in assignment.studentIds.where(_isUuid)) {
        await _client.from('assignment_students').upsert({
          'assignment_id': assignment.id,
          'student_id': sid,
          'status': assignment.isCompletedBy(sid) ? 'completed' : 'assigned',
        });
      }
    } catch (e) {
      debugPrint('AssignmentCloudSync.push: $e');
    }
  }

  @override
  Future<void> delete(String assignmentId) async {
    if (!_isUuid(assignmentId)) return;
    try {
      await _client.from('assignments').delete().eq('id', assignmentId);
    } catch (e) {
      debugPrint('AssignmentCloudSync.delete: $e');
    }
  }

  @override
  Future<void> markCompleted(
    String assignmentId,
    Iterable<String> studentIds,
  ) async {
    if (!_isUuid(assignmentId)) return;
    final now = DateTime.now().toUtc().toIso8601String();
    for (final sid in studentIds.where(_isUuid).toSet()) {
      try {
        await _client
            .from('assignment_students')
            .update({
              'status': 'completed',
              'completed_at': now,
              'updated_at': now,
            })
            .eq('assignment_id', assignmentId)
            .eq('student_id', sid);
      } catch (e) {
        debugPrint('AssignmentCloudSync.markCompleted: $e');
      }
    }
  }

  @override
  Future<List<HomeworkAssignment>> pull() async {
    if (_client.auth.currentUser == null) return const [];
    try {
      final rows = await _client
          .from('assignments')
          .select('*, assignment_students(student_id, status)')
          .order('created_at', ascending: false)
          .limit(300);
      return [
        for (final r in rows as List)
          _fromRow(Map<String, dynamic>.from(r as Map)),
      ];
    } catch (e) {
      debugPrint('AssignmentCloudSync.pull: $e');
      return const [];
    }
  }

  static HomeworkAssignment _fromRow(Map<String, dynamic> r) {
    final links = [
      for (final l in (r['assignment_students'] as List? ?? const []))
        Map<String, dynamic>.from(l as Map),
    ];
    return HomeworkAssignment.fromMap({
      'id': r['id']?.toString() ?? '',
      'teacherId': r['teacher_id']?.toString() ?? '',
      'title': r['title'] as String? ?? 'Ödev',
      'skill': r['skill'] as String?,
      'category': r['category'] as String? ?? '',
      'difficulty': r['difficulty'] as String?,
      'questionCount': r['question_count'] as int? ?? 10,
      'studentIds': [
        for (final l in links) l['student_id']?.toString() ?? '',
      ]..removeWhere((e) => e.isEmpty),
      'createdAt': r['created_at']?.toString(),
      'dueAt': r['due_at']?.toString(),
      'completedStudentIds': [
        for (final l in links)
          if (l['status'] == 'completed') l['student_id']?.toString() ?? '',
      ]..removeWhere((e) => e.isEmpty),
      if (r['embedded_questions'] is List &&
          (r['embedded_questions'] as List).isNotEmpty)
        'customQuestions': r['embedded_questions'],
    });
  }
}
