import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/navigation.dart';
import '../../../app/theme.dart';
import '../../../app/widgets/education_hub_ui.dart';
import '../../../app/widgets/education_ui.dart';
import '../../../app/widgets/luluna_try_again.dart';
import '../../../app/widgets/luluna_ui.dart';
import '../../../data/models/education_question.dart';
import '../../../data/models/skill_level.dart';
import '../../../data/models/student_profile.dart';
import '../../../data/providers.dart';
import '../../engine/domain/adaptation_policy.dart';
import '../../engine/presentation/calm_break_overlay.dart';
import '../../engine/presentation/engine_providers.dart';
import '../../engine/presentation/telemetry_capture.dart';
import '../../language/data/language_categories.dart';
import '../domain/activity_models.dart';
import 'activity_session_controller.dart';
import 'widgets/education_question_visual.dart';
import 'widgets/question_player.dart';

class ActivitySessionScreen extends ConsumerStatefulWidget {
  const ActivitySessionScreen({
    super.key,
    required this.skill,
    required this.category,
    required this.difficulty,
    required this.title,
    required this.exitRoute,
    this.count = 10,
    this.assignmentId,
    this.presetQuestions,
  });

  final SkillArea skill;
  final String category;
  final SkillTier difficulty;
  final String title;
  final String exitRoute;
  final int count;
  final String? assignmentId;
  final List<EducationQuestion>? presetQuestions;

  @override
  ConsumerState<ActivitySessionScreen> createState() =>
      _ActivitySessionScreenState();
}

class _ActivitySessionScreenState extends ConsumerState<ActivitySessionScreen> {
  var _busy = false;
  String? _lastSpokenQuestionId;

  // Sabit bekleme süreli ipucu.
  Timer? _hintTimer;
  String? _hintArmedFor;
  var _hintActive = false;

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  /// Soru (ya da yanlıştan sonra aynı sorunun yeni denemesi) gösterildiğinde
  /// bekleme süresini başlatır; süre dolarsa doğru şık işaretlenir.
  void _armHint() {
    final session = ref.read(activitySessionProvider);
    final q = session?.currentOrNull;
    if (q == null || session == null || session.engine == null) return;
    final key = '${q.id}#${session.engine!.wrongCount}';
    if (_hintArmedFor == key) return;
    _hintArmedFor = key;
    _hintTimer?.cancel();
    if (_hintActive) setState(() => _hintActive = false);
    final seconds =
        ref.read(educationAccessibilityProvider).hintDelaySeconds;
    if (seconds <= 0) return;
    _hintTimer = Timer(Duration(seconds: seconds), () {
      if (!mounted || _busy) return;
      if (ref.read(liveEngineProvider).breakVisible) return;
      final still = ref.read(activitySessionProvider)?.currentOrNull;
      if (still?.id != q.id) return;
      setState(() => _hintActive = true);
      ref.read(liveEngineProvider.notifier).onHintShown();
    });
  }

  void _disarmHint() {
    _hintTimer?.cancel();
    _hintActive = false;
  }

