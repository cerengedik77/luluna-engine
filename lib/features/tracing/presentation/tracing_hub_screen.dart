import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/path_tracing/path_tracing_engine.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../domain/tracing_analyzer.dart';
import '../../../data/models/family_linking.dart';

class TracingHubScreen extends StatelessWidget {
  const TracingHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return EducationHubPage(
      title: 'Çizgi / Motor',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${TracingActivityKind.hub.length} Kategori',
          headline: 'Hangisini çizelim?',
          subtitle: 'Çizgiyi yavaşça takip et; bitince Kontrol Et’e bas.',
        ),
        for (var i = 0; i < TracingActivityKind.hub.length; i++) ...[
          EducationCategoryRow(
            title: TracingActivityKind.hub[i].label,
            icon: Icons.gesture,
            accent: EducationAccent.at(i),
            onTap: () => context.push(
              '/student/tracing/${TracingActivityKind.hub[i].name}',
            ),
          ),
          if (i != TracingActivityKind.hub.length - 1)
            const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class TracingPlayScreen extends ConsumerStatefulWidget {
  const TracingPlayScreen({
    super.key,
    required this.kind,
    this.glyph,
    this.word = 'ALI',
  });

  final TracingActivityKind kind;
  final String? glyph;
  final String word;

  @override
  ConsumerState<TracingPlayScreen> createState() => _TracingPlayScreenState();
}

class _TracingPlayScreenState extends ConsumerState<TracingPlayScreen> {
  PathTracingEngine? _engine;
  Path? _guidePath;
  PathTracingResult? _result;
  Size _canvasSize = Size.zero;
  late DateTime _startedAt;
  bool _recorded = false;
  late String _itemId;

  List<String>? get _playlist => widget.kind.practiceItems;

  bool get _checked => _result != null;

  bool get _isLastItem {
    final items = _playlist;
    if (items == null || items.isEmpty) return true;
    return items.indexOf(_itemId) >= items.length - 1;
  }

  String? get _itemLabel {
    final items = _playlist;
    if (items == null || items.isEmpty) return null;
    return widget.kind.itemLabel(_itemId);
  }

  String? get _itemProgress {
    final items = _playlist;
    if (items == null || items.isEmpty) return null;
    final index = items.indexOf(_itemId);
    final step = index < 0 ? 1 : index + 1;
    return 'Soru $step / ${items.length}';
  }

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _itemId = widget.glyph ?? _playlist?.first ?? '';
  }

  void _ensureGuide(Size size) {
    if (_canvasSize == size && _engine != null) return;
    _canvasSize = size;
    _guidePath = TracingGuides.forKind(
      widget.kind,
      size,
      glyph: _itemId.isEmpty ? null : _itemId,
      word: widget.word,
    );
    final samples = PathTracingEngine.samplePath(_guidePath!);
    _engine = PathTracingEngine(targetPath: samples);
  }

  void _clearStroke({required bool rebuildGuide}) {
    _engine?.clear();
    _result = null;
    _recorded = false;
    if (rebuildGuide) {
      _engine = null;
      _guidePath = null;
      _canvasSize = Size.zero;
    }
  }

  void _retry() {
    setState(() => _clearStroke(rebuildGuide: false));
  }

  void _nextItem() {
    if (_isLastItem) {
      lulunaGoBack(context, fallbackLocation: '/student/tracing');
      return;
    }
    final items = _playlist;
    if (items == null || items.isEmpty) {
      _retry();
      return;
    }
    final index = items.indexOf(_itemId);
    setState(() {
      _itemId = items[(index < 0 ? 0 : index + 1)];
      _startedAt = DateTime.now();
      _clearStroke(rebuildGuide: true);
    });
  }

  /// Parmak kalkınca sessizce bakar; çizim tamamsa kabul eder. Değilse
  /// çocuk çizmeye devam eder ya da "Kontrol Et"e basar.
  void _autoCheck() {
    final engine = _engine;
    if (engine == null || engine.stroke.isEmpty) return;
    if (widget.kind == TracingActivityKind.freeDraw) return;
    if (engine.evaluate().completed) _evaluate();
  }

  void _evaluate() {
    final engine = _engine;
    if (engine == null || engine.stroke.isEmpty) return;
    final result = widget.kind == TracingActivityKind.freeDraw
        ? PathTracingResult(
            coverage: engine.stroke.length > 8 ? 1 : 0,
            deviationScore: 0,
            completed: engine.stroke.length > 8,
          )
        : engine.evaluate();
    setState(() => _result = result);
    HapticFeedback.mediumImpact();
    if (result.completed && _playlist != null) {
      final item = _itemId;
      Future<void>.delayed(const Duration(milliseconds: 1300), () {
        if (!mounted || _itemId != item || _result?.completed != true) return;
        _nextItem();
      });
    }
    // Her kontrol kayda geçer; başarıda tekrar yazmayı kes.
    if (!_recorded) {
      _record(result);
      if (result.completed) _recorded = true;
    }
  }

  Future<void> _record(PathTracingResult result) async {
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    final attempt = ActivityAttempt(
      id: 'trace_${now.millisecondsSinceEpoch}',
      studentId: studentId,
      skill: SkillArea.tracing.name,
      category: widget.kind.name,
      difficulty: SkillTier.easy.name,
      questionId:
          'trace-${widget.kind.name}-${_itemId.isEmpty ? widget.kind.name : _itemId}',
      givenAnswer: 'stroke',
      correct: result.completed,
      attemptedAt: now,
      durationMs: now.difference(_startedAt).inMilliseconds,
      deviationScore: result.deviationScore,
    );
    await ref.read(activityAttemptRepositoryProvider).append(attempt);
  }

  String _childFeedback(PathTracingResult result) {
    if (widget.kind == TracingActivityKind.freeDraw) {
      return result.completed
          ? 'Güzel! Çizdin.'
          : 'Biraz daha çiz, sonra tekrar dene.';
    }
    final tolerance = _engine?.tolerance ?? 28;
    final d = result.deviationScore;
    if (result.completed) {
      if (d <= tolerance * 0.55) return 'Harika! Çok iyi gidiyorsun.';
      if (d <= tolerance * 0.9) return 'Tamam! Çizgiyi güzel takip ettin.';
      return 'İyi gidiyorsun. Biraz daha yavaş dene.';
    }
    if (d <= tolerance * 1.8 || result.coverage >= 0.45) {
      return 'Neredeyse oldu. Çizgiye biraz daha yaklaş.';
    }
    return 'Yavaşça çizgiyi takip et. Tekrar deneyelim.';
  }

  @override
  Widget build(BuildContext context) {
    return EducationChromeScaffold(
      title: widget.kind.label,
      leadingIcon: Icons.close,
      leadingTooltip: 'Çık',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/tracing'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.kind == TracingActivityKind.freeDraw
                    ? 'Serbest çiz. Bitince Kontrol Et’e bas.'
                    : 'Çizgiyi takip et. Gerekirse parmağını kaldırıp yeniden bas; çizgin durur. Bitince Kontrol Et’e bas.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: const Color(0xFF5A6265),
                    ),
              ),
              if (_itemLabel != null && _itemProgress != null) ...[
                const SizedBox(height: 6),
                EducationPromptHeader(
                  title: _itemLabel!,
                  progressLabel: _itemProgress!,
                ),
              ],
              const SizedBox(height: 12),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final size = Size(c.maxWidth, c.maxHeight);
                    _ensureGuide(size);
                    return Container(
                      decoration: BoxDecoration(
                        color: LulunaColors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: LulunaColors.outlineVariant),
                      ),
                      child: GestureDetector(
                        onPanStart: _checked
                            ? null
                            : (d) {
                                setState(() {
                                  _engine?.onPanStart(d.localPosition);
                                });
                              },
                        onPanUpdate: _checked
                            ? null
                            : (d) {
                                setState(
                                  () => _engine?.onPanUpdate(d.localPosition),
                                );
                              },
                        // Çizgi tamamlandıysa düğmeye basmadan kabul edilir.
                        onPanEnd: _checked ? null : (_) => _autoCheck(),
                        child: CustomPaint(
                          painter: _TracingPainter(
                            guide: _guidePath,
                            strokes: _engine?.strokes ?? const [],
                            vertices: widget.kind ==
                                    TracingActivityKind.connectDots
                                ? TracingGuides.dotsFor(
                                    _itemId.isEmpty ? 'zigzag' : _itemId,
                                    size,
                                  )
                                : const [],
                            showGuide:
                                widget.kind != TracingActivityKind.freeDraw,
                            review: _checked,
                            nearestDistance: _engine?.nearestDistance,
                            tolerance: _engine?.tolerance ?? 28,
                          ),
                          size: size,
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              if (_result != null)
                LulunaCard(
                  color: _result!.completed
                      ? LulunaColors.secondaryContainer
                      : LulunaColors.surfaceContainer,
                  child: Text(
                    _childFeedback(_result!),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                ),
              const SizedBox(height: 12),
              LulunaPrimaryButton(
                label: !_checked
                    ? 'Kontrol Et'
                    : (_result!.completed && _playlist != null)
                        ? (_isLastItem ? 'Bitir' : 'Devam')
                        : 'Tekrar Dene',
                onPressed: !_checked
                    ? ((_engine?.stroke.isEmpty ?? true) ? null : _evaluate)
                    : (_result!.completed && _playlist != null)
                        ? _nextItem
                        : _retry,
              ),
            ],
          ),
        ),
    );
  }
}

