import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/data/models/data_question.dart';
import 'package:luluna/data/models/pattern_question.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/cognition/data/data_question_factory.dart';
import 'package:luluna/features/cognition/data/pattern_catalog.dart';
import 'package:luluna/features/education/domain/activity_models.dart';

void main() {
  group('PatternQuestion', () {
    test('complete missing token', () {
      final q = PatternCatalog.patternFor(SkillTier.easy);
      expect(q.displayPattern.contains('?'), isTrue);
      expect(q.isCorrect(q.correctAnswer), isTrue);
      expect(q.isCorrect('___'), isFalse);
    });

    test('odd one out', () {
      final q = PatternCatalog.oddOneOut(random: Random(1));
      expect(q.kind, PatternKind.oddOneOut);
      expect(q.isCorrect(q.correctAnswer), isTrue);
      expect(q.choices, contains(q.correctAnswer));
      // Şıklar karışık; doğru cevap her zaman D (son şık) olmamalı.
      final positions = <int>{};
      for (var seed = 0; seed < 20; seed++) {
        final shuffled =
            PatternCatalog.oddOneOut(index: 0, random: Random(seed));
        positions.add(shuffled.choices.indexOf(shuffled.correctAnswer));
      }
      expect(positions.length, greaterThan(1));
    });

    test('event order sequence', () {
      final seq3 = PatternCatalog.eventOrder(steps: 3);
      expect(seq3.correctItems, hasLength(3));
      expect(seq3.isCorrectSequence(seq3.correctItems), isTrue);
      // Başlangıç düzeni doğru sıra olmamalı.
      expect(seq3.isCorrectSequence(seq3.items), isFalse);

      final seq4 = PatternCatalog.eventOrder(steps: 4, index: 0);
      expect(seq4.correctItems, hasLength(4));
      expect(seq4.isCorrectSequence(seq4.correctItems), isTrue);
      expect(seq4.isCorrectSequence(seq4.items), isFalse);
      expect(PatternCatalog.eventCountFor(3), 5);
      expect(PatternCatalog.eventCountFor(4), 5);
    });

    test('event order shuffle differs across calls', () {
      final a = PatternCatalog.eventOrder(steps: 3, index: 0);
      final b = PatternCatalog.eventOrder(steps: 3, index: 0);
      // Aynı senaryo, farklı karışım (çok düşük ihtimalle aynı olabilir).
      final sameOrder = List.generate(
        a.items.length,
        (i) => a.items[i] == b.items[i],
      ).every((e) => e);
      // En az birkaç denemede farklı gelsin diye birkaç kez dene.
      var differed = !sameOrder;
      for (var i = 0; i < 8 && !differed; i++) {
        final c = PatternCatalog.eventOrder(steps: 3, index: 0);
        differed = List.generate(
          a.items.length,
          (j) => a.items[j] != c.items[j],
        ).any((e) => e);
      }
      expect(differed, isTrue);
    });

    test('toMap roundtrip', () {
      final q = PatternCatalog.patternFor(SkillTier.hard);
      final again = PatternQuestion.fromMap(q.toMap());
      expect(again.id, q.id);
      expect(again.correctAnswer, q.correctAnswer);
    });
  });

  group('DataQuestion', () {
    test('sample max question', () {
      final q = DataQuestionFactory.build(tier: SkillTier.easy);
      expect(q.dataset, isNotEmpty);
      expect(q.isCorrect(q.correctAnswer), isTrue);
      expect(q.displayAs, DataDisplayAs.table);
    });

    test('hard uses bar chart', () {
      final q = DataQuestionFactory.build(tier: SkillTier.hard);
      expect(q.displayAs, DataDisplayAs.barChart);
    });

    test('attempts özetinden üretir', () {
      final now = DateTime.now();
      final attempts = [
        for (var i = 0; i < 3; i++)
          ActivityAttempt(
            id: 'a$i',
            studentId: 's1',
            skill: 'mathematics',
            category: 'addition',
            difficulty: 'easy',
            questionId: 'q$i',
            givenAnswer: '1',
            correct: true,
            attemptedAt: now,
          ),
        for (var i = 0; i < 5; i++)
          ActivityAttempt(
            id: 'b$i',
            studentId: 's1',
            skill: 'language',
            category: 'antonyms',
            difficulty: 'easy',
            questionId: 'q$i',
            givenAnswer: '1',
            correct: true,
            attemptedAt: now,
          ),
      ];
      final q = DataQuestionFactory.build(
        tier: SkillTier.medium,
        attempts: attempts,
      );
      expect(q.fromAttempts, isTrue);
      expect(q.dataset.containsKey('Türkçe'), isTrue);
      expect(q.correctAnswer, 'Türkçe');
    });

    test('toMap roundtrip', () {
      final q = DataQuestionFactory.build(tier: SkillTier.medium, index: 1);
      final again = DataQuestion.fromMap(q.toMap());
      expect(again.id, q.id);
      expect(again.dataset, q.dataset);
    });
  });
}
