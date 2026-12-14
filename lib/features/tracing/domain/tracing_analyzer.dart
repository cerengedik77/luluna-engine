import 'dart:math' as math;
import 'dart:ui';

import '../../../core/path_tracing/glyph_paths.dart';
import '../../../core/path_tracing/path_tracing_engine.dart';

/// Seviye: düz → dalgalı → şekil → rakam → nokta.
enum TracingActivityKind {
  straightLine('Düz Çizgi'),
  wavyLine('Dalgalı Çizgi'),
  shape('Temel Şekil'),
  digit('Rakam'),
  uppercaseLetter('Büyük Harf'),
  lowercaseLetter('Küçük Harf'),
  word('Kelime'),
  freeDraw('Serbest Çizim'),
  connectDots('Nokta Birleştirme');

  const TracingActivityKind(this.label);
  final String label;

  /// Öğrenci hub / ödev — büyük-küçük harf ve serbest çizim yok.
  static const hub = <TracingActivityKind>[
    straightLine,
    wavyLine,
    shape,
    digit,
    connectDots,
  ];

  /// Kontrol sonrası “Devam” için alıştırma dizisi.
  List<String>? get practiceItems => switch (this) {
        straightLine => const ['horizontal', 'vertical', 'diagDown', 'diagUp'],
        wavyLine => const ['wave1', 'wave2', 'wave3', 'double'],
        shape => const [
            'circle',
            'triangle',
            'square',
            'rectangle',
            'diamond',
            'oval',
            'star',
            'pentagon',
            'hexagon',
            'plus',
          ],
        digit => const ['0', '1', '2', '3', '4', '5', '6', '7', '8', '9'],
        uppercaseLetter => const ['A', 'E', 'I', 'L', 'M', 'O', 'T', 'U'],
        lowercaseLetter => const ['a', 'c', 'e', 'i', 'l', 'o', 'u'],
        word => const ['ALI', 'ELA', 'ATA'],
        connectDots => const [
            'zigzag',
            'house',
            'stairs',
            'mountain',
            'diamond',
            'wave',
            'letterL',
            'letterN',
            'arch',
            'star',
          ],
        _ => null,
      };

  String itemLabel(String id) => switch (this) {
        digit || uppercaseLetter || lowercaseLetter || word => id,
        straightLine => switch (id) {
            'vertical' => 'Dikey',
            'diagDown' => 'Çapraz',
            'diagUp' => 'Çapraz',
            _ => 'Yatay',
          },
        wavyLine => switch (id) {
            'wave2' => 'Dalga 2',
            'wave3' => 'Dalga 3',
            'double' => 'Çift Dalga',
            _ => 'Dalga 1',
          },
        shape => switch (id) {
            'triangle' => 'Üçgen',
            'square' => 'Kare',
            'rectangle' => 'Dikdörtgen',
            'diamond' => 'Eşkenar Dörtgen',
            'oval' => 'Oval',
            'star' => 'Yıldız',
            'pentagon' => 'Beşgen',
            'hexagon' => 'Altıgen',
            'plus' => 'Artı',
            _ => 'Daire',
          },
        connectDots => switch (id) {
            'house' => 'Ev',
            'stairs' => 'Merdiven',
            'mountain' => 'Dağ',
            'diamond' => 'Elmas',
            'wave' => 'Dalga',
            'letterL' => 'L',
            'letterN' => 'N',
            'arch' => 'Kemer',
            'star' => 'Yıldız',
            _ => 'Zigzag',
          },
        _ => id,
      };

  /// Geriye uyum: eski route adları.
  static TracingActivityKind fromRoute(String name) {
    return values.asNameMap()[name] ??
        switch (name) {
          'lineFollow' => straightLine,
          'letter' => uppercaseLetter,
          'pattern' => wavyLine,
          _ => straightLine,
        };
  }
}

/// Hedef path üretici — glyph seti + geometrik kılavuzlar.
abstract final class TracingGuides {
  static Path forKind(
    TracingActivityKind kind,
    Size size, {
    String? glyph,
    String word = 'ALI',
  }) {
    final item = glyph ?? kind.practiceItems?.first;
    return switch (kind) {
      TracingActivityKind.straightLine => _straight(item ?? 'horizontal', size),
      TracingActivityKind.wavyLine => _wavy(item ?? 'wave1', size),
      TracingActivityKind.shape => _shape(item ?? 'circle', size),
      TracingActivityKind.digit => _centeredGlyph(item ?? '0', size),
      TracingActivityKind.uppercaseLetter =>
        _centeredGlyph((item ?? 'A').toUpperCase(), size),
      TracingActivityKind.lowercaseLetter =>
        _centeredGlyph((item ?? 'a').toLowerCase(), size),
      TracingActivityKind.word => _centeredWord(word, size),
      TracingActivityKind.freeDraw => Path(),
      TracingActivityKind.connectDots =>
        _pathFromPoints(_dotPoints(item ?? 'zigzag', size)),
    };
  }

