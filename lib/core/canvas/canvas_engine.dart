import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Boyama kontrolü: iç doluluk ve şekle göre taşma oranı.
class ColoringReview {
  const ColoringReview({required this.coverage, required this.spill});

  final double coverage;
  final double spill;

  static const fillLimit = 0.75;
  static const spillLimit = 0.18;

  bool get filled => coverage >= fillLimit;
  bool get spillOk => spill <= spillLimit;
  bool get accepted => filled && spillOk;
}

class CanvasStroke {
  CanvasStroke({
    required List<Offset> points,
    required this.color,
    required this.width,
    this.isEraser = false,
  }) : points = List<Offset>.from(points);

  final List<Offset> points;
  final Color color;
  final double width;
  final bool isEraser;
}

class CanvasEngine {
  CanvasEngine({this.clipMask});

  Path? clipMask;
  final List<CanvasStroke> _strokes = [];
  final List<CanvasStroke> _redo = [];

  List<CanvasStroke> get strokes => List.unmodifiable(_strokes);

  void beginStroke({
    required Offset point,
    required Color color,
    required double width,
    bool erase = false,
  }) {
    _redo.clear();
    _strokes.add(
      CanvasStroke(
        points: [point],
        color: color,
        width: width,
        isEraser: erase,
      ),
    );
  }

  void appendPoint(Offset point) {
    if (_strokes.isEmpty) return;
    _strokes.last.points.add(point);
  }

  bool undo() {
    if (_strokes.isEmpty) return false;
    _redo.add(_strokes.removeLast());
    return true;
  }

  bool redo() {
    if (_redo.isEmpty) return false;
    _strokes.add(_redo.removeLast());
    return true;
  }

  void clear() {
    _strokes.clear();
    _redo.clear();
  }

  bool get canUndo => _strokes.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;

  /// İç doluluk ve kenar ötesi taşma. Az taşma [ColoringReview.spillLimit] altında kalır.
  ColoringReview reviewPaint(
    Path mask,
    Size size, {
    double edgeSlop = 28,
    double step = 12,
  }) {
    if (size.isEmpty) return const ColoringReview(coverage: 0, spill: 0);
    var inside = 0;
    var insidePainted = 0;
    var outsidePainted = 0;
    for (var y = step / 2; y < size.height; y += step) {
      for (var x = step / 2; x < size.width; x += step) {
        final p = Offset(x, y);
        final painted = _visiblePaintAt(p);
        if (mask.contains(p)) {
          inside++;
          if (painted) insidePainted++;
        } else if (painted && !_nearInside(mask, p, edgeSlop)) {
          outsidePainted++;
        }
      }
    }
    if (inside == 0) return const ColoringReview(coverage: 0, spill: 0);
    return ColoringReview(
      coverage: insidePainted / inside,
      spill: outsidePainted / inside,
    );
  }

  bool _nearInside(Path mask, Offset p, double slop) {
    final d = slop * 0.707;
    return mask.contains(p + Offset(slop, 0)) ||
        mask.contains(p + Offset(-slop, 0)) ||
        mask.contains(p + Offset(0, slop)) ||
        mask.contains(p + Offset(0, -slop)) ||
        mask.contains(p + Offset(d, d)) ||
        mask.contains(p + Offset(-d, d)) ||
        mask.contains(p + Offset(d, -d)) ||
        mask.contains(p + Offset(-d, -d));
  }

  bool _visiblePaintAt(Offset p) {
    for (var i = _strokes.length - 1; i >= 0; i--) {
      final s = _strokes[i];
      if (!_strokeCovers(s, p)) continue;
      return !s.isEraser;
    }
    return false;
  }

  bool _strokeCovers(CanvasStroke stroke, Offset p) {
    final reach = stroke.width / 2;
    final points = stroke.points;
    for (var i = 0; i < points.length; i++) {
      if ((points[i] - p).distance <= reach) return true;
      if (i == 0) continue;
      if (_distanceToSegment(p, points[i - 1], points[i]) <= reach) {
        return true;
      }
    }
    return false;
  }

