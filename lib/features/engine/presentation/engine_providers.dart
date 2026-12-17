import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../analytics/presentation/analytics_refresh.dart';
import '../../consent/pilot_consent.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../../placement/domain/placement.dart';
import '../data/attempt_meta_store.dart';
import '../data/bep_criteria_store.dart';
import '../data/telemetry_repository.dart';
import '../domain/adaptation_policy.dart';
import '../domain/bep_metrics.dart';
import '../domain/engine_stats.dart';
import '../domain/indicators.dart';
import '../domain/overload_detector.dart';
import '../domain/session_planner.dart';
import '../domain/skill_phase.dart';
import '../domain/telemetry_event.dart';
import '../domain/trial.dart';
import '../domain/validation.dart';

final telemetryRepositoryProvider = Provider<TelemetryRepository>((ref) {
  return TelemetryRepository(ref.watch(sharedPreferencesProvider));
});

final attemptMetaStoreProvider = Provider<AttemptMetaStore>((ref) {
  return AttemptMetaStore(ref.watch(sharedPreferencesProvider));
});

/// Oturum sırasında motorun anlık durumu.
class LiveEngineState {
  const LiveEngineState({
    this.active = false,
    this.studentId = '',
    this.sessionId = '',
    this.questionId,
    this.decision = AdaptationDecision.initial,
    this.assessment = OverloadAssessment.calm,
    this.breakVisible = false,
  });

  final bool active;
  final String studentId;
  final String sessionId;
  final String? questionId;
  final AdaptationDecision decision;
  final OverloadAssessment assessment;
  final bool breakVisible;

  StimulusLevel get stimulus => decision.stimulus;

  LiveEngineState copyWith({
    bool? active,
    String? questionId,
    AdaptationDecision? decision,
    OverloadAssessment? assessment,
    bool? breakVisible,
  }) {
    return LiveEngineState(
      active: active ?? this.active,
      studentId: studentId,
      sessionId: sessionId,
      questionId: questionId ?? this.questionId,
      decision: decision ?? this.decision,
      assessment: assessment ?? this.assessment,
      breakVisible: breakVisible ?? this.breakVisible,
    );
  }
}

/// Olay kaydedici + yüklenme dedektörü + uyarlama kuralları.
class LiveEngineNotifier extends Notifier<LiveEngineState> {
  OverloadDetector? _detector;
  AdaptationPolicy? _policy;
  final Set<String> _seenQuestionIds = {};
  final Map<String, int> _triesByQuestion = {};
  int _replaysForCurrent = 0;
  bool _hintForCurrent = false;
  int _waitMs = 0;
  String _category = '';
  String _skill = '';
  final Map<String, int> _moduleTries = {};
  final Map<String, Set<String>> _moduleSeen = {};

  @override
  LiveEngineState build() => const LiveEngineState();

  TelemetryRepository get _repo => ref.read(telemetryRepositoryProvider);

  /// Veli gelişim takibine rıza vermediyse olaylar kaydedilmez; oturum içi
  /// uyarlama yine bellekte çalışır.
  bool get _behavioralAllowed =>
      behavioralDataAllowed(ref.read(pilotConsentProvider));

  /// Oturum başında çağrılır. [history] çocuğun önceki denemeleri.
  void startSession({
    required String studentId,
    required String category,
    required String skill,
    required String difficulty,
    required List<ActivityAttempt> history,
    int waitMs = 0,
  }) {
    if (state.active) endSession(completed: false);
    _waitMs = waitMs;
    _hintForCurrent = false;
    final baseline = PersonalBaseline.fromAttempts(history);
    _detector = OverloadDetector(baseline: baseline);
    _policy = AdaptationPolicy(baseline: baseline);
    _seenQuestionIds
      ..clear()
      ..addAll(history.map((a) => a.questionId));
    _triesByQuestion.clear();
    _replaysForCurrent = 0;
    _category = category;
    _skill = skill;
    final sessionId = 'es_${DateTime.now().microsecondsSinceEpoch}';
    state = LiveEngineState(
      active: true,
      studentId: studentId,
      sessionId: sessionId,
    );
    _record(
      TelemetryEventType.sessionStart,
      data: {
        'category': category,
        'skill': skill,
        'difficulty': difficulty,
        'personalBaseline': baseline.isPersonal,
        'waitMs': waitMs,
      },
    );
  }