  static List<Offset> dotsFor(String id, Size size) => _dotPoints(id, size);

  static List<Offset> sampleForKind(
    TracingActivityKind kind,
    Size size, {
    String? glyph,
    String word = 'ALI',
  }) {
    final path = forKind(kind, size, glyph: glyph, word: word);
    if (path.computeMetrics().isEmpty) return const [];
    return PathTracingEngine.samplePath(path);
  }

  static Path _centeredGlyph(String ch, Size canvas, {double scale = 0.78}) {
    final cell = Size(canvas.width * scale, canvas.height * scale);
    final origin = Offset(
      (canvas.width - cell.width) / 2,
      (canvas.height - cell.height) / 2,
    );
    if (GlyphPaths.isDigit(ch)) {
      return GlyphPaths.pathForRoundedDigit(
        ch,
        canvas: canvas,
        origin: origin,
        cell: cell,
      );
    }
    final strokes = GlyphPaths.forChar(ch);
    if (strokes == null) return Path();
    return PathTracingEngine.pathFromNormalized(
      strokes,
      canvas,
      origin: origin,
      cell: cell,
    );
  }

  static Path _centeredWord(String word, Size canvas, {double scale = 0.88}) {
    final cell = Size(canvas.width * scale, canvas.height * scale * 0.7);
    final origin = Offset(
      (canvas.width - cell.width) / 2,
      (canvas.height - cell.height) / 2,
    );
    final inner = GlyphPaths.pathForWord(word, cell);
    return Path()..addPath(inner, origin);
  }

  static Path _straight(String id, Size size) {
    final w = size.width;
    final h = size.height;
    return switch (id) {
      'vertical' => Path()
        ..moveTo(w * 0.5, h * 0.12)
        ..lineTo(w * 0.5, h * 0.88),
      'diagDown' => Path()
        ..moveTo(w * 0.16, h * 0.16)
        ..lineTo(w * 0.84, h * 0.84),
      'diagUp' => Path()
        ..moveTo(w * 0.16, h * 0.84)
        ..lineTo(w * 0.84, h * 0.16),
      _ => Path()
        ..moveTo(w * 0.12, h * 0.5)
        ..lineTo(w * 0.88, h * 0.5),
    };
  }

  static Path _wavy(String id, Size size) {
    final w = size.width;
    final h = size.height;
    return switch (id) {
      'wave2' => Path()
        ..moveTo(w * 0.1, h * 0.62)
        ..quadraticBezierTo(w * 0.3, h * 0.18, w * 0.5, h * 0.62)
        ..quadraticBezierTo(w * 0.7, h * 0.92, w * 0.9, h * 0.38),
      'wave3' => Path()
        ..moveTo(w * 0.12, h * 0.72)
        ..quadraticBezierTo(w * 0.28, h * 0.22, w * 0.44, h * 0.55)
        ..quadraticBezierTo(w * 0.6, h * 0.82, w * 0.76, h * 0.32)
        ..quadraticBezierTo(w * 0.88, h * 0.12, w * 0.92, h * 0.28),
      'double' => Path()
        ..moveTo(w * 0.1, h * 0.38)
        ..quadraticBezierTo(w * 0.35, h * 0.12, w * 0.55, h * 0.38)
        ..quadraticBezierTo(w * 0.75, h * 0.62, w * 0.9, h * 0.38)
        ..moveTo(w * 0.1, h * 0.62)
        ..quadraticBezierTo(w * 0.35, h * 0.88, w * 0.55, h * 0.62)
        ..quadraticBezierTo(w * 0.75, h * 0.38, w * 0.9, h * 0.62),
      _ => Path()
        ..moveTo(w * 0.1, h * 0.5)
        ..quadraticBezierTo(w * 0.25, h * 0.25, w * 0.4, h * 0.5)
        ..quadraticBezierTo(w * 0.55, h * 0.75, w * 0.7, h * 0.5)
        ..quadraticBezierTo(w * 0.85, h * 0.25, w * 0.9, h * 0.5),
    };
  }

  static Path _shape(String id, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * 0.32;
    return switch (id) {
      'triangle' => _regularPoly(c, 3, r, start: -math.pi / 2),
      'square' => Path()
        ..addRect(Rect.fromCenter(center: c, width: r * 1.7, height: r * 1.7)),
      'rectangle' => Path()
        ..addRect(Rect.fromCenter(center: c, width: r * 2.1, height: r * 1.2)),
      'diamond' => _regularPoly(c, 4, r, start: 0),
      'oval' => Path()
        ..addOval(Rect.fromCenter(center: c, width: r * 2.1, height: r * 1.4)),
      'star' => _star(c, r),
      'pentagon' => _regularPoly(c, 5, r, start: -math.pi / 2),
      'hexagon' => _regularPoly(c, 6, r, start: 0),
      'plus' => Path()
        ..moveTo(c.dx - r, c.dy)
        ..lineTo(c.dx + r, c.dy)
        ..moveTo(c.dx, c.dy - r)
        ..lineTo(c.dx, c.dy + r),
      _ => Path()
        ..addOval(Rect.fromCenter(center: c, width: r * 2, height: r * 2)),
    };
  }

