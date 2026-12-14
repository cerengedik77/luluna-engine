import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/features/education/data/activity_attempt_repository.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/puzzle/data/puzzle_catalog.dart';
import 'package:luluna/features/puzzle/domain/puzzle_board.dart';
import 'package:luluna/features/puzzle/domain/puzzle_image_splitter.dart';
import 'package:luluna/features/puzzle/domain/puzzle_jigsaw.dart';
import 'package:luluna/features/puzzle/presentation/puzzle_widgets.dart';

void main() {
  group('PuzzleImageSplitter', () {
    test('3 parça 1×3 dilimleri', () {
      final slices = PuzzleImageSplitter.split(
        rows: 1,
        cols: 3,
        pieceCount: 3,
      );
      expect(slices, hasLength(3));
      expect(slices[0].srcRect, const Rect.fromLTWH(0, 0, 1 / 3, 1));
      expect(slices[2].col, 2);
      final px = PuzzleImageSplitter.toSourcePixels(
        slices[1].srcRect,
        const Size(300, 100),
      );
      expect(px.left, closeTo(100, 0.01));
      expect(px.width, closeTo(100, 0.01));
    });

    test('10 parça 2×5', () {
      final slices = PuzzleImageSplitter.split(
        rows: 2,
        cols: 5,
        pieceCount: 10,
      );
      expect(slices, hasLength(10));
      expect(slices[5].row, 1);
      expect(slices[5].col, 0);
    });
  });

  group('PuzzleBoard', () {
    test('layoutFor 4, 6 ve 10', () {
      expect(PuzzleBoard.layoutFor(4), (2, 2));
      expect(PuzzleBoard.layoutFor(6), (2, 3));
      expect(PuzzleBoard.layoutFor(10), (2, 5));
    });

    test('yalnızca doğru slot snap', () {
      final board = PuzzleBoard.forPieceCount(3, random: null);
      // Tray karışık olabilir; parça 0 yanlış slota.
      final wrong = board.placeCorrectOnly(0, 1);
      expect(wrong, PuzzlePlaceResult.rejected);
      expect(board.slots.every((e) => e == null), isTrue);

      expect(board.placeCorrectOnly(0, 0), PuzzlePlaceResult.snapped);
      expect(board.slots[0], 0);
      expect(board.placeCorrectOnly(1, 1), PuzzlePlaceResult.snapped);
      expect(board.placeCorrectOnly(2, 2), PuzzlePlaceResult.snapped);
      expect(board.isComplete, isTrue);
    });

    test('nearestSlot hücre içinde döner', () {
      final board = PuzzleBoard.forPieceCount(3);
      const size = Size(300, 150);
      expect(board.nearestSlot(const Offset(150, -12), size), 0);
      expect(board.nearestSlot(const Offset(150, 75), size), 1);
      expect(board.nearestSlot(const Offset(150, 125), size), 2);
    });

    test('debugForceComplete', () {
      final board = PuzzleBoard.forPieceCount(5);
      board.debugForceComplete();
      expect(board.isComplete, isTrue);
      expect(board.tray, isEmpty);
    });
  });

  group('puzzle attempt kaydı', () {
    test('tamamlanınca activity_attempts', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = ActivityAttemptRepository(prefs);
      await repo.append(
        ActivityAttempt(
          id: 'p1',
          studentId: 's1',
          skill: 'puzzle',
          category: 'puzzle',
          difficulty: 'easy',
          questionId: 'puzzle-3',
          givenAnswer: 'complete',
          correct: true,
          attemptedAt: DateTime.now(),
        ),
      );
      expect(repo.forStudent('s1').single.category, 'puzzle');
    });
  });

  group('PuzzleCatalog', () {
    test('4 / 6 / 10 parça sahneleri ayrı', () {
      expect(PuzzleCatalog.scenesFor(4), hasLength(9));
      expect(PuzzleCatalog.scenesFor(6), hasLength(10));
      expect(PuzzleCatalog.scenesFor(10), hasLength(10));
      expect(
        PuzzleCatalog.scenesFor(4).every((s) => s.pieceCount == 4),
        isTrue,
      );
      expect(
        PuzzleCatalog.scenesFor(6).every((s) => s.pieceCount == 6),
        isTrue,
      );
      expect(
        PuzzleCatalog.scenesFor(10).every((s) => s.pieceCount == 10),
        isTrue,
      );
    });

    test('döngü sonraki sahneye geçer', () {
      final a = PuzzleCatalog.sceneAt(4, 0);
      final b = PuzzleCatalog.sceneAt(4, 1);
      expect(a.id, isNot(b.id));
      expect(PuzzleCatalog.sceneAt(4, 9).id, a.id);
    });

    test('görseller dosyada', () {
      for (final n in [4, 6, 10]) {
        for (final s in PuzzleCatalog.scenesFor(n)) {
          expect(File(s.asset).existsSync(), isTrue, reason: s.asset);
        }
      }
    });

    test('aynı turdaki tüm sahneler benzersiz görsellere sahiptir', () {
      for (final n in [4, 6, 10]) {
        final scenes = PuzzleCatalog.scenesFor(n);
        final assets = scenes.map((s) => s.asset).toSet();
        expect(assets.length, scenes.length,
            reason: '$n parça için tüm görseller benzersiz olmalı');
      }
    });
  });

  group('PuzzleJigsaw', () {
    test('çıkıntı komşu parçanın yuvasına oturur', () {
      const board = Size(300, 300);
      final top = PuzzleJigsaw.piecePath(
        boardSize: board,
        row: 0,
        col: 0,
        rows: 3,
        cols: 1,
      );
      final mid = PuzzleJigsaw.piecePath(
        boardSize: board,
        row: 1,
        col: 0,
        rows: 3,
        cols: 1,
      );
      expect(top.contains(const Offset(150, 40)), isTrue);
      expect(top.contains(const Offset(150, -8)), isFalse);
      const knob = Offset(150, 112);
      expect(top.contains(knob), isTrue);
      expect(mid.contains(knob), isFalse);
      expect(mid.contains(const Offset(150, 150)), isTrue);
    });
  });

  group('puzzleSliceAlignment', () {
    test('sol dikey dilim sola hizalanır', () {
      const src = Rect.fromLTWH(0, 0, 1 / 3, 1);
      final a = puzzleSliceAlignment(src);
      expect(a.x, closeTo(-1, 0.01));
      expect(a.y, 0);
    });
  });
}
