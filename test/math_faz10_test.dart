import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/data/models/skill_keys.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/education/domain/question_selection.dart';
import 'package:luluna/features/mathematics/data/math_categories.dart';
import 'package:luluna/features/mathematics/data/math_question_generator.dart';

void main() {
  group('Math Faz 10', () {
    final gen = MathQuestionGenerator(random: null);

    test('hub sayı / toplama / çıkarma', () {
      expect(
        MathCategories.mvp.map((e) => e.id),
        ['number_recognition', 'addition', 'subtraction'],
      );
      expect(
        MathCategories.mvp.map((e) => e.id),
        isNot(containsAll(['multiplication', 'division', 'fractions'])),
      );
    });

    test('çarpma / bölme / kesir üretir ve operationType set', () {
      for (final entry in {
        'multiplication': 'multiply',
        'division': 'divide',
        'fractions': 'fraction_basic',
      }.entries) {
        for (final tier in SkillTier.values) {
          final qs = gen.generate(
            category: entry.key,
            difficulty: tier,
            count: 2,
          );
          expect(qs, hasLength(2), reason: '${entry.key}/${tier.name}');
          expect(qs.first.metadata['operationType'], entry.value);
          expect(qs.first.isCorrect(qs.first.correctAnswer), isTrue);
        }
      }
    });

    test('çarpma easy a*b doğrulanır', () {
      final q = gen
          .generate(
            category: 'multiplication',
            difficulty: SkillTier.easy,
            count: 1,
          )
          .single;
      final a = q.metadata['a'] as int;
      final b = q.metadata['b'] as int;
      expect(q.isCorrect('${a * b}'), isTrue);
      expect(q.isCorrect('${a * b + 1}'), isFalse);
    });

    test('bölme kalanlı değil', () {
      final q = gen
          .generate(
            category: 'division',
            difficulty: SkillTier.medium,
            count: 1,
          )
          .single;
      final a = q.metadata['a'] as int;
      final b = q.metadata['b'] as int;
      expect(a % b, 0);
      expect(q.isCorrect('${a ~/ b}'), isTrue);
    });

    test('sayma şıklarında 0 yok', () {
      final seeded = MathQuestionGenerator(random: null);
      for (final tier in SkillTier.values) {
        final qs = seeded.generate(
          category: 'number_recognition',
          difficulty: tier,
          count: 8,
        );
        for (final q in qs) {
          expect(
            q.choices.contains('0'),
            isFalse,
            reason: '${q.id} choices=${q.choices}',
          );
          expect(q.correctAnswer, isNot('0'));
        }
      }
    });

    test('oturumda aynı içerik iki kez gelmez', () {
      final seeded = MathQuestionGenerator(random: Random(42));
      for (final category in [
        'number_recognition',
        'addition',
        'subtraction',
      ]) {
        for (final tier in SkillTier.values) {
          final qs = seeded.generate(
            category: category,
            difficulty: tier,
            count: 10,
          );
          final keys = qs
              .map(QuestionSelection.sessionKey)
              .toSet();
          expect(
            keys.length,
            qs.length,
            reason: '$category/${tier.name} duplicate session',
          );
        }
      }
    });

    test('skill_key eşlemesi', () {
      expect(SkillKeys.fromCategory('multiplication'), SkillKeys.multiplication);
      expect(SkillKeys.fromCategory('division'), SkillKeys.division);
      expect(SkillKeys.fromCategory('fractions'), SkillKeys.fractions);
    });
  });
}
