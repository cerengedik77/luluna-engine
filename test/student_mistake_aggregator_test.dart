import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/features/analytics/domain/student_mistake_aggregator.dart';
import 'package:luluna/features/education/domain/activity_models.dart';

void main() {
  ActivityAttempt attempt({
    required String id,
    required String questionId,
    required String category,
    required bool correct,
    required String answer,
    DateTime? at,
  }) {
    return ActivityAttempt(
      id: id,
      studentId: 's1',
      skill: 'mathematics',
      category: category,
      difficulty: 'easy',
      questionId: questionId,
      givenAnswer: answer,
      correct: correct,
      attemptedAt: at ?? DateTime(2026, 9, 25),
    );
  }

  test('yanlışları soru bazında gruplar ve sık olana göre sıralar', () {
    final groups = StudentMistakeAggregator.fromAttempts([
      attempt(
        id: '1',
        questionId: 'q-a',
        category: 'addition',
        correct: false,
        answer: '3',
      ),
      attempt(
        id: '2',
        questionId: 'q-a',
        category: 'addition',
        correct: false,
        answer: '4',
        at: DateTime(2026, 9, 26),
      ),
      attempt(
        id: '3',
        questionId: 'q-a',
        category: 'addition',
        correct: true,
        answer: '5',
      ),
      attempt(
        id: '4',
        questionId: 'q-b',
        category: 'oddOne',
        correct: false,
        answer: 'Masa',
      ),
    ]);

    expect(groups, hasLength(2));
    expect(groups.first.questionId, 'q-a');
    expect(groups.first.wrongCount, 2);
    expect(groups.first.wrongAnswers, ['4', '3']);
    expect(groups.last.questionId, 'q-b');
    expect(groups.last.categoryLabel, 'Farklı Olanı Bul');
    expect(StudentMistakeAggregator.totalWrongAttempts([
      attempt(
        id: '1',
        questionId: 'q-a',
        category: 'addition',
        correct: false,
        answer: '3',
      ),
      attempt(
        id: '2',
        questionId: 'q-a',
        category: 'addition',
        correct: true,
        answer: '5',
      ),
    ]), 1);
  });
}
