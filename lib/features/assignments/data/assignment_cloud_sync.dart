import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/assignment_models.dart';

/// Ödevi buluta yazma (best-effort). Demo Mode’da no-op.
abstract class AssignmentCloudSync {
  Future<void> push(HomeworkAssignment assignment);
  Future<void> delete(String assignmentId);
}

class NoopAssignmentCloudSync implements AssignmentCloudSync {
  const NoopAssignmentCloudSync();

  @override
  Future<void> push(HomeworkAssignment assignment) async {}

  @override
  Future<void> delete(String assignmentId) async {}
}

class SupabaseAssignmentCloudSync implements AssignmentCloudSync {
  SupabaseAssignmentCloudSync(this._client);

  final SupabaseClient _client;

  @override
  Future<void> push(HomeworkAssignment assignment) async {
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
      });
      for (final sid in assignment.studentIds) {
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
    try {
      await _client.from('assignments').delete().eq('id', assignmentId);
    } catch (e) {
      debugPrint('AssignmentCloudSync.delete: $e');
    }
  }
}
