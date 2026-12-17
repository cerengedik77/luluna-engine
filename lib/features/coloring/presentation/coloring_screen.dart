import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/canvas/canvas_engine.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../../data/models/family_linking.dart';

/// Boyama — flood-fill yok; [CanvasEngine] fırça + undo + clip mask.
class ColoringScreen extends ConsumerStatefulWidget {
  const ColoringScreen({super.key, required this.figureIndex});

  final int figureIndex;

  @override
  ConsumerState<ColoringScreen> createState() => _ColoringScreenState();
}

class _ColoringScreenState extends ConsumerState<ColoringScreen> {
  final _engine = CanvasEngine();
  final _startedAt = DateTime.now();
  var _color = CanvasPalette.colors.first;
  var _width = CanvasPalette.brushWidths[1];
  var _erase = false;
  var _recorded = false;
  String? _note;
  Size _lastSize = Size.zero;

  int get _figureIndex =>
      widget.figureIndex.clamp(0, CanvasPalette.figureLabels.length - 1);

  String get _figureLabel => CanvasPalette.figureLabels[_figureIndex];

  void _ensureMask(Size size) {
    if (_lastSize == size && _engine.clipMask != null) return;
    _lastSize = size;
    _engine.clipMask = CanvasPalette.outlineFor(_figureIndex, size);
  }

  Future<void> _logAttempt({
    required bool correct,
    required String answer,
  }) async {
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'color_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.coloring.name,
            category: 'coloring',
            difficulty: SkillTier.easy.name,
            questionId: CanvasPalette.figureIds[_figureIndex],
            givenAnswer: answer,
            correct: correct,
            attemptedAt: now,
            durationMs: now.difference(_startedAt).inMilliseconds,
          ),
        );
  }

  Future<void> _complete() async {
    if (_recorded) return;
    if (!_engine.canUndo) {
      setState(() => _note = 'Önce içini boyamaya başla.');
      return;
    }
    final mask = _engine.clipMask;
    if (mask != null) {
      final review = _engine.reviewPaint(mask, _lastSize);
      if (!review.filled) {
        setState(() => _note = 'Biraz daha boya, içi dolsun.');
        await _logAttempt(correct: false, answer: 'underfilled');
        return;
      }
      if (!review.spillOk) {
        setState(() => _note = 'Dışarı taşmış; silgiyle düzelt.');
        await _logAttempt(correct: false, answer: 'spill');
        return;
      }
    }
    try {
      await _logAttempt(correct: true, answer: 'complete');
    } catch (_) {
      if (!mounted) return;
      setState(() => _note = 'Kaydedilemedi. Tekrar dene.');
      return;
    }
    if (!mounted) return;
    setState(() {
      _recorded = true;
      _note = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: 'Boyama — $_figureLabel',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/coloring'),
      trailing: EducationHeaderActions(
        children: [
          EducationRoundIconButton(
            tooltip: 'Geri Al',
            onPressed: _engine.canUndo
                ? () => setState(() => _engine.undo())
                : () {},
            icon: Icons.undo,
          ),
          EducationRoundIconButton(
            tooltip: 'İleri Al',
            onPressed: _engine.canRedo
                ? () => setState(() => _engine.redo())
                : () {},
            icon: Icons.redo,
          ),
          EducationRoundIconButton(
            tooltip: 'Temizle',
            onPressed: () => setState(() => _engine.clear()),
            icon: Icons.delete_outline,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: SizedBox(
              height: 24,
              child: Text(
                _note ?? 'İçini boya; az taşma olur.',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: _note != null
                          ? LulunaColors.primary
                          : LulunaColors.onSurfaceVariant,
                      fontWeight:
                          _note != null ? FontWeight.w700 : FontWeight.w500,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: LulunaColors.outlineVariant),
                ),
                clipBehavior: Clip.antiAlias,
                child: LayoutBuilder(
                  builder: (context, c) {
                    final size = Size(c.maxWidth, c.maxHeight);
                    _ensureMask(size);
                    return GestureDetector(
                      onPanStart: (d) {
                        setState(() {
                          _note = null;
                          _engine.beginStroke(
                            point: d.localPosition,
                            color: _color,
                            width: _width,
                            erase: _erase,
                          );
                        });
                      },
                      onPanUpdate: (d) {
                        setState(
                          () => _engine.appendPoint(d.localPosition),
                        );
                      },
                      child: Stack(
                        children: [
                          CustomPaint(
                            painter: _CanvasPainter(engine: _engine),
                            size: size,
                          ),
                          IgnorePointer(
                            child: CustomPaint(
                              painter: _OutlineHintPainter(
                                mask: _engine.clipMask,
                              ),
                              size: size,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                for (final c in CanvasPalette.colors)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () => setState(() {
                        _color = c;
                        _erase = false;
                      }),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: !_erase && _color == c
                                ? LulunaColors.primary
                                : LulunaColors.outlineVariant,
                            width: !_erase && _color == c ? 3 : 1,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                for (final w in CanvasPalette.brushWidths)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: OutlinedButton(
                        onPressed: () => setState(() {
                          _width = w;
                          _erase = false;
                        }),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          backgroundColor: !_erase && _width == w
                              ? LulunaColors.secondaryContainer
                              : LulunaColors.surfaceContainerLowest,
                        ),
                        child: Text('${w.toInt()}'),
                      ),
                    ),
                  ),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => setState(() => _erase = true),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      backgroundColor: _erase
                          ? LulunaColors.secondaryContainer
                          : LulunaColors.surfaceContainerLowest,
                    ),
                    child: const Icon(Icons.cleaning_services_outlined),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: LulunaPrimaryButton(
              label: _recorded ? 'Başka şekil' : 'Bitirdim',
              icon: Icons.check_rounded,
              onPressed: _recorded
                  ? () => lulunaGoBack(
                        context,
                        fallbackLocation: '/student/coloring',
                      )
                  : _complete,
            ),
          ),
        ],
      ),
    );
  }
}

class _CanvasPainter extends CustomPainter {
  _CanvasPainter({required this.engine});

  final CanvasEngine engine;

  @override
  void paint(Canvas canvas, Size size) {
    engine.paintTo(canvas, size, clip: false);
  }

  @override
  bool shouldRepaint(covariant _CanvasPainter oldDelegate) => true;
}

class _OutlineHintPainter extends CustomPainter {
  _OutlineHintPainter({required this.mask});

  final Path? mask;

  @override
  void paint(Canvas canvas, Size size) {
    if (mask == null) return;
    canvas.drawPath(
      mask!,
      Paint()
        ..color = const Color(0x140F172A)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      mask!,
      Paint()
        ..color = const Color(0xFF1E293B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(covariant _OutlineHintPainter oldDelegate) =>
      oldDelegate.mask != mask;
}