  double _distanceToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 == 0) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2)
        .clamp(0.0, 1.0);
    final proj = Offset(a.dx + ab.dx * t, a.dy + ab.dy * t);
    return (p - proj).distance;
  }

  /// Stroke'ları çizer; [clip] ve [clipMask] varsa yalnızca mask içinde görünür.
  void paintTo(
    Canvas canvas,
    Size size, {
    Color background = Colors.white,
    bool clip = true,
  }) {
    canvas.saveLayer(Offset.zero & size, Paint());
    canvas.drawRect(Offset.zero & size, Paint()..color = background);

    if (clip && clipMask != null) {
      canvas.clipPath(clipMask!);
    }

    for (final s in _strokes) {
      if (s.points.isEmpty) continue;
      final paint = Paint()
        ..color = s.isEraser ? background : s.color
        ..strokeWidth = s.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;
      if (s.points.length == 1) {
        canvas.drawCircle(
          s.points.first,
          s.width / 2,
          paint..style = PaintingStyle.fill,
        );
        continue;
      }
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (final p in s.points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }
}

/// Sade palet — düşük bilişsel yük.
abstract final class CanvasPalette {
  static const colors = <Color>[
    Color(0xFFE53935),
    Color(0xFF1E88E5),
    Color(0xFF43A047),
    Color(0xFFFDD835),
    Color(0xFF8E24AA),
    Color(0xFF5B6FC4),
    Color(0xFFFFFFFF),
    Color(0xFF212121),
  ];

  static const brushWidths = <double>[18, 28, 40];

  /// Çocuklara uygun, zengin ve detaylı boyama figürleri.
  static const figureLabels = <String>[
    'Kelebek',
    'Balık',
    'Araba',
    'Tekne',
    'Roket',
    'Ev',
    'Tavşan',
    'Kedi',
    'Çiçek',
  ];

  /// Rota parametresi (`/student/coloring/:id`).
  static const figureIds = <String>[
    'kelebek',
    'balik',
    'araba',
    'tekne',
    'roket',
    'ev',
    'tavsan',
    'kedi',
    'cicek',
  ];

  static int indexForId(String id) {
    final i = figureIds.indexOf(id);
    if (i >= 0) return i;
    // Geriye uyumluluk: eski basit şekil id’leri
    return switch (id) {
      'daire' => 0,
      'ucgen' => 1,
      'kare' => 2,
      'dikdortgen' => 3,
      'yildiz' => 4,
      'kalp' => 6,
      _ => 0,
    };
  }

  static IconData iconFor(int index) {
    return switch (index % figureLabels.length) {
      0 => Icons.emoji_nature,
      1 => Icons.set_meal,
      2 => Icons.directions_car,
      3 => Icons.sailing,
      4 => Icons.rocket_launch,
      5 => Icons.home,
      6 => Icons.cruelty_free,
      7 => Icons.pets,
      _ => Icons.local_florist,
    };
  }

  /// Boyama alanı — kapalı path, clip mask.
  static Path outlineFor(int index, Size size) {
    final i = index % figureLabels.length;
    final c = Offset(size.width / 2, size.height / 2);
    final base = math.min(size.width, size.height);
    final r = base * 0.32;
    return switch (i) {
      0 => _butterfly(c, r),
      1 => _fish(c, r),
      2 => _car(c, r),
      3 => _sailboat(c, r),
      4 => _rocket(c, r),
      5 => _house(c, r),
      6 => _bunny(c, r),
      7 => _cat(c, r),
      _ => _flower(c, r),
    };
  }

  /// AI/mock outline — basit ev + güneş path (clip mask kaynağı).
  static Path sampleClipMask(Size size) {
    final house = Path()
      ..moveTo(size.width * 0.25, size.height * 0.55)
      ..lineTo(size.width * 0.25, size.height * 0.75)
      ..lineTo(size.width * 0.75, size.height * 0.75)
      ..lineTo(size.width * 0.75, size.height * 0.55)
      ..lineTo(size.width * 0.5, size.height * 0.35)
      ..close();
    final sun = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width * 0.7, size.height * 0.25),
          radius: size.shortestSide * 0.08,
        ),
      );
    return Path()
      ..addPath(house, Offset.zero)
      ..addPath(sun, Offset.zero);
  }

  /// Kelebek — gövde + baş + 4 kanat.
  static Path _butterfly(Offset c, double r) {
    final body = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.05),
          width: r * 0.22,
          height: r * 1.25,
        ),
      );
    final head = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(c.dx, c.dy - r * 0.65),
          radius: r * 0.16,
        ),
      );
    final leftTopWing = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx - r * 0.48, c.dy - r * 0.32),
          width: r * 0.88,
          height: r * 0.85,
        ),
      );
    final rightTopWing = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx + r * 0.48, c.dy - r * 0.32),
          width: r * 0.88,
          height: r * 0.85,
        ),
      );
    final leftBottomWing = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx - r * 0.40, c.dy + r * 0.38),
          width: r * 0.72,
          height: r * 0.70,
        ),
      );
    final rightBottomWing = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx + r * 0.40, c.dy + r * 0.38),
          width: r * 0.72,
          height: r * 0.70,
        ),
      );
    var path = Path.combine(PathOperation.union, body, head);
    path = Path.combine(PathOperation.union, path, leftTopWing);
    path = Path.combine(PathOperation.union, path, rightTopWing);
    path = Path.combine(PathOperation.union, path, leftBottomWing);
    path = Path.combine(PathOperation.union, path, rightBottomWing);
    return path;
  }

  /// Balık — gövde + kuyruk + yüzgeçler.
  static Path _fish(Offset c, double r) {
    final body = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx - r * 0.15, c.dy),
          width: r * 1.55,
          height: r * 1.05,
        ),
      );
    final tail = Path()
      ..moveTo(c.dx + r * 0.35, c.dy)
      ..lineTo(c.dx + r * 1.15, c.dy - r * 0.65)
      ..quadraticBezierTo(
        c.dx + r * 0.85,
        c.dy,
        c.dx + r * 1.15,
        c.dy + r * 0.65,
      )
      ..close();
    final dorsalFin = Path()
      ..moveTo(c.dx - r * 0.40, c.dy - r * 0.45)
      ..lineTo(c.dx - r * 0.10, c.dy - r * 0.85)
      ..lineTo(c.dx + r * 0.25, c.dy - r * 0.40)
      ..close();
    final ventralFin = Path()
      ..moveTo(c.dx - r * 0.25, c.dy + r * 0.45)
      ..lineTo(c.dx - r * 0.05, c.dy + r * 0.75)
      ..lineTo(c.dx + r * 0.15, c.dy + r * 0.40)
      ..close();
    var path = Path.combine(PathOperation.union, body, tail);
    path = Path.combine(PathOperation.union, path, dorsalFin);
    path = Path.combine(PathOperation.union, path, ventralFin);
    return path;
  }

  /// Araba — kabin + gövde + tekerlekler.
  static Path _car(Offset c, double r) {
    final cabin = Path()
      ..moveTo(c.dx - r * 0.60, c.dy - r * 0.08)
      ..lineTo(c.dx - r * 0.35, c.dy - r * 0.65)
      ..lineTo(c.dx + r * 0.40, c.dy - r * 0.65)
      ..lineTo(c.dx + r * 0.70, c.dy - r * 0.08)
      ..close();
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + r * 0.15),
            width: r * 2.3,
            height: r * 0.65,
          ),
          Radius.circular(r * 0.20),
        ),
      );
    final wheelLeft = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(c.dx - r * 0.65, c.dy + r * 0.48),
          radius: r * 0.32,
        ),
      );
    final wheelRight = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(c.dx + r * 0.65, c.dy + r * 0.48),
          radius: r * 0.32,
        ),
      );
    var path = Path.combine(PathOperation.union, cabin, body);
    path = Path.combine(PathOperation.union, path, wheelLeft);
    path = Path.combine(PathOperation.union, path, wheelRight);
    return path;
  }

  /// Tekne / Yelkenli — gövde + ana yelken + ön yelken + direk.
  static Path _sailboat(Offset c, double r) {
    final hull = Path()
      ..moveTo(c.dx - r * 1.15, c.dy + r * 0.25)
      ..lineTo(c.dx + r * 1.15, c.dy + r * 0.25)
      ..lineTo(c.dx + r * 0.80, c.dy + r * 0.75)
      ..lineTo(c.dx - r * 0.80, c.dy + r * 0.75)
      ..close();
    final mainsail = Path()
      ..moveTo(c.dx + r * 0.05, c.dy + r * 0.18)
      ..lineTo(c.dx + r * 0.05, c.dy - r * 0.95)
      ..lineTo(c.dx + r * 0.85, c.dy + r * 0.18)
      ..close();
    final jib = Path()
      ..moveTo(c.dx - r * 0.05, c.dy + r * 0.18)
      ..lineTo(c.dx - r * 0.05, c.dy - r * 0.75)
      ..lineTo(c.dx - r * 0.75, c.dy + r * 0.18)
      ..close();
    final mast = Path()
      ..addRect(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy - r * 0.35),
          width: r * 0.14,
          height: r * 1.25,
        ),
      );
    var path = Path.combine(PathOperation.union, hull, mainsail);
    path = Path.combine(PathOperation.union, path, jib);
    path = Path.combine(PathOperation.union, path, mast);
    return path;
  }

  /// Roket — sivri burun + gövde + yan kanatlar + alev.
  static Path _rocket(Offset c, double r) {
    final body = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy - r * 0.05),
            width: r * 0.72,
            height: r * 1.20,
          ),
          Radius.circular(r * 0.36),
        ),
      );
    final nose = Path()
      ..moveTo(c.dx - r * 0.36, c.dy - r * 0.50)
      ..lineTo(c.dx, c.dy - r * 1.15)
      ..lineTo(c.dx + r * 0.36, c.dy - r * 0.50)
      ..close();
    final finLeft = Path()
      ..moveTo(c.dx - r * 0.36, c.dy + r * 0.15)
      ..lineTo(c.dx - r * 0.85, c.dy + r * 0.65)
      ..lineTo(c.dx - r * 0.36, c.dy + r * 0.55)
      ..close();
    final finRight = Path()
      ..moveTo(c.dx + r * 0.36, c.dy + r * 0.15)
      ..lineTo(c.dx + r * 0.85, c.dy + r * 0.65)
      ..lineTo(c.dx + r * 0.36, c.dy + r * 0.55)
      ..close();
    final flame = Path()
      ..moveTo(c.dx - r * 0.24, c.dy + r * 0.55)
      ..lineTo(c.dx, c.dy + r * 0.95)
      ..lineTo(c.dx + r * 0.24, c.dy + r * 0.55)
      ..close();
    var path = Path.combine(PathOperation.union, body, nose);
    path = Path.combine(PathOperation.union, path, finLeft);
    path = Path.combine(PathOperation.union, path, finRight);
    path = Path.combine(PathOperation.union, path, flame);
    return path;
  }

  /// Ev silüeti — gövde + çatı + baca.
  static Path _house(Offset c, double r) {
    final w = r * 1.8;
    final wallH = r * 1.1;
    final left = c.dx - w / 2;
    final right = c.dx + w / 2;
    final wallTop = c.dy - wallH * 0.10;
    final bottom = wallTop + wallH;
    final peak = wallTop - r * 0.65;
    final chimL = c.dx + r * 0.28;
    final chimR = c.dx + r * 0.52;
    final chimTop = peak - r * 0.28;
    final roofSlope = (wallTop - peak) / (right - c.dx);
    final chimBaseL = peak + roofSlope * (chimL - c.dx);
    final chimBaseR = peak + roofSlope * (chimR - c.dx);

    return Path()
      ..moveTo(left, wallTop)
      ..lineTo(c.dx, peak)
      ..lineTo(chimL, chimBaseL)
      ..lineTo(chimL, chimTop)
      ..lineTo(chimR, chimTop)
      ..lineTo(chimR, chimBaseR)
      ..lineTo(right, wallTop)
      ..lineTo(right, bottom)
      ..lineTo(left, bottom)
      ..close();
  }

  /// Tavşan — baş + uzun kulaklar + gövde + kuyruk.
  static Path _bunny(Offset c, double r) {
    final body = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.40),
          width: r * 1.25,
          height: r * 1.05,
        ),
      );
    final head = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(c.dx, c.dy - r * 0.15),
          radius: r * 0.52,
        ),
      );
    final earL = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx - r * 0.24, c.dy - r * 0.78),
          width: r * 0.32,
          height: r * 0.88,
        ),
      );
    final earR = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx + r * 0.24, c.dy - r * 0.78),
          width: r * 0.32,
          height: r * 0.88,
        ),
      );
    final tail = Path()
      ..addOval(
        Rect.fromCircle(
          center: Offset(c.dx + r * 0.65, c.dy + r * 0.55),
          radius: r * 0.22,
        ),
      );
    var path = Path.combine(PathOperation.union, body, head);
    path = Path.combine(PathOperation.union, path, earL);
    path = Path.combine(PathOperation.union, path, earR);
    path = Path.combine(PathOperation.union, path, tail);
    return path;
  }

  /// Önden oturan kedi — sivri kulaklar + yuvarlak kafa/gövde + kuyruk.
  static Path _cat(Offset c, double r) {
    final headC = Offset(c.dx, c.dy - r * 0.2);
    final headR = r * 0.58;
    final body = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + r * 0.55),
          width: r * 1.55,
          height: r * 1.25,
        ),
      );
    final head = Path()..addOval(Rect.fromCircle(center: headC, radius: headR));
    final earL = Path()
      ..moveTo(headC.dx - headR * 0.95, headC.dy - headR * 0.1)
      ..lineTo(headC.dx - headR * 0.55, headC.dy - headR * 1.4)
      ..lineTo(headC.dx - headR * 0.08, headC.dy - headR * 0.55)
      ..close();
    final earR = Path()
      ..moveTo(headC.dx + headR * 0.08, headC.dy - headR * 0.55)
      ..lineTo(headC.dx + headR * 0.55, headC.dy - headR * 1.4)
      ..lineTo(headC.dx + headR * 0.95, headC.dy - headR * 0.1)
      ..close();
    final tail = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx + r * 0.95, c.dy + r * 0.15),
          width: r * 0.55,
          height: r * 0.95,
        ),
      );

    var path = Path.combine(PathOperation.union, body, head);
    path = Path.combine(PathOperation.union, path, earL);
    path = Path.combine(PathOperation.union, path, earR);
    path = Path.combine(PathOperation.union, path, tail);
    return path;
  }

  /// 6 yapraklı taç çiçek + gövde + yapraklar.
  static Path _flower(Offset c, double r) {
    final bloomC = Offset(c.dx, c.dy - r * 0.22);
    final bloom = Path();
    const steps = 90;
    for (var i = 0; i <= steps; i++) {
      final t = -math.pi / 2 + (2 * math.pi * i / steps);
      final wave = (math.cos(6 * t) + 1) * 0.5;
      final rad = r * 0.65 * (0.45 + 0.55 * math.pow(wave, 0.6));
      final o = Offset(
        bloomC.dx + math.cos(t) * rad,
        bloomC.dy + math.sin(t) * rad,
      );
      if (i == 0) {
        bloom.moveTo(o.dx, o.dy);
      } else {
        bloom.lineTo(o.dx, o.dy);
      }
    }
    bloom.close();

    final stem = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(c.dx, c.dy + r * 0.45),
            width: r * 0.16,
            height: r * 0.85,
          ),
          Radius.circular(r * 0.08),
        ),
      );
    final leafL = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx - r * 0.35, c.dy + r * 0.45),
          width: r * 0.55,
          height: r * 0.26,
        ),
      );
    final leafR = Path()
      ..addOval(
        Rect.fromCenter(
          center: Offset(c.dx + r * 0.35, c.dy + r * 0.55),
          width: r * 0.55,
          height: r * 0.26,
        ),
      );

    var path = Path.combine(PathOperation.union, bloom, stem);
    path = Path.combine(PathOperation.union, path, leafL);
    path = Path.combine(PathOperation.union, path, leafR);
    return path;
  }
}
