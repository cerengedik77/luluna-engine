import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/data/models/education_question.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/education/domain/question_selection.dart';
import 'package:luluna/features/language/data/language_question_generator.dart';
import 'package:luluna/features/mathematics/data/math_question_generator.dart';

void main() {
  group('QuestionSelection / pool diversity (Faz 18.1)', () {
    test('dil MVP kategorilerinde her zorluk için yeterli benzersiz soru', () {
      final gen = LanguageQuestionGenerator();
      const cats = [
        'five_w1h',
        'concepts',
        'antonyms',
        'word_ordering',
      ];
      for (final cat in cats) {
        for (final d in SkillTier.values) {
          final pool = gen.generate(
            category: cat,
            difficulty: d,
            count: 10,
          );
          final minUnique = cat == 'concepts' ? 9 : 8;
          expect(pool.length, greaterThanOrEqualTo(minUnique),
              reason: '$cat/${d.name} length');
          final ids = pool.map((e) => e.id).toSet();
          expect(ids.length, greaterThanOrEqualTo(minUnique),
              reason: '$cat/${d.name} unique');
        }
      }
    });

    test('matematik MVP: oturumda tekrar yok (sayı tanımada aynı sayı bir kez)', () {
      final gen = MathQuestionGenerator();
      for (final cat in [
        'number_recognition',
        'addition',
        'subtraction',
      ]) {
        for (final d in SkillTier.values) {
          final qs = gen.generate(category: cat, difficulty: d, count: 10);
          expect(qs, isNotEmpty, reason: '$cat/${d.name}');
          final keys = qs.map(QuestionSelection.sessionKey).toSet();
          expect(keys.length, qs.length, reason: '$cat/${d.name} sessionKey');
          expect(qs.map((e) => e.id).toSet().length, qs.length,
              reason: '$cat/${d.name} id');
        }
      }
    });

    test('çıkarma: aynı turda aynı işlem (örn. 7-3) iki kez gelmez', () {
      final pool = [
        for (final e in [
          ('7 top vardı. 3 tanesi gitti.', '4'),
          ('7 balık vardı. 3 tanesi gitti.', '4'),
          ('8 elma vardı. 2 tanesi gitti.', '6'),
          ('8 kitap vardı. 4 tanesi gitti.', '4'),
          ('9 yıldız vardı. 4 tanesi gitti.', '5'),
        ])
          EducationQuestion(
            id: 't-${e.$1.hashCode}',
            category: 'subtraction',
            skill: SkillArea.mathematics,
            difficulty: SkillTier.medium,
            instruction: 'x',
            questionText: e.$1,
            choices: const ['3', '4', '5', '6'],
            correctAnswer: e.$2,
          ),
      ];
      final picked = QuestionSelection.pickWithoutRecent(
        pool: pool,
        recentIds: const [],
        count: 5,
        random: Random(1),
      );
      final keys = picked.map(QuestionSelection.sessionKey).toSet();
      expect(keys.length, picked.length);
      expect(
        picked.where((q) => q.questionText.contains('7 ')).length,
        lessThanOrEqualTo(1),
      );
    });

    test('recent exclude: havuz büyükse son görülenler gelmez', () {
      final gen = LanguageQuestionGenerator();
      final first = gen.generate(
        category: 'antonyms',
        difficulty: SkillTier.easy,
        count: 10,
      );
      final recent = first.map((e) => e.id).toList();
      final second = gen.generate(
        category: 'antonyms',
        difficulty: SkillTier.easy,
        count: 5,
        excludeIds: recent,
      );
      expect(second.length, 5);
      // easy antonyms pool = 10; recent = 10 → pool <= recent → tekrar serbest
      // Bu yüzden önce 5 recent ile dene:
      final partial = recent.take(5).toList();
      final filtered = gen.generate(
        category: 'antonyms',
        difficulty: SkillTier.easy,
        count: 5,
        excludeIds: partial,
      );
      for (final q in filtered) {
        expect(partial.contains(q.id), isFalse);
      }
    });

    test('recentQuestionIds son N benzersiz id döner', () {
      final now = DateTime.now();
      final attempts = [
        for (var i = 0; i < 15; i++)
          ActivityAttempt(
            id: 'a$i',
            studentId: 's1',
            skill: 'language',
            category: 'antonyms',
            difficulty: 'easy',
            questionId: 'q${i % 12}',
            givenAnswer: 'x',
            correct: true,
            attemptedAt: now.add(Duration(seconds: i)),
          ),
      ];
      final recent = QuestionSelection.recentQuestionIds(
        attempts: attempts,
        category: 'antonyms',
        difficulty: 'easy',
        window: 10,
      );
      expect(recent.length, lessThanOrEqualTo(10));
      expect(recent.first, 'q${14 % 12}'); // en yeni
    });
  });
}
