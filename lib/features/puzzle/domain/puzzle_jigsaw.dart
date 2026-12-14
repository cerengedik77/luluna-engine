import 'dart:math' as math;
import 'dart:ui';

/// Tek görseli birbirine geçen puzzle parçalarına böler.
/// Dış kenar düz, iç kenarda çıkıntı veya yuva vardır.
abstract final class PuzzleJigsaw {
  static const boardAspect = 4 / 3;

  /// Çıkıntı, kısa kenarın oranı. Parça kutusundaki boş pay da bu kadar.
  static const knob = 0.22;

  static double cellAspect(int rows, int cols) => boardAspect * rows / cols;

  static double padFor(Size cell) => math.min(cell.width, cell.height) * knob;

  static Size widgetSizeForCell(Size cell) {
    final pad = padFor(cell);
    return Size(cell.width + 2 * pad, cell.height + 2 * pad);
  }

  static Size cellSizeForWidget(Size widget, {required double cellAspect}) {
    if (cellAspect <= 1) {
      final cellW = widget.width / (1 + 2 * knob);
      return Size(cellW, cellW / cellAspect);
    }
    final cellH = widget.height / (1 + 2 * knob);
    return Size(cellH * cellAspect, cellH);
  }

  static bool tabRight(int row, int col) => (row * 2 + col) % 2 == 0;

  static bool tabDown(int row, int col) => (row + col * 2) % 2 == 0;

  /// Tahta koordinatında parça yolu.
  static Path piecePath({
    required Size boardSize,
    required int row,
    required int col,
    required int rows,
    required int cols,
  }) {
    final cellW = boardSize.width / cols;
    final cellH = boardSize.height / rows;
    final depth = math.min(cellW, cellH) * knob;
    final left = col * cellW;
    final top = row * cellH;
    final right = left + cellW;
    final bottom = top + cellH;
    final path = Path()..moveTo(left, top);
    _edge(
      path,
      Offset(left, top),
      Offset(right, top),
      row == 0 ? 0 : (tabDown(row - 1, col) ? -1 : 1),
      const Offset(0, -1),
      depth,
    );
    _edge(
      path,
      Offset(right, top),
      Offset(right, bottom),
      col == cols - 1 ? 0 : (tabRight(row, col) ? 1 : -1),
      const Offset(1, 0),
      depth,
    );
    _edge(
      path,
      Offset(right, bottom),
      Offset(left, bottom),
      row == rows - 1 ? 0 : (tabDown(row, col) ? 1 : -1),
      const Offset(0, 1),
      depth,
    );
    _edge(
      path,
      Offset(left, bottom),
      Offset(left, top),
      col == 0 ? 0 : (tabRight(row, col - 1) ? -1 : 1),
      const Offset(-1, 0),
      depth,
    );
    path.close();
    return path;
  }

  /// Parça kutusunun kendi koordinatı. Çıkıntı kutunun içinde kalır.
  static Path pieceWidgetPath({
    required Size widgetSize,
    required double cellAspect,
    required int row,
    required int col,
    required int rows,
    required int cols,
  }) {
    final cell = cellSizeForWidget(widgetSize, cellAspect: cellAspect);
    final pad = padFor(cell);
    final origin = Offset(col * cell.width - pad, row * cell.height - pad);
    return piecePath(
      boardSize: Size(cell.width * cols, cell.height * rows),
      row: row,
      col: col,
      rows: rows,
      cols: cols,
    ).shift(Offset(-origin.dx, -origin.dy));
  }

  static void _edge(
    Path path,
    Offset a,
    Offset b,
    int style,
    Offset axisNormal,
    double depth,
  ) {
    if (style == 0 || depth <= 0) {
      path.lineTo(b.dx, b.dy);
      return;
    }
    final delta = b - a;
    final len = delta.distance;
    if (len < 1) {
      path.lineTo(b.dx, b.dy);
      return;
    }
    final dir = delta / len;
    final n = Offset(axisNormal.dx * style, axisNormal.dy * style);
    final radius = depth * 0.55;
    final centerDist = depth * 0.32;
    final mid = len / 2;
    final center = a + dir * mid + n * centerDist;
    var halfChord = math.sqrt(
      math.max(0, radius * radius - centerDist * centerDist),
    );
    final maxChord = len * 0.42;
    if (halfChord > maxChord) halfChord = maxChord;
    final baseL = a + dir * (mid - halfChord);
    final baseR = a + dir * (mid + halfChord);
    final start = math.atan2(baseL.dy - center.dy, baseL.dx - center.dx);
    final end = math.atan2(baseR.dy - center.dy, baseR.dx - center.dx);
    final apex = math.atan2(n.dy, n.dx);
    var sweep = end - start;
    while (sweep <= -math.pi) {
      sweep += 2 * math.pi;
    }
    while (sweep > math.pi) {
      sweep -= 2 * math.pi;
    }
    if (!_sweepHits(start, sweep, apex)) {
      sweep += sweep >= 0 ? -2 * math.pi : 2 * math.pi;
    }
    path.lineTo(baseL.dx, baseL.dy);
    path.arcTo(
      Rect.fromCircle(center: center, radius: radius),
      start,
      sweep,
      false,
    );
    path.lineTo(b.dx, b.dy);
  }

  static bool _sweepHits(double start, double sweep, double target) {
    var rel = target - start;
    if (sweep >= 0) {
      while (rel < 0) {
        rel += 2 * math.pi;
      }
      while (rel >= 2 * math.pi) {
        rel -= 2 * math.pi;
      }
      return rel <= sweep + 0.02;
    }
    while (rel > 0) {
      rel -= 2 * math.pi;
    }
    while (rel <= -2 * math.pi) {
      rel += 2 * math.pi;
    }
    return rel >= sweep - 0.02;
  }
}