  static Path _regularPoly(
    Offset center,
    int n,
    double radius, {
    double start = 0,
  }) {
    final p = Path();
    for (var i = 0; i < n; i++) {
      final a = start + (2 * math.pi * i / n);
      final o = Offset(
        center.dx + radius * math.cos(a),
        center.dy + radius * math.sin(a),
      );
      if (i == 0) {
        p.moveTo(o.dx, o.dy);
      } else {
        p.lineTo(o.dx, o.dy);
      }
    }
    p.close();
    return p;
  }

  static Path _star(Offset center, double radius) {
    const n = 5;
    final inner = radius * 0.42;
    final p = Path();
    for (var i = 0; i < n * 2; i++) {
      final rad = i.isEven ? radius : inner;
      final a = -math.pi / 2 + math.pi * i / n;
      final o = Offset(
        center.dx + rad * math.cos(a),
        center.dy + rad * math.sin(a),
      );
      if (i == 0) {
        p.moveTo(o.dx, o.dy);
      } else {
        p.lineTo(o.dx, o.dy);
      }
    }
    p.close();
    return p;
  }

  static List<Offset> _dotPoints(String id, Size size) {
    List<Offset> at(List<(double, double)> pts) => [
          for (final p in pts) Offset(size.width * p.$1, size.height * p.$2),
        ];
    return switch (id) {
      'house' => at([
          (0.25, 0.78),
          (0.25, 0.42),
          (0.5, 0.2),
          (0.75, 0.42),
          (0.75, 0.78),
          (0.25, 0.78),
        ]),
      'stairs' => at([
          (0.18, 0.78),
          (0.18, 0.58),
          (0.38, 0.58),
          (0.38, 0.42),
          (0.58, 0.42),
          (0.58, 0.26),
          (0.82, 0.26),
        ]),
      'mountain' => at([
          (0.12, 0.78),
          (0.32, 0.36),
          (0.5, 0.62),
          (0.68, 0.28),
          (0.88, 0.78),
        ]),
      'diamond' => at([
          (0.5, 0.2),
          (0.78, 0.5),
          (0.5, 0.8),
          (0.22, 0.5),
          (0.5, 0.2),
        ]),
      'wave' => at([
          (0.12, 0.52),
          (0.28, 0.28),
          (0.44, 0.52),
          (0.6, 0.74),
          (0.76, 0.48),
          (0.88, 0.3),
        ]),
      'letterL' => at([(0.28, 0.2), (0.28, 0.8), (0.74, 0.8)]),
      'letterN' => at([
          (0.24, 0.8),
          (0.24, 0.22),
          (0.76, 0.8),
          (0.76, 0.22),
        ]),
      'arch' => at([
          (0.2, 0.78),
          (0.2, 0.42),
          (0.35, 0.22),
          (0.5, 0.18),
          (0.65, 0.22),
          (0.8, 0.42),
          (0.8, 0.78),
        ]),
      'star' => at([
          (0.5, 0.18),
          (0.62, 0.42),
          (0.86, 0.42),
          (0.68, 0.6),
          (0.74, 0.84),
          (0.5, 0.7),
          (0.26, 0.84),
          (0.32, 0.6),
          (0.14, 0.42),
          (0.38, 0.42),
          (0.5, 0.18),
        ]),
      _ => at([(0.2, 0.7), (0.4, 0.3), (0.6, 0.7), (0.8, 0.3)]),
    };
  }

  static Path _pathFromPoints(List<Offset> pts) {
    if (pts.isEmpty) return Path();
    final p = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final o in pts.skip(1)) {
      p.lineTo(o.dx, o.dy);
    }
    return p;
  }
}

/// Eski analyzer — [PathTracingEngine] üzerine ince sarmalayıcı.
@Deprecated('Use PathTracingEngine')
class TracingPathAnalyzer {
  const TracingPathAnalyzer({this.tolerance = 28});

  final double tolerance;

  PathTracingResult analyze({
    required List<Offset> guide,
    required List<Offset> stroke,
  }) {
    final engine = PathTracingEngine(
      targetPath: guide,
      tolerance: tolerance,
    );
    for (var i = 0; i < stroke.length; i++) {
      if (i == 0) {
        engine.onPanStart(stroke[i]);
      } else {
        engine.onPanUpdate(stroke[i]);
      }
    }
    return engine.evaluate();
  }

  static List<Offset> sampleGuide(Path path, {double step = 6}) =>
      PathTracingEngine.samplePath(path, step: step);
}

typedef TracingResult = PathTracingResult;
