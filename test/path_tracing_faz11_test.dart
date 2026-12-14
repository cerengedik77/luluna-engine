import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/core/path_tracing/glyph_paths.dart';
import 'package:luluna/core/path_tracing/path_tracing_engine.dart';
import 'package:luluna/features/tracing/domain/tracing_analyzer.dart';

void main() {
  group('PathTracingEngine', () {
    test('tam örtüşmede düşük sapma + completed', () {
      final target = [
        const Offset(0, 0),
        const Offset(50, 0),
        const Offset(100, 0),
      ];
      final engine = PathTracingEngine(targetPath: target, tolerance: 10);
      engine.onPanStart(const Offset(0, 0));
      engine.onPanUpdate(const Offset(50, 0));
      engine.onPanUpdate(const Offset(100, 0));
      final r = engine.evaluate();
      expect(r.deviationScore, lessThan(1));
      expect(r.completed, isTrue);
      expect(r.coverage, 1);
    });

    test('nearestDistance hedefe yakın / uzak ayrılır', () {
      final engine = PathTracingEngine(
        targetPath: const [Offset(0, 0), Offset(40, 0)],
        tolerance: 10,
      );
      expect(engine.nearestDistance(const Offset(0, 2)), lessThan(5));
      expect(engine.nearestDistance(const Offset(0, 80)), greaterThan(50));
    });

    test('parmak kalkınca önceki vuruş silinmez', () {
      final target = [
        const Offset(0, 50),
        const Offset(100, 50),
        const Offset(50, 0),
        const Offset(50, 100),
      ];
      final engine = PathTracingEngine(targetPath: target, tolerance: 12);
      engine.onPanStart(const Offset(0, 50));
      engine.onPanUpdate(const Offset(100, 50));
      engine.onPanStart(const Offset(50, 0));
      engine.onPanUpdate(const Offset(50, 100));
      expect(engine.strokes, hasLength(2));
      expect(engine.stroke, hasLength(4));
      final r = engine.evaluate();
      expect(r.completed, isTrue);
    });

    test('uzak stroke yüksek deviationScore', () {
      final target = [
        const Offset(0, 0),
        const Offset(100, 0),
      ];
      final engine = PathTracingEngine(targetPath: target, tolerance: 10);
      engine.onPanStart(const Offset(0, 80));
      engine.onPanUpdate(const Offset(100, 80));
      final r = engine.evaluate();
      expect(r.deviationScore, greaterThan(50));
      expect(r.completed, isFalse);
    });
  });

  group('GlyphPaths', () {
    test('A–Z ve 0–9 tanımlı', () {
      for (var i = 0; i < 26; i++) {
        final upper = String.fromCharCode(65 + i);
        final lower = String.fromCharCode(97 + i);
        expect(GlyphPaths.forChar(upper), isNotNull, reason: upper);
        expect(GlyphPaths.forChar(lower), isNotNull, reason: lower);
      }
      for (var d = 0; d <= 9; d++) {
        expect(GlyphPaths.forChar('$d'), isNotNull);
      }
    });

    test('rakam kılavuzu oval / eğri üretir', () {
      const size = Size(200, 280);
      final zero = GlyphPaths.pathForRoundedDigit('0', canvas: size);
      final samples = PathTracingEngine.samplePath(zero);
      expect(samples.length, greaterThan(40));
      expect(GlyphPaths.isDigit('7'), isTrue);
      expect(GlyphPaths.pathForRoundedDigit('8', canvas: size).computeMetrics(),
          isNotEmpty);
    });

    test('kelime path örneklenir', () {
      const size = Size(300, 120);
      final path = GlyphPaths.pathForWord('CEREN', size);
      final samples = PathTracingEngine.samplePath(path);
      expect(samples.length, greaterThan(20));
    });
  });

  group('TracingGuides', () {
    test('rakam şekil ve nokta dizileri tam', () {
      expect(TracingActivityKind.digit.practiceItems, hasLength(10));
      expect(TracingActivityKind.shape.practiceItems, contains('triangle'));
      expect(TracingActivityKind.connectDots.practiceItems, hasLength(10));
      expect(TracingActivityKind.straightLine.practiceItems, isNotEmpty);
    });

    test('şekil ve nokta path üretir', () {
      const size = Size(280, 280);
      for (final id in TracingActivityKind.shape.practiceItems!) {
        final samples = TracingGuides.sampleForKind(
          TracingActivityKind.shape,
          size,
          glyph: id,
        );
        expect(samples, isNotEmpty, reason: id);
      }
      for (final id in TracingActivityKind.connectDots.practiceItems!) {
        expect(TracingGuides.dotsFor(id, size), isNotEmpty, reason: id);
        expect(
          TracingGuides.sampleForKind(
            TracingActivityKind.connectDots,
            size,
            glyph: id,
          ),
          isNotEmpty,
          reason: id,
        );
      }
    });

    test('hub büyük-küçük harf ve serbest çizim göstermez', () {
      expect(
        TracingActivityKind.hub,
        isNot(contains(TracingActivityKind.uppercaseLetter)),
      );
      expect(
        TracingActivityKind.hub,
        isNot(contains(TracingActivityKind.lowercaseLetter)),
      );
      expect(
        TracingActivityKind.hub,
        isNot(contains(TracingActivityKind.freeDraw)),
      );
      expect(TracingActivityKind.hub, contains(TracingActivityKind.digit));
      expect(TracingActivityKind.hub, isNot(contains(TracingActivityKind.word)));
    });

    test('seviyeler path üretir', () {
      const size = Size(280, 280);
      for (final kind in TracingActivityKind.values) {
        if (kind == TracingActivityKind.freeDraw) continue;
        final samples = TracingGuides.sampleForKind(kind, size);
        expect(samples, isNotEmpty, reason: kind.name);
      }
    });
  });
}