  void onQuestionShown(String questionId) {
    if (!state.active) return;
    if (questionId != state.questionId) {
      _replaysForCurrent = 0;
      _hintForCurrent = false;
    }
    state = state.copyWith(questionId: questionId);
    _record(TelemetryEventType.questionShown, questionId: questionId);
  }

  void onInstructionSpoken() {
    if (!state.active) return;
    _record(TelemetryEventType.instructionSpoken, questionId: state.questionId);
  }

  void onInstructionReplayed() {
    if (!state.active) return;
    _replaysForCurrent++;
    _observe(_record(
      TelemetryEventType.instructionReplayed,
      questionId: state.questionId,
    ));
  }

  /// Bekleme süresi dolup ipucu gösterildiğinde çağrılır.
  void onHintShown() {
    if (!state.active) return;
    _hintForCurrent = true;
    _record(
      TelemetryEventType.hintShown,
      questionId: state.questionId,
      data: {'waitMs': _waitMs},
    );
  }

  void onTap() {
    if (!state.active || state.breakVisible) return;
    _observe(_record(TelemetryEventType.tap, questionId: state.questionId));
  }

  void onIdle(Duration duration) {
    if (!state.active || state.breakVisible) return;
    _observe(_record(
      TelemetryEventType.idle,
      questionId: state.questionId,
      data: {'durationMs': duration.inMilliseconds},
    ));
  }

  void onAppPaused() {
    if (!state.active) return;
    _record(TelemetryEventType.appPaused);
  }

  void onAppResumed() {
    if (!state.active) return;
    _record(TelemetryEventType.appResumed);
  }

  /// Her cevaptan sonra çağrılır.
  void onAnswer(ActivityAttempt attempt) {
    if (!state.active) return;
    final qid = attempt.questionId;
    final tryIndex = (_triesByQuestion[qid] ?? 0) + 1;
    _triesByQuestion[qid] = tryIndex;
    final novel = tryIndex == 1 ? !_seenQuestionIds.contains(qid) : null;
    final prompt = _hintForCurrent
        ? PromptLevel.visual
        : _replaysForCurrent > 0
            ? PromptLevel.verbal
            : PromptLevel.independent;
    unawaited(
      ref.read(attemptMetaStoreProvider).put(attempt.id, prompt: prompt),
    );
    final event = _record(
      TelemetryEventType.answer,
      questionId: qid,
      data: {
        'correct': attempt.correct,
        'latencyMs': attempt.durationMs,
        'tryIndex': tryIndex,
        'replays': _replaysForCurrent,
        'prompt': prompt.name,
        'context': TrialContext.app.name,
        'source': TrialSource.game.name,
        'stimulus': state.stimulus.name,
        'waitMs': _waitMs,
        'module': attempt.skill,
        'category': attempt.category,
        if (novel != null) 'novel': novel,
      },
    );
    _seenQuestionIds.add(qid);
    // Yanlıştan sonra aynı soruda bekleme süresi yeniden başlar.
    _hintForCurrent = false;
    _observe(
      event,
      answerCorrect: attempt.correct,
      latencyMs: attempt.durationMs,
    );
  }

