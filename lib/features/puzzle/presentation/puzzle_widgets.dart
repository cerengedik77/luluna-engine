import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/puzzle_jigsaw.dart';

/// Tek bir “görsel” — parçalara bölünür (programatik sahne; asset gerekmez).
class PuzzleScenePainter extends CustomPainter {
  PuzzleScenePainter({this.clip});

  /// Normalize clip (0–1). Null ise tüm sahne.
  final Rect? clip;

  @override
  void paint(Canvas canvas, Size size) {
    if (clip != null) {
      // Parça boyutuna göre tam sahneyi ölçekle; clip bölgesini parçaya sığdır (gerdirme yok).
      canvas.save();
      canvas.clipRect(Offset.zero & size);
      final full = Size(
        size.width / clip!.width,
        size.height / clip!.height,
      );
      canvas.translate(-clip!.left * full.width, -clip!.top * full.height);
      _paintScene(canvas, full);
      canvas.restore();
    } else {
      _paintScene(canvas, size);
    }
  }

  void _paintScene(Canvas canvas, Size size) {
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF90CAF9), Color(0xFFE3F2FD)],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, sky);

    final ground = Paint()..color = const Color(0xFF6B8F71);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.62, size.width, size.height * 0.38),
      ground,
    );

    final sun = Paint()..color = const Color(0xFFFFC857);
    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.18),
      size.shortestSide * 0.12,
      sun,
    );

    final house = Paint()..color = const Color(0xFF26408A);
    final houseRect = Rect.fromLTWH(
      size.width * 0.28,
      size.height * 0.38,
      size.width * 0.32,
      size.height * 0.28,
    );
    canvas.drawRect(houseRect, house);

    final roof = Path()
      ..moveTo(houseRect.left - 8, houseRect.top)
      ..lineTo(houseRect.center.dx, houseRect.top - size.height * 0.12)
      ..lineTo(houseRect.right + 8, houseRect.top)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF5B6FC4));

    final door = Paint()..color = const Color(0xFFA8C0F8);
    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(houseRect.center.dx, houseRect.bottom - 18),
        width: houseRect.width * 0.28,
        height: houseRect.height * 0.45,
      ),
      door,
    );

    final trunk = Paint()..color = const Color(0xFF5C4033);
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.12,
        size.height * 0.48,
        size.width * 0.06,
        size.height * 0.2,
      ),
      trunk,
    );
    final leaves = Paint()..color = const Color(0xFF2E7D4F);
    canvas.drawCircle(
      Offset(size.width * 0.15, size.height * 0.45),
      size.shortestSide * 0.1,
      leaves,
    );

    // Hafif ızgara ipucu (dikkat dağıtmaz).
    final guide = Paint()
      ..color = const Color(0x22000000)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      final x = size.width * i / 3;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), guide);
    }
  }

  @override
  bool shouldRepaint(covariant PuzzleScenePainter oldDelegate) =>
      oldDelegate.clip != clip;
}

/// Normalize [srcRect] (0–1) → [Align] hizası.
Alignment puzzleSliceAlignment(Rect src) {
  final x = src.width >= 1 ? 0.0 : (src.left / (1 - src.width)) * 2 - 1;
  final y = src.height >= 1 ? 0.0 : (src.top / (1 - src.height)) * 2 - 1;
  return Alignment(x, y);
}

/// Tek görselden kesilmiş, birbirine geçen parça.
class PuzzlePieceFace extends StatelessWidget {
  const PuzzlePieceFace({
    super.key,
    required this.row,
    required this.col,
    required this.rows,
    required this.cols,
    this.imageAsset,
  });

  final int row;
  final int col;
  final int rows;
  final int cols;
  final String? imageAsset;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, constraints.maxHeight);
        final aspect = PuzzleJigsaw.cellAspect(rows, cols);
        final path = PuzzleJigsaw.pieceWidgetPath(
          widgetSize: size,
          cellAspect: aspect,
          row: row,
          col: col,
          rows: rows,
          cols: cols,
        );
        final cell = PuzzleJigsaw.cellSizeForWidget(size, cellAspect: aspect);
        final pad = PuzzleJigsaw.padFor(cell);
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipPath(
              clipper: _PathClipper(path),
              child: Stack(
                children: [
                  Positioned(
                    left: pad - col * cell.width,
                    top: pad - row * cell.height,
                    width: cell.width * cols,
                    height: cell.height * rows,
                    child: imageAsset == null
                        ? CustomPaint(
                            painter: PuzzleScenePainter(),
                            size: Size(cell.width * cols, cell.height * rows),
                          )
                        : Image.asset(
                            imageAsset!,
                            fit: BoxFit.fill,
                            filterQuality: FilterQuality.medium,
                          ),
                  ),
                ],
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: _JigsawStrokePainter(path),
                size: size,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PathClipper extends CustomClipper<Path> {
  _PathClipper(this.path);

  final Path path;

  @override
  Path getClip(Size size) => path;

  @override
  bool shouldReclip(covariant _PathClipper oldDelegate) =>
      oldDelegate.path != path;
}

class _JigsawStrokePainter extends CustomPainter {
  _JigsawStrokePainter(this.path);

  final Path path;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white,
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF334155),
    );
  }

  @override
  bool shouldRepaint(covariant _JigsawStrokePainter oldDelegate) =>
      oldDelegate.path != path;
}

/// Tamamlanınca sade ölçek animasyonu.
class PuzzleCelebrateBanner extends StatefulWidget {
  const PuzzleCelebrateBanner({super.key, required this.child});

  final Widget child;

  @override
  State<PuzzleCelebrateBanner> createState() => _PuzzleCelebrateBannerState();
}

class _PuzzleCelebrateBannerState extends State<PuzzleCelebrateBanner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  )..forward();

  late final Animation<double> _scale = CurvedAnimation(
    parent: _c,
    curve: Curves.easeOutBack,
  );

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.85, end: 1).animate(_scale),
      child: FadeTransition(
        opacity: _scale,
        child: widget.child,
      ),
    );
  }
}

double puzzleSnapDistance(Offset a, Offset b) => (a - b).distance;

bool puzzleNearCenter({
  required Offset local,
  required Size cellSize,
  required Offset cellOrigin,
  double ratio = 0.45,
}) {
  final center = cellOrigin + Offset(cellSize.width / 2, cellSize.height / 2);
  final maxDist = math.sqrt(
        cellSize.width * cellSize.width + cellSize.height * cellSize.height,
      ) *
      ratio;
  return puzzleSnapDistance(local, center) <= maxDist;
}