  /// Seviye seçimli kategorilerde (matematik, dil backlog) çip göster;
  /// 5N1K gibi flat oturumlarda gösterme.
  bool get _showDifficultyChip {
    if (LanguageCategories.isFlatSession(widget.category)) return false;
    return widget.skill == SkillArea.mathematics ||
        widget.skill == SkillArea.language;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        ref.read(activitySessionProvider.notifier).start(_launchArgs()),
      );
    });
  }

  Future<void> _speakCurrentIfNeeded() async {
    final session = ref.read(activitySessionProvider);
    final accessibility = ref.read(educationAccessibilityProvider);
    final q = session?.currentOrNull;
    if (q == null || session == null || session.finished) return;
    if (!accessibility.voiceInstructions || !accessibility.soundEnabled) {
      return;
    }
    if (_lastSpokenQuestionId == q.id) return;
    _lastSpokenQuestionId = q.id;
    await _speak(q.questionText);
    ref.read(liveEngineProvider.notifier).onInstructionSpoken();
  }

  Future<void> _speak(String raw) async {
    final text = raw.trim();
    if (text.isEmpty) return;
    try {
      final tone = ref.read(appStateProvider).profile?.voiceTone;
      final speech = ref.read(speechServiceProvider);
      if (tone != null) await speech.configureTone(tone);
      await speech.speak(text);
    } catch (_) {}
  }

  /// Yönergeyi yeniden dinletir. [byChild] false ise motorun sakin tekrarıdır
  /// ve yönerge takibi göstergesine sayılmaz.
  Future<void> _replayInstruction({bool byChild = true}) async {
    final q = ref.read(activitySessionProvider)?.currentOrNull;
    final accessibility = ref.read(educationAccessibilityProvider);
    if (q == null) return;
    if (!accessibility.voiceInstructions || !accessibility.soundEnabled) {
      return;
    }
    if (byChild) {
      ref.read(liveEngineProvider.notifier).onInstructionReplayed();
    }
    await _speak(q.questionText);
  }

  ActivityLaunchArgs _launchArgs() => ActivityLaunchArgs(
        skill: widget.skill,
        category: widget.category,
        difficulty: widget.difficulty,
        count: widget.count,
        assignmentId: widget.assignmentId,
        presetQuestions: widget.presetQuestions,
      );

  Future<void> _onAnswer(String answer) async {
    if (_busy) return;
    _disarmHint();
    setState(() => _busy = true);
    final asked = ref.read(activitySessionProvider)?.currentOrNull;
    final eval =
        await ref.read(activitySessionProvider.notifier).submit(answer);
    if (!mounted) return;
    setState(() => _busy = false);
    if (eval == null || asked == null) return;

    final live = ref.read(liveEngineProvider);
    final calm = live.stimulus != StimulusLevel.normal;

    // Doğru cevapta panel açma — doğrudan sonraki soruya geç.
    if (eval.correct) {
      if (!calm) unawaited(HapticFeedback.mediumImpact());
      return;
    }

    // Uyaran azaltıldıysa: titreşim ve açılır pencere yok; gerekirse
    // yönerge sakin biçimde yeniden dinletilir.
    if (calm) {
      ref.read(activitySessionProvider.notifier).clearFeedback();
      if (live.decision.replayInstruction && !live.breakVisible) {
        unawaited(_replayInstruction(byChild: false));
      }
      return;
    }

    unawaited(HapticFeedback.lightImpact());

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tekrar Bakalım',
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: LulunaColors.error,
                    ),
              ),
              const SizedBox(height: 12),
              if (asked.showQuestionVisual) ...[
                EducationQuestionVisual(
                  question: asked,
                  mode: EducationVisualMode.question,
                ),
                const SizedBox(height: 12),
              ],
              const LulunaTryAgain(message: 'Yanlış oldu. Tekrar dene.'),
              const SizedBox(height: 16),
              LulunaPrimaryButton(
                label: 'Tekrar Dene',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      },
    );

    if (mounted) {
      ref.read(activitySessionProvider.notifier).clearFeedback();
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(activitySessionProvider);
    final accessibility = ref.watch(educationAccessibilityProvider);
    final live = ref.watch(liveEngineProvider);
    final calm = live.stimulus != StimulusLevel.normal;
    final canSpeak = accessibility.voiceInstructions && accessibility.soundEnabled;
    final liveQuestion = session?.currentOrNull;

    if (liveQuestion != null &&
        session != null &&
        !session.finished &&
        session.isReady &&
        !session.preparing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        // Bekleme süresi yönerge okunduktan sonra başlar.
        unawaited(_speakCurrentIfNeeded().then((_) {
          if (mounted && !_busy) _armHint();
        }));
      });
    }

    return EducationAccessibilityScope(
      textScale: accessibility.textScaleFactor,
      highContrast: accessibility.highContrast,
      child: EducationChromeScaffold(
        wrapAccessibility: false,
        title: widget.title,
        leadingIcon: Icons.close,
        leadingTooltip: 'Çık',
        onBack: () {
          ref.read(activitySessionProvider.notifier).reset();
          lulunaGoBack(context, fallbackLocation: widget.exitRoute);
        },
        body: TelemetryCapture(
          child: Stack(
            fit: StackFit.expand,
            children: [
              _content(
                session: session,
                liveQuestion: liveQuestion,
                accessibility: accessibility,
                calm: calm,
                canSpeak: canSpeak,
              ),
              if (live.breakVisible)
                CalmBreakOverlay(
                  onReady: () =>
                      ref.read(liveEngineProvider.notifier).onBreakTaken(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _content({
    required ActivitySessionState? session,
    required EducationQuestion? liveQuestion,
    required AccessibilitySettings accessibility,
    required bool calm,
    required bool canSpeak,
  }) {
    return session == null || session.preparing || !session.isReady
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(
                        session?.preparingMessage ??
                            'Sorular ve görseller hazırlanıyor…',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              )
            : session.finished && session.result != null
                ? _ResultBody(
                    result: session.result!,
                    voiceOn: accessibility.voiceInstructions,
                    onDone: () {
                      ref.read(activitySessionProvider.notifier).reset();
                      lulunaGoBack(context, fallbackLocation: widget.exitRoute);
                    },
                    onRetry: () {
                      unawaited(
                        ref.read(activitySessionProvider.notifier).start(
                              _launchArgs(),
                            ),
                      );
                    },
                  )
                : liveQuestion == null
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          _showDifficultyChip ? 8 : 28,
                          20,
                          24,
                        ),
                        children: [
                          if (_showDifficultyChip && !calm) ...[
                            Align(
                              alignment: Alignment.centerRight,
                              child: SkillTierChip(tier: widget.difficulty),
                            ),
                            const SizedBox(height: 8),
                          ],
                          LinearProgressIndicator(
                            value: session.total == 0
                                ? 0
                                : (session.index.clamp(0, session.total) /
                                    session.total),
                            minHeight: 8,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          if (canSpeak) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                if (!calm)
                                  const VoiceGuidanceHint(enabled: true),
                                const Spacer(),
                                TextButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => unawaited(_replayInstruction()),
                                  icon: const Icon(Icons.replay, size: 20),
                                  label: const Text('Tekrar Dinle'),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 20),
                          QuestionPlayer(
                            key: ValueKey(liveQuestion.id),
                            question: liveQuestion,
                            onAnswer: _onAnswer,
                            enabled: !_busy,
                            hintActive: _hintActive,
                            progressLabel:
                                'Soru ${(session.index < session.total ? session.index : session.total - 1) + 1} / ${session.total}',
                          ),
                        ],
                      );
  }
}

class _ResultBody extends StatefulWidget {
  const _ResultBody({
    required this.result,
    required this.voiceOn,
    required this.onDone,
    required this.onRetry,
  });

  final ActivitySessionResult result;
  final bool voiceOn;
  final VoidCallback onDone;
  final VoidCallback onRetry;

  @override
  State<_ResultBody> createState() => _ResultBodyState();
}

class _ResultBodyState extends State<_ResultBody> {
  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.heavyImpact());
  }

  @override
  Widget build(BuildContext context) {
    // Hata listesi veli raporunda; çocuk ekranında yüzde / hata sayısı yok.
    return EducationCelebrationPage(
      correctCount: widget.result.firstTryCorrectCount,
      total: widget.result.total,
      wrongCount: widget.result.wrongCount,
      scorePercent: widget.result.scorePercent,
      primaryLabel: 'Tekrar Çöz',
      onPrimary: widget.onRetry,
      secondaryLabel: 'Kategorilere Dön',
      onSecondary: widget.onDone,
      footer: widget.voiceOn
          ? const Center(child: VoiceGuidanceHint(enabled: true))
          : null,
    );
  }
}
