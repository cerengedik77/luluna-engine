import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/features/analytics/domain/mistake_display_labels.dart';
import 'package:luluna/features/analytics/domain/student_mistake_aggregator.dart';
import 'package:luluna/features/education/domain/activity_models.dart';

void main() {
  test('zorluk etiketleri Türkçe', () {
    expect(MistakeDisplayLabels.difficultyLabel('easy'), 'Kolay');
    expect(MistakeDisplayLabels.difficultyLabel('medium'), 'Orta');
    expect(MistakeDisplayLabels.difficultyLabel('hard'), 'Zor');
  });

  test('soru özeti teknik ID yerine kısa Türkçe metin', () {
    expect(
      MistakeDisplayLabels.questionSummary(
        questionId: 'math-number_recognition-0-3-elma',
        category: 'number_recognition',
        difficulty: 'easy',
      ),
      'Sayı Tanıma · Kolay · 1. soru',
    );
    expect(
      MistakeDisplayLabels.questionSummary(
        questionId: 'math-add-easy-2-1-4',
        category: 'addition',
        difficulty: 'easy',
      ),
      'Toplama · Kolay · 3. soru',
    );
    expect(
      MistakeDisplayLabels.questionSummary(
        questionId: 'lang-ant-easy-4',
        category: 'antonyms',
        difficulty: 'easy',
      ),
      'Zıt Kavramlar · Kolay · 5. soru',
    );
  });

  test('StudentMistakeGroup display getters', () {
    final group = StudentMistakeAggregator.fromAttempts([
      ActivityAttempt(
        id: '1',
        studentId: 's1',
        skill: 'mathematics',
        category: 'number_recognition',
        difficulty: 'easy',
        questionId: 'math-number_recognition-0-3-elma',
        givenAnswer: '2',
        correct: false,
        attemptedAt: DateTime(2026, 9, 25),
      ),
    ]).single;

    expect(group.difficultyLabel, 'Kolay');
    expect(group.questionDisplayLabel, 'Sayı Tanıma · Kolay · 1. soru');
    expect(group.questionDisplayLabel, isNot(contains('math-')));
  });
}