  /// Soru oturumu dışındaki modüller (yapboz, çizgi, hafıza, günlük yaşam…)
  /// cevaplarını aynı deneme formatında kaydeder. Oturum = modül + gün.
  void recordModuleAttempt(ActivityAttempt attempt) {
    if (attempt.studentId.isEmpty) return;
    // Modül ekranı motor oturumu açtıysa cevap o oturumun parçasıdır.
    if (state.active &&
        state.studentId == attempt.studentId &&
        _skill == attempt.skill) {
      onAnswer(attempt);
      return;
    }
    final d = attempt.attemptedAt;
    final sessionId = 'mod_${attempt.skill}_${d.year}${d.month}${d.day}';
    final key = '$sessionId|${attempt.questionId}';
    final tryIndex = (_moduleTries[key] ?? 0) + 1;
    _moduleTries[key] = attempt.correct ? 0 : tryIndex;
    final seen = _moduleSeen.putIfAbsent(attempt.studentId, () {
      final history = ref
          .read(activityAttemptRepositoryProvider)
          .forStudent(attempt.studentId)
          .where((a) => a.id != attempt.id);
      return {for (final a in history) a.questionId};
    });
    final novel = tryIndex == 1 ? !seen.contains(attempt.questionId) : null;
    seen.add(attempt.questionId);
    unawaited(ref
        .read(attemptMetaStoreProvider)
        .put(attempt.id, prompt: PromptLevel.independent));
    if (!_behavioralAllowed) return;
    unawaited(_repo.record(TelemetryEvent(
      type: TelemetryEventType.answer,
      at: attempt.attemptedAt,
      studentId: attempt.studentId,
      sessionId: sessionId,
      questionId: attempt.questionId,
      data: {
        'correct': attempt.correct,
        'latencyMs': attempt.durationMs,
        'tryIndex': tryIndex,
        'prompt': PromptLevel.independent.name,
        'context': TrialContext.app.name,
        'source': TrialSource.game.name,
        'stimulus': StimulusLevel.normal.name,
        'module': attempt.skill,
        'category': attempt.category,
        if (novel != null) 'novel': novel,
      },
    )));
  }

  /// Öğretmen, motorun bir oturum hakkındaki tespitini doğrular.
  Future<void> labelSession({
    required String studentId,
    required String sessionId,
    required bool agrees,
  }) async {
    await _repo.record(TelemetryEvent(
      type: TelemetryEventType.teacherLabel,
      at: DateTime.now(),
      studentId: studentId,
      sessionId: 'label',
      data: {'target': sessionId, 'agrees': agrees},
    ));
    await _repo.flush(studentId);
    ref.read(analyticsRefreshProvider.notifier).bump();
  }

  void onBreakTaken() {
    if (!state.active) return;
    _record(TelemetryEventType.breakTaken);
    _detector?.resetShortTerm();
    _policy?.onBreakTaken();
    state = state.copyWith(
      breakVisible: false,
      assessment: OverloadAssessment.calm,
    );
  }

  /// Oturum bitince ya da çocuk erken çıkınca çağrılır. [sessionId]
  /// verilirse yalnızca o oturum hâlâ etkinse kapatılır.
  void endSession({required bool completed, String? sessionId}) {
    if (!state.active) return;
    if (sessionId != null && sessionId != state.sessionId) return;
    _record(
      completed ? TelemetryEventType.sessionEnd : TelemetryEventType.earlyExit,
      data: {
        'category': _category,
        'finalStimulus': state.stimulus.name,
      },
    );
    state = const LiveEngineState();
    _detector = null;
    _policy = null;
    ref.read(analyticsRefreshProvider.notifier).bump();
  }

  void _observe(
    TelemetryEvent event, {
    bool? answerCorrect,
    int? latencyMs,
  }) {
    final detector = _detector;
    final policy = _policy;
    if (detector == null || policy == null) return;
    final assessment = detector.add(event);
    final decision = policy.update(
      assessment: assessment,
      now: event.at,
      answerCorrect: answerCorrect,
      latencyMs: latencyMs,
    );
    if (decision.changed) {
      _record(
        TelemetryEventType.adaptation,
        questionId: state.questionId,
        data: {
          'to': decision.stimulus.name,
          'escalated': decision.stimulus.index > state.stimulus.index,
          'score': assessment.score,
          'signals': [for (final s in assessment.signals) s.name],
        },
      );
    }
    final showBreak = decision.offerBreak && !state.breakVisible;
    if (showBreak) _record(TelemetryEventType.breakShown);
    state = state.copyWith(
      decision: decision,
      assessment: assessment,
      breakVisible: state.breakVisible || showBreak,
    );
  }