class _TracingPainter extends CustomPainter {
  _TracingPainter({
    required this.guide,
    required this.strokes,
    required this.showGuide,
    this.vertices = const [],
    this.review = false,
    this.nearestDistance,
    this.tolerance = 28,
  });

  final Path? guide;
  final List<List<Offset>> strokes;
  final List<Offset> vertices;
  final bool showGuide;
  final bool review;
  final double Function(Offset point)? nearestDistance;
  final double tolerance;

  Color _strokeColor(Offset point) {
    if (!review || nearestDistance == null) return LulunaColors.primary;
    final d = nearestDistance!(point);
    if (d.isInfinite) return const Color(0xFF10B981);
    if (d <= tolerance * 0.7) return const Color(0xFF10B981);
    if (d <= tolerance) return const Color(0xFFD97706);
    return LulunaColors.crisisRed;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (showGuide && guide != null) {
      final faintTrack = Paint()
        ..color = LulunaColors.outlineVariant.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(guide!, faintTrack);

      final guidePaint = Paint()
        ..color = LulunaColors.outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round;
      for (final metric in guide!.computeMetrics()) {
        var on = true;
        for (var d = 0.0; d < metric.length; d += 10) {
          if (on) {
            final extract =
                metric.extractPath(d, (d + 6).clamp(0, metric.length));
            canvas.drawPath(extract, guidePaint);
          }
          on = !on;
        }
      }
      if (vertices.isNotEmpty) {
        final fill = Paint()..color = LulunaColors.primary;
        final ring = Paint()
          ..color = LulunaColors.surfaceContainerLowest
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3;
        for (final v in vertices) {
          canvas.drawCircle(v, 8, fill);
          canvas.drawCircle(v, 8, ring);
        }
      }
    }

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final line in strokes) {
      if (line.length < 2) continue;
      for (var i = 1; i < line.length; i++) {
        final mid = Offset.lerp(line[i - 1], line[i], 0.5)!;
        strokePaint.color = _strokeColor(mid);
        canvas.drawLine(line[i - 1], line[i], strokePaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TracingPainter oldDelegate) => true;
}
