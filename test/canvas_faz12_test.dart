import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/core/canvas/canvas_engine.dart';
import 'package:luluna/data/models/categorization_question.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/categorization/data/categorization_catalog.dart';

void main() {
  group('CanvasEngine', () {
    test('stroke + undo + redo', () {
      final engine = CanvasEngine();
      engine.beginStroke(
        point: const Offset(10, 10),
        color: Colors.red,
        width: 12,
      );
      engine.appendPoint(const Offset(20, 20));
      expect(engine.strokes, hasLength(1));
      expect(engine.strokes.first.points, hasLength(2));
      expect(engine.undo(), isTrue);
      expect(engine.strokes, isEmpty);
      expect(engine.redo(), isTrue);
      expect(engine.strokes, hasLength(1));
    });

    test('clip mask sample path boş değil', () {
      final path = CanvasPalette.sampleClipMask(const Size(200, 200));
      expect(path.computeMetrics().isEmpty, isFalse);
    });

    test('iç dolu ve az taşma kabul, büyük taşma değil', () {
      const size = Size(200, 200);
      final mask = CanvasPalette.outlineFor(0, size);
      final center = Offset(size.width / 2, size.height / 2);
      final filled = CanvasEngine();
      filled.beginStroke(point: center, color: Colors.red, width: 150);
      final full = filled.reviewPaint(mask, size);
      expect(full.filled, isTrue);
      expect(full.spillOk, isTrue);
      expect(full.accepted, isTrue);

      final partial = CanvasEngine();
      partial.beginStroke(point: center, color: Colors.red, width: 16);
      expect(partial.reviewPaint(mask, size).filled, isFalse);

      final spilled = CanvasEngine();
      spilled.beginStroke(point: center, color: Colors.red, width: 150);
      spilled.beginStroke(point: const Offset(12, 12), color: Colors.blue, width: 36);
      spilled.appendPoint(const Offset(40, 70));
      spilled.appendPoint(const Offset(16, 150));
      expect(spilled.reviewPaint(mask, size).spillOk, isFalse);
    });

    test('9 figür outline tanımlı', () {
      expect(CanvasPalette.figureLabels, hasLength(9));
      const size = Size(200, 200);
      for (var i = 0; i < 9; i++) {
        expect(
          CanvasPalette.outlineFor(i, size).computeMetrics().isEmpty,
          isFalse,
        );
      }
    });
  });

  group('CategorizationQuestion', () {
    test('isCorrect / score', () {
      final q = CategorizationCatalog.forTier(SkillTier.easy);
      expect(q.isCorrect(q.correctMapping), isTrue);
      expect(q.score(q.correctMapping), q.items.length);
      final wrong = Map<String, String>.from(q.correctMapping);
      wrong[wrong.keys.first] = '??';
      expect(q.isCorrect(wrong), isFalse);
    });

    test('easy görsel, hard kavramsal', () {
      final easy = CategorizationCatalog.forTier(SkillTier.easy);
      final hard = CategorizationCatalog.forTier(SkillTier.hard);
      expect(easy.level, 'easy');
      expect(hard.level, 'hard');
      expect(hard.categories, contains('Yenebilir'));
    });

    test('toMap / fromMap roundtrip', () {
      final q = CategorizationCatalog.forTier(SkillTier.medium);
      final again = CategorizationQuestion.fromMap(q.toMap());
      expect(again.id, q.id);
      expect(again.isCorrect(q.correctMapping), isTrue);
    });

    test('tüm seviyelerdeki sorular benzersiz kimliklere ve geçerli görsellere sahip', () {
      final seenIds = <String>{};
      final assets = <String>{};
      for (final tier in SkillTier.values) {
        final count = CategorizationCatalog.countFor(tier);
        expect(count, greaterThan(0));
        for (var i = 0; i < count; i++) {
          final q = CategorizationCatalog.forTier(tier, index: i);
          expect(seenIds.add(q.id), isTrue, reason: '${q.id} benzersiz olmalı');
          expect(q.items.length, 4);
          expect(q.categories.length, 2);
          expect(q.correctMapping.length, 4);
          expect(q.isCorrect(q.correctMapping), isTrue);
          for (final item in q.items) {
            expect(item.imageAsset, isNotNull);
            expect(item.imageAsset, startsWith('assets/curriculum/images/cat_'));
            expect(item.imageAsset, endsWith('.webp'));
            assets.add(item.imageAsset!);
          }
        }
      }
      expect(assets.length, greaterThanOrEqualTo(20));
    });
  });
}