  TelemetryEvent _record(
    TelemetryEventType type, {
    String? questionId,
    Map<String, Object?> data = const {},
  }) {
    final event = TelemetryEvent(
      type: type,
      at: DateTime.now(),
      studentId: state.studentId,
      sessionId: state.sessionId,
      questionId: questionId,
      data: data,
    );
    if (_behavioralAllowed) unawaited(_repo.record(event));
    return event;
  }
}

final liveEngineProvider =
    NotifierProvider<LiveEngineNotifier, LiveEngineState>(
  LiveEngineNotifier.new,
);

/// Öğretmen paneli göstergeleri (son 14 gün).
final engineIndicatorsProvider =
    Provider.family<EngineIndicators, String>((ref, studentId) {
  ref.watch(analyticsRefreshProvider);
  final attempts =
      ref.watch(activityAttemptRepositoryProvider).forStudent(studentId);
  final events = ref.watch(telemetryRepositoryProvider).forStudent(studentId);
  return const IndicatorEngine().compute(attempts: attempts, events: events);
});

/// Sonraki seans önerisi.
final sessionPlanProvider =
    Provider.family<SessionPlan, String>((ref, studentId) {
  ref.watch(analyticsRefreshProvider);
  final attempts =
      ref.watch(activityAttemptRepositoryProvider).forStudent(studentId);
  return const SessionPlanner().plan(
    attempts: attempts,
    indicators: ref.watch(engineIndicatorsProvider(studentId)),
    approved: ref.watch(approvedSkillTiersProvider(studentId)),
    levelSuggestions: ref.watch(levelSuggestionsProvider(studentId)),
  );
});

/// Ortak deneme formatında tüm denemeler (tüm modüller).
final trialsProvider = Provider.family<List<Trial>, String>((ref, studentId) {
  ref.watch(analyticsRefreshProvider);
  return TrialBuilder.build(
    // Giriş değerlendirmesi öğretim değildir; aşama hesabına girmez.
    attempts: [
      for (final a
          in ref.watch(activityAttemptRepositoryProvider).forStudent(studentId))
        if (!isPlacementAttempt(a)) a,
    ],
    events: ref.watch(telemetryRepositoryProvider).forStudent(studentId),
  );
});

final bepCriteriaStoreProvider = Provider<BepCriteriaStore>((ref) {
  return BepCriteriaStore(ref.watch(sharedPreferencesProvider));
});

/// Öğretmen ölçüt girdiğinde artırılır.
final bepCriteriaRefreshProvider =
    NotifierProvider<BepCriteriaRefreshNotifier, int>(
  BepCriteriaRefreshNotifier.new,
);

class BepCriteriaRefreshNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Her beceri alanının öğrenme aşaması (öğretmenin ölçütüyle).
final skillPhasesProvider =
    Provider.family<List<SkillPhaseStatus>, String>((ref, studentId) {
  ref.watch(bepCriteriaRefreshProvider);
  return const SkillPhaseEngine().evaluateAll(
    ref.watch(trialsProvider(studentId)),
    overrides: ref.watch(bepCriteriaStoreProvider).overrides(studentId),
  );
});

/// BEP hedefi başına ortak metrikler (son 30 gün).
final goalMetricsProvider =
    Provider.family<List<GoalMetrics>, String>((ref, studentId) {
  return GoalMetricsBuilder.build(
    trials: ref.watch(trialsProvider(studentId)),
    phases: ref.watch(skillPhasesProvider(studentId)),
  );
});

/// Motor tespitleri ve öğretmen etiketleri.
final validationProvider =
    Provider.family<ValidationSummary, String>((ref, studentId) {
  ref.watch(analyticsRefreshProvider);
  return ValidationBuilder.build(
    ref.watch(telemetryRepositoryProvider).forStudent(studentId),
  );
});
