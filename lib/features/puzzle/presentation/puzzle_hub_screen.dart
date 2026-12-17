import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_success_celebrate.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../placement/presentation/tier_gate.dart';
import '../data/puzzle_catalog.dart';
import '../domain/puzzle_board.dart';
import '../domain/puzzle_jigsaw.dart';
import 'puzzle_widgets.dart';
import '../../../data/models/family_linking.dart';

class PuzzleHubScreen extends ConsumerWidget {
  const PuzzleHubScreen({super.key});

  /// 4 ve 6 parça.
  static const options = <(int pieces, String label)>[
    (4, '4 Parça'),
    (6, '6 Parça'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final open = openTierFor(ref, SkillKeys.puzzle).index;
    return EducationHubPage(
      title: 'Yapboz',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${options.length} Kategori',
          headline: 'Kaç parçalık olsun?',
          subtitle: 'Parçaları tutup yerine bırak, resmi tamamla.',
        ),
        for (var i = 0; i < options.length; i++) ...[
          Builder(builder: (context) {
            final locked =
                PuzzleBoard.tierForPieceCount(options[i].$1).index > open;
            return EducationCategoryRow(
              title: options[i].$2,
              icon: locked
                  ? Icons.lock_outline_rounded
                  : Icons.extension_outlined,
              accent: EducationAccent.at(i),
              chipLabel: locked ? 'Kilitli' : null,
              onTap: locked
                  ? () => showLockedTierMessage(context)
                  : () => context.push('/student/puzzle/${options[i].$1}'),
            );
          }),
          if (i != options.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class PuzzlePlayScreen extends ConsumerStatefulWidget {
  const PuzzlePlayScreen({super.key, required this.pieceCount});

  final int pieceCount;

  @override
  ConsumerState<PuzzlePlayScreen> createState() => _PuzzlePlayScreenState();
}

class _PuzzlePlayScreenState extends ConsumerState<PuzzlePlayScreen> {
  late PuzzleBoard _board;
  late PuzzleScene _scene;
  var _sceneIndex = -1;
  final _rng = Random();
  final Set<String> _seenSceneAssets = <String>{};
  int? _dragging;
  var _celebrate = false;
  var _wrongHint = false;
  var _recorded = false;
  late DateTime _startedAt;
  Size _feedbackSize = const Size(80, 80);
  final _boardKey = GlobalKey();

  /// Basınca parça bu kadar büyür; parmak aynı noktada kalır.
  static const _pressScale = 1.75;

  Offset _pressAnchor(
    Draggable<Object> _,
    BuildContext context,
    Offset position,
  ) {
    final box = context.findRenderObject()! as RenderBox;
    return box.globalToLocal(position) * _pressScale;
  }

  Size _grown(Size size) =>
      Size(size.width * _pressScale, size.height * _pressScale);

  @override
  void initState() {
    super.initState();
    _loadBoard();
  }

  void _loadBoard({bool nextScene = false}) {
    final all = PuzzleCatalog.scenesFor(widget.pieceCount);
    if (all.isEmpty) return;

    // Aynı tur içerisinde daha önce gösterilmiş görselleri ele
    var available = <int>[];
    for (var i = 0; i < all.length; i++) {
      if (!_seenSceneAssets.contains(all[i].asset)) {
        available.add(i);
      }
    }

    // Turdaki tüm görseller tamamlandıysa havuzu sıfırla (hemen bir öncekini tekrar etmeyecek şekilde)
    if (available.isEmpty) {
      _seenSceneAssets.clear();
      available = [
        for (var i = 0; i < all.length; i++)
          if (all.length <= 1 || i != _sceneIndex) i,
      ];
    }

    final next = available[_rng.nextInt(available.length)];
    _sceneIndex = next;
    _scene = all[_sceneIndex];
    _seenSceneAssets.add(_scene.asset);
    _board = PuzzleBoard.forPieceCount(widget.pieceCount);
    _celebrate = false;
    _wrongHint = false;
    _recorded = false;
    _dragging = null;
    _startedAt = DateTime.now();
  }

  Future<void> _onDrop(int pieceId, Offset local, Size boardSize) async {
    final slot = _board.nearestSlot(local, boardSize);
    setState(() {
      _dragging = null;
      _wrongHint = false;
      if (slot == null) {
        _board.returnToTray(pieceId);
        return;
      }
      final result = _board.placeCorrectOnly(pieceId, slot);
      if (result == PuzzlePlaceResult.snapped) {
        if (_board.isComplete) {
          _celebrate = true;
        }
      } else {
        _board.returnToTray(pieceId);
        _wrongHint = true;
      }
    });
    if (_wrongHint) {
      await _recordCompletion(correct: false, answer: 'piece_$pieceId');
      return;
    }
    if (_celebrate && !_recorded) {
      _recorded = true;
      await _recordCompletion(correct: true);
    }
  }

  Future<void> _recordCompletion({
    required bool correct,
    String answer = 'complete',
  }) async {
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    final attempt = ActivityAttempt(
      id: 'puzzle_${now.millisecondsSinceEpoch}',
      studentId: studentId,
      skill: SkillArea.puzzle.name,
      category: 'puzzle',
      difficulty: PuzzleBoard.tierForPieceCount(widget.pieceCount).name,
      questionId: _scene.id,
      givenAnswer: answer,
      correct: correct,
      attemptedAt: now,
      durationMs: now.difference(_startedAt).inMilliseconds,
    );
    await ref.read(activityAttemptRepositoryProvider).append(attempt);
    if (correct) {
      ref.read(skillLevelRefreshProvider.notifier).bump();
    }
  }

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: '${widget.pieceCount} Parça',
      leadingIcon: Icons.close,
      leadingTooltip: 'Çık',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/puzzle'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${_scene.title} · ${_board.placedCount()} / ${widget.pieceCount}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Expanded(
                flex: 3,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final maxW = constraints.maxWidth;
                    final maxH = constraints.maxHeight;
                    var boardW = maxW;
                    var boardH = boardW / PuzzleJigsaw.boardAspect;
                    if (boardH > maxH) {
                      boardH = maxH;
                      boardW = boardH * PuzzleJigsaw.boardAspect;
                    }
                    final boardSize = Size(boardW, boardH);
                    return Center(
                      child: SizedBox(
                        key: _boardKey,
                        width: boardW,
                        height: boardH,
                        child: DragTarget<int>(
                      onWillAcceptWithDetails: (_) => true,
                      onAcceptWithDetails: (details) {
                        final box =
                            _boardKey.currentContext?.findRenderObject()
                                as RenderBox?;
                        if (box == null || !box.hasSize) return;
                        final topLeft = box.globalToLocal(details.offset);
                        final center = topLeft +
                            Offset(
                              _feedbackSize.width / 2,
                              _feedbackSize.height / 2,
                            );
                        _onDrop(details.data, center, boardSize);
                      },
                      builder: (context, candidate, rejected) {
                        return Container(
                          decoration: BoxDecoration(
                            color: LulunaColors.surfaceContainerLowest,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: candidate.isNotEmpty
                                  ? LulunaColors.secondary
                                  : LulunaColors.outlineVariant,
                              width: 2,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                CustomPaint(
                                  painter: _PuzzleBoardPainter(
                                    board: _board,
                                    highlight: candidate.isNotEmpty,
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                                for (var i = 0; i < _board.pieceCount; i++)
                                  if (_board.slots[i] != null)
                                    _placedPiece(
                                      pieceId: _board.slots[i]!,
                                      slot: i,
                                      boardSize: boardSize,
                                    ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                      ),
                    );
                  },
                ),
              ),
              if (!_celebrate) ...[
                const SizedBox(height: 16),
                Text(
                  'Parçalar',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 8),
                Builder(
                  builder: (context) {
                    final cellAspect =
                        PuzzleJigsaw.cellAspect(_board.rows, _board.cols);
                    const coreH = 92.0;
                    final pieceSize = PuzzleJigsaw.widgetSizeForCell(
                      Size(coreH * cellAspect, coreH),
                    );
                    final grown = _grown(pieceSize);
                    return SizedBox(
                      height: pieceSize.height,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final id in _board.tray)
                            Padding(
                              padding: const EdgeInsets.only(right: 10),
                              child: Draggable<int>(
                                data: id,
                                dragAnchorStrategy: _pressAnchor,
                                onDragStarted: () {
                                  _feedbackSize = grown;
                                  setState(() => _dragging = id);
                                },
                                onDraggableCanceled: (_, _) =>
                                    setState(() => _dragging = null),
                                feedback: SizedBox(
                                  width: grown.width,
                                  height: grown.height,
                                  child: _pieceFace(id),
                                ),
                                childWhenDragging: Opacity(
                                  opacity: 0.3,
                                  child: SizedBox(
                                    width: pieceSize.width,
                                    height: pieceSize.height,
                                    child: _pieceFace(id),
                                  ),
                                ),
                                child: SizedBox(
                                  width: pieceSize.width,
                                  height: pieceSize.height,
                                  child: Opacity(
                                    opacity: _dragging == id ? 0.85 : 1,
                                    child: _pieceFace(id),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
              if (_wrongHint) ...[
                const SizedBox(height: 8),
                const LulunaTryAgain(message: 'Tekrar deneyelim.'),
              ],
              if (_celebrate) ...[
                const SizedBox(height: 12),
                LulunaSuccessCelebrate(
                  trailing: TextButton(
                    onPressed: () =>
                        setState(() => _loadBoard(nextScene: true)),
                    style: TextButton.styleFrom(
                      foregroundColor: LulunaColors.onSecondaryContainer,
                    ),
                    child: const Text('Sonraki'),
                  ),
                ),
              ],
            ],
          ),
        ),
    );
  }

  Widget _placedPiece({
    required int pieceId,
    required int slot,
    required Size boardSize,
  }) {
    final cellW = boardSize.width / _board.cols;
    final cellH = boardSize.height / _board.rows;
    final pad = PuzzleJigsaw.padFor(Size(cellW, cellH));
    final row = slot ~/ _board.cols;
    final col = slot % _board.cols;
    final pieceW = cellW + 2 * pad;
    final pieceH = cellH + 2 * pad;
    final grown = _grown(Size(pieceW, pieceH));
    return Positioned(
      left: col * cellW - pad,
      top: row * cellH - pad,
      width: pieceW,
      height: pieceH,
      child: Draggable<int>(
        data: pieceId,
        dragAnchorStrategy: _pressAnchor,
        onDragStarted: () {
          _feedbackSize = grown;
          setState(() {
            _board.returnToTray(pieceId);
            _dragging = pieceId;
            _celebrate = false;
            _wrongHint = false;
          });
        },
        feedback: SizedBox(
          width: grown.width,
          height: grown.height,
          child: _pieceFace(pieceId),
        ),
        childWhenDragging: const SizedBox.shrink(),
        child: _pieceFace(pieceId),
      ),
    );
  }

  Widget _pieceFace(int pieceId) {
    final slice = _board.sliceFor(pieceId);
    return PuzzlePieceFace(
      row: slice.row,
      col: slice.col,
      rows: _board.rows,
      cols: _board.cols,
      imageAsset: _scene.asset,
    );
  }
}

class _PuzzleBoardPainter extends CustomPainter {
  _PuzzleBoardPainter({required this.board, required this.highlight});

  final PuzzleBoard board;
  final bool highlight;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = highlight
          ? LulunaColors.secondary
          : LulunaColors.outlineVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    final empty = Paint()
      ..color = highlight
          ? LulunaColors.secondaryContainer.withValues(alpha: 0.65)
          : const Color(0xFFF1F5F9);

    for (var i = 0; i < board.pieceCount; i++) {
      if (board.slots[i] != null) continue;
      final path = PuzzleJigsaw.piecePath(
        boardSize: size,
        row: i ~/ board.cols,
        col: i % board.cols,
        rows: board.rows,
        cols: board.cols,
      );
      canvas.drawPath(path, empty);
      canvas.drawPath(path, stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _PuzzleBoardPainter oldDelegate) => true;
}
