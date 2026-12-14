import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/data/repositories/education_row_mapper.dart';

void main() {
  test('attemptFromRow maps client_id and fields', () {
    final a = EducationRowMapper.attemptFromRow(
      {
        'id': 'db-uuid',
        'client_id': 'local-attempt-1',
        'skill': 'mathematics',
        'category': 'addition',
        'difficulty': 'easy',
        'question_id': 'q1',
        'given_answer': '2',
        'correct': true,
        'attempted_at': '2026-01-01T12:00:00.000Z',
        'duration_ms': 1200,
      },
      fallbackStudentId: 'parent-uid',
    );
    expect(a.id, 'local-attempt-1');
    expect(a.studentId, 'parent-uid');
    expect(a.correct, isTrue);
    expect(a.durationMs, 1200);
  });

  test('sessionInsert omits non-uuid activity_id via caller; keeps client_id', () {
    final body = EducationRowMapper.sessionInsert(
      studentUuid: '11111111-1111-1111-1111-111111111111',
      skill: 'language',
      category: 'synonyms',
      difficulty: 'medium',
      startedAt: DateTime.utc(2026, 1, 1, 12),
      finishedAt: DateTime.utc(2026, 1, 1, 12, 5),
      correctCount: 3,
      wrongCount: 1,
      attemptCount: 4,
      score: 75,
      durationMs: 300000,
      clientId: 'sess_1',
    );
    expect(body['client_id'], 'sess_1');
    expect(body.containsKey('activity_id'), isFalse);
  });

  test('sessionFromRow falls back activity label', () {
    final s = EducationRowMapper.sessionFromRow(
      {
        'id': 'db-sess',
        'client_id': 'sess_9',
        'skill': 'puzzle',
        'category': 'jigsaw',
        'difficulty': 'hard',
        'started_at': '2026-02-01T10:00:00.000Z',
        'finished_at': '2026-02-01T10:10:00.000Z',
        'correct_count': 1,
        'wrong_count': 0,
        'attempt_count': 1,
        'score': 100,
        'duration_ms': 60000,
      },
      fallbackStudentId: 'uid',
    );
    expect(s.id, 'sess_9');
    expect(s.activityId, 'puzzle_jigsaw');
    expect(s.score, 100);
  });
}
