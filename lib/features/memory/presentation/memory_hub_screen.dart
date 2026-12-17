import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lottie/lottie.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/luluna_success_celebrate.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../core/memory/memory_engine.dart';
import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/providers.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../placement/presentation/tier_gate.dart';
import '../../../data/models/family_linking.dart';

enum MemoryMode {
  match('Kart Eşleştirme'),
  flash('Kısa Süreli Bellek');

  const MemoryMode(this.label);
  final String label;
}

class MemoryHubScreen extends StatelessWidget {
  const MemoryHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return EducationHubPage(
      title: 'Hafıza / Dikkat',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/learn'),
      children: [
        EducationHubIntro(
          pillLabel: '${MemoryMode.values.length} Oyun',
          headline: 'Hangisini oynayalım?',
          subtitle: 'Kartları açıp eşlerini bul, ya da kısa bakıp hatırla.',
        ),
        for (var i = 0; i < MemoryMode.values.length; i++) ...[
          EducationCategoryRow(
            title: MemoryMode.values[i].label,
            icon: MemoryMode.values[i] == MemoryMode.match
                ? Icons.grid_view
                : Icons.visibility_outlined,
            accent: EducationAccent.at(i),
            onTap: () =>
                context.push('/student/memory/${MemoryMode.values[i].name}'),
          ),
          if (i != MemoryMode.values.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class MemoryPlayScreen extends ConsumerStatefulWidget {
  const MemoryPlayScreen({super.key, required this.mode});

  final MemoryMode mode;

  @override
  ConsumerState<MemoryPlayScreen> createState() => _MemoryPlayScreenState();
}

class _MemoryPlayScreenState extends ConsumerState<MemoryPlayScreen> {
  late MemoryEngine _engine;
  late SkillTier _tier;
  late DateTime _startedAt;
  bool _recorded = false;
  String? _feedback;
  List<MemoryCardFace> _flashChoices = const [];
  int? _pendingA;
  int? _pendingB;
  var _roundIndex = 0;
  var _boardComplete = false;
  final Set<int> _sparkleIndexes = {};

  static const _matchRounds = 5;
  static const _flashRounds = 6;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    // Seviye çocuğa göre: giriş değerlendirmesi/öğretmen + ilerleme.
    _tier = openTierRead(ref, SkillKeys.memory);
    _engine = MemoryEngine(
      faces: MemoryEngine.defaultPool(),
      pairCount: _pairCountFor(_tier),
      displayDurationMs: _durationFor(_tier),
    );
    if (widget.mode == MemoryMode.flash) {
      _startFlash();
    }
  }

  int get _roundTotal =>
      widget.mode == MemoryMode.match ? _matchRounds : _flashRounds;

  bool get _isLastRound => _roundIndex >= _roundTotal - 1;

  int _pairCountFor(SkillTier t) => switch (t) {
        SkillTier.easy => 4,
        SkillTier.medium => 5,
        SkillTier.hard => 6,
      };

  int _durationFor(SkillTier t) => switch (t) {
        SkillTier.easy => 4000,
        SkillTier.medium => 3000,
        SkillTier.hard => 2000,
      };

  int _flashCountFor(SkillTier t) => switch (t) {
        SkillTier.easy => 2,
        SkillTier.medium => 3,
        SkillTier.hard => 4,
      };

  void _startFlash() {
    _engine.startFlash(
      pool: MemoryEngine.defaultPool(),
      count: _flashCountFor(_tier),
    );
    _flashChoices = const [];
    _feedback = null;
    _boardComplete = false;
    Future<void>.delayed(
      Duration(milliseconds: _engine.displayDurationMs),
      () {
        if (!mounted) return;
        setState(() {
          _engine.endFlashReveal();
          _flashChoices = _engine.flashChoices();
        });
      },
    );
  }

  /// Tur bitince kutlamadan sonra kendiliğinden sonraki tura geç.
  void _autoAdvance() {
    final round = _roundIndex;
    Future<void>.delayed(const Duration(milliseconds: 1600), () {
      if (!mounted || !_boardComplete || _roundIndex != round) return;
      if (_isLastRound) {
        lulunaGoBack(context, fallbackLocation: '/student/memory');
      } else {
        _restart(nextRound: true);
      }
    });
  }

  void _restart({bool nextRound = false}) {
    setState(() {
      if (nextRound) {
        _roundIndex++;
      } else {
        _roundIndex = 0;
        _recorded = false;
      }
      _feedback = null;
      _pendingA = null;
      _pendingB = null;
      _boardComplete = false;
      _sparkleIndexes.clear();
      _startedAt = DateTime.now();
      _engine.reset(
        faces: MemoryEngine.defaultPool(),
        pairCount: _pairCountFor(_tier),
        displayDurationMs: _durationFor(_tier),
      );
      if (widget.mode == MemoryMode.flash) {
        _startFlash();
      }
    });
  }

  Future<void> _persist({
    required String questionId,
    required bool correct,
    required String answer,
  }) async {
    if (correct) {
      if (_recorded) return;
      _recorded = true;
    }
    final profile = ref.read(currentStudentProfileProvider).asData?.value;
    final studentId =
        profile?.id ?? FamilyLinking.childIdFor(ref.read(authStateProvider)?.userId);
    final now = DateTime.now();
    await ref.read(activityAttemptRepositoryProvider).append(
          ActivityAttempt(
            id: 'mem_${now.millisecondsSinceEpoch}',
            studentId: studentId,
            skill: SkillArea.visualPerception.name,
            category: widget.mode.name,
            difficulty: _tier.name,
            questionId: questionId,
            givenAnswer: answer,
            correct: correct,
            attemptedAt: now,
            durationMs: now.difference(_startedAt).inMilliseconds,
            deviationScore: _engine.averageReactionMs,
          ),
        );
  }

  Future<void> _onFlip(int index) async {
    final result = _engine.flip(index);
    setState(() {
      // Geçici mesajı temizle; layout zaten sabit.
      if (_feedback != null && !_boardComplete) _feedback = null;
    });
    if (result == null) return;

    if (!result.matched) {
      final open = [
        for (var i = 0; i < _engine.cards.length; i++)
          if (_engine.cards[i].faceUp && !_engine.cards[i].matched) i,
      ];
      if (open.length >= 2) {
        _pendingA = open[0];
        _pendingB = open[1];
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (!mounted) return;
        setState(() {
          _engine.closeMismatched(_pendingA!, _pendingB!);
          _pendingA = null;
          _pendingB = null;
          _feedback = 'Eşleşmedi. Tekrar dene.';
        });
        await _persist(
          questionId: 'match-${_engine.pairCount}-r$_roundTotal',
          correct: false,
          answer: 'mismatch',
        );
        await Future<void>.delayed(const Duration(milliseconds: 1200));
        if (!mounted || _boardComplete) return;
        setState(() {
          if (_feedback == 'Eşleşmedi. Tekrar dene.') _feedback = null;
        });
      }
      return;
    }

    setState(() {
      // Ara eşleşmede mesaj yok; Tebrikler yalnızca tur bitince.
      _feedback = result.boardComplete ? 'Tebrikler! Hepsi eşleşti.' : null;
      _boardComplete = result.boardComplete;
      if (result.cardA != null) _sparkleIndexes.add(result.cardA!);
      if (result.cardB != null) _sparkleIndexes.add(result.cardB!);
    });
    if (!result.boardComplete) {
      await Future<void>.delayed(const Duration(milliseconds: 1600));
      if (!mounted) return;
      setState(() => _sparkleIndexes.clear());
    }
    if (result.boardComplete) _autoAdvance();
    if (result.boardComplete && _isLastRound) {
      await _persist(
        questionId: 'match-${_engine.pairCount}-r$_roundTotal',
        correct: true,
        answer: 'complete',
      );
    }
  }

  Future<void> _onFlashAnswer(MemoryCardFace face) async {
    final result = _engine.answerFlash(face.pairId);
    setState(() {
      _feedback = result.correct
          ? 'Doğru!'
          : 'Yanlış. Tekrar dene.';
      _boardComplete = result.correct;
    });
    if (result.correct) {
      _autoAdvance();
      if (_isLastRound) {
        await _persist(
          questionId: 'flash-${_engine.flashTarget?.pairId}-r$_roundTotal',
          correct: true,
          answer: face.pairId,
        );
      }
    } else {
      await _persist(
        questionId: 'flash-${_engine.flashTarget?.pairId}-r$_roundTotal',
        correct: false,
        answer: face.pairId,
      );
    }
  }

  IconData _icon(String name) => switch (name) {
        'apple' => Icons.apple,
        'spa' => Icons.spa_outlined,
        'eco' => Icons.eco_outlined,
        'sports_soccer' => Icons.sports_soccer,
        'pets' => Icons.pets,
        'flutter_dash' => Icons.flutter_dash,
        'wb_sunny' => Icons.wb_sunny_outlined,
        'menu_book' => Icons.menu_book_outlined,
        'directions_car' => Icons.directions_car_outlined,
        'table_restaurant' => Icons.table_restaurant_outlined,
        'water' => Icons.water_drop_outlined,
        _ => Icons.circle_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final instruction = widget.mode == MemoryMode.match
        ? 'Kartları çevir, aynı resmi bul.'
        : _engine.flashRevealing
            ? 'Bak ve hatırla…'
            : 'Hangisini gördün?';
    // Tebrikler yalnızca tur / tahta tamamlanınca.
    final showCelebrate = _boardComplete;

    return EducationChromeScaffold(
      title: widget.mode.label,
      leadingIcon: Icons.close,
      leadingTooltip: 'Çık',
      onBack: () =>
          lulunaGoBack(context, fallbackLocation: '/student/memory'),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EducationPromptHeader(
              title: instruction,
              progressLabel: 'Tur ${_roundIndex + 1} / $_roundTotal',
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            // Sabit yükseklik: mesaj / tebrikler kart boyutunu değiştirmez.
            SizedBox(
              height: 56,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: showCelebrate
                    ? const LulunaSuccessCelebrate(key: ValueKey('celebrate'))
                    : _feedback == null
                        ? const SizedBox.shrink(key: ValueKey('idle'))
                        : LulunaTryAgain(
                            key: ValueKey(_feedback),
                            message: _feedback!,
                          ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: widget.mode == MemoryMode.match
                  ? _matchGrid()
                  : _flashBody(),
            ),
            // Alt buton yeri her zaman sabit — tamamlanınca kartlar küçülmesin.
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _matchGrid() {
    final n = _engine.cards.length;
    // 8 kart → 2×4; daha fazlasında 3 sütun.
    final cols = n <= 8 ? 2 : 3;
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        // Biraz daha kare → yükseklik sınırında kartlar hafif büyür.
        const aspect = 1.05;
        final rows = (n / cols).ceil();
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        final availW = (maxW - gap * (cols - 1)) / cols;
        final availH = (maxH - gap * (rows - 1)) / rows;
        var cardW = availW;
        var cardH = cardW * aspect;
        if (cardH > availH) {
          cardH = availH;
          cardW = cardH / aspect;
        }
        final gridW = cols * cardW + (cols - 1) * gap;
        final gridH = rows * cardH + (rows - 1) * gap;
        return Align(
          alignment: Alignment.center,
          // Sabit hücre boyutları — eşleşme / sparkle kartı küçültmez.
          child: SizedBox(
            width: gridW.clamp(0, maxW),
            height: gridH.clamp(0, maxH),
            child: Column(
              children: [
                for (var r = 0; r < rows; r++) ...[
                  if (r > 0) const SizedBox(height: gap),
                  SizedBox(
                    height: cardH,
                    child: Row(
                      children: [
                        for (var c = 0; c < cols; c++) ...[
                          if (c > 0) const SizedBox(width: gap),
                          SizedBox(
                            width: cardW,
                            height: cardH,
                            child: _matchCell(r * cols + c, n),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _matchCell(int i, int n) {
    if (i >= n) return const SizedBox.shrink();
    final card = _engine.cards[i];
    final show = card.faceUp || card.matched;
    return _MemoryCardTile(
      face: card.face,
      faceUp: show,
      matched: card.matched,
      showSparkle: _sparkleIndexes.contains(i),
      onTap: card.matched || _engine.inputLocked || _boardComplete
          ? null
          : () => _onFlip(i),
      iconFor: _icon,
    );
  }

  Widget _flashBody() {
    if (_engine.flashRevealing) {
      return LayoutBuilder(
        builder: (context, constraints) {
          const gap = 12.0;
          const aspect = 1.12;
          final n = _engine.flashShown.length;
          final cols = n <= 2 ? n.clamp(1, 2) : (n <= 3 ? 3 : 2);
          final rows = (n / cols).ceil().clamp(1, 3);
          final availW = (constraints.maxWidth - gap * (cols - 1)) / cols;
          final availH = (constraints.maxHeight - gap * (rows - 1)) / rows;
          var cardW = availW.clamp(0.0, 168.0);
          var cardH = cardW * aspect;
          if (cardH > availH) {
            cardH = availH;
            cardW = cardH / aspect;
          }
          return Align(
            alignment: Alignment.center,
            child: Wrap(
              spacing: gap,
              runSpacing: gap,
              alignment: WrapAlignment.center,
              children: [
                for (final f in _engine.flashShown)
                  SizedBox(
                    width: cardW,
                    height: cardH,
                    child: _MemoryCardTile(
                      face: f,
                      faceUp: true,
                      matched: false,
                      onTap: null,
                      iconFor: _icon,
                    ),
                  ),
              ],
            ),
          );
        },
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        const cols = 2;
        const gap = 12.0;
        const aspect = 1.12;
        final n = _flashChoices.length;
        final rows = (n / cols).ceil().clamp(1, 4);
        final availW = (constraints.maxWidth - gap * (cols - 1)) / cols;
        final availH = (constraints.maxHeight - gap * (rows - 1)) / rows;
        var cardW = availW.clamp(0.0, 168.0);
        var cardH = cardW * aspect;
        if (cardH > availH) {
          cardH = availH;
          cardW = cardH / aspect;
        }
        return Align(
          alignment: Alignment.center,
          child: SizedBox(
            width: cols * cardW + (cols - 1) * gap,
            height: rows * cardH + (rows - 1) * gap,
            child: GridView.count(
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: cols,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              childAspectRatio: cardW / cardH,
              children: [
                for (final f in _flashChoices)
                  _MemoryCardTile(
                    face: f,
                    faceUp: true,
                    matched: false,
                    onTap: _boardComplete ? null : () => _onFlashAnswer(f),
                    iconFor: _icon,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MemoryCardTile extends StatelessWidget {
  const _MemoryCardTile({
    required this.face,
    required this.faceUp,
    required this.matched,
    required this.onTap,
    required this.iconFor,
    this.showSparkle = false,
  });

  final MemoryCardFace face;
  final bool faceUp;
  final bool matched;
  final VoidCallback? onTap;
  final IconData Function(String) iconFor;
  final bool showSparkle;

  @override
  Widget build(BuildContext context) {
    // Border kalınlığı sabit — eşleşince içerik / kart boyutu değişmesin.
    const borderW = 2.0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          fit: StackFit.expand,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              decoration: BoxDecoration(
                color: faceUp
                    ? LulunaColors.surfaceContainerLowest
                    : LulunaColors.button,
                borderRadius: LulunaRadius.cardBorder,
                border: Border.all(
                  color: matched
                      ? const Color(0xFF059669)
                      : faceUp
                          ? LulunaColors.outlineVariant
                          : LulunaColors.button,
                  width: borderW,
                ),
                boxShadow: LulunaShadows.subtle,
              ),
              clipBehavior: Clip.antiAlias,
              child: faceUp ? _face() : _back(),
            ),
            if (showSparkle)
              const Positioned.fill(
                child: IgnorePointer(
                  child: _MatchSparkle(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _back() {
    return const Center(
      child: Icon(
        Icons.bedtime,
        color: Color(0xFFA8C0F8),
        size: 40,
      ),
    );
  }

  Widget _face() {
    final asset = face.imageAsset;
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
      child: Column(
        children: [
          Expanded(
            child: asset != null
                ? Image.asset(
                    asset,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      iconFor(face.iconName),
                      size: 40,
                      color: LulunaColors.primary,
                    ),
                  )
                : Icon(
                    iconFor(face.iconName),
                    size: 40,
                    color: LulunaColors.primary,
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            face.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Sparkle kart hücresinin layout boyutunu büyütmeden üstüne çizilir.
class _MatchSparkle extends StatelessWidget {
  const _MatchSparkle();

  @override
  Widget build(BuildContext context) {
    return OverflowBox(
      maxWidth: 160,
      maxHeight: 160,
      alignment: Alignment.center,
      child: Lottie.asset(
        'assets/animation/sparkle.json',
        fit: BoxFit.contain,
        repeat: false,
        errorBuilder: (context, error, stackTrace) => const Icon(
          Icons.auto_awesome,
          size: 72,
          color: Color(0xFFFBBF24),
        ),
      ),
    );
  }
}
