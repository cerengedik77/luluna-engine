import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers.dart';
import '../../analytics/presentation/analytics_refresh.dart';
import '../../education/domain/activity_models.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../data/telemetry_repository.dart';
import '../domain/adaptation_policy.dart';
import '../domain/engine_stats.dart';
import '../domain/indicators.dart';
import '../domain/overload_detector.dart';
import '../domain/session_planner.dart';
import '../domain/telemetry_event.dart';

final telemetryRepositoryProvider = Provider<TelemetryRepository>((ref) {
  return TelemetryRepository(ref.watch(sharedPreferencesProvider));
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
  String _category = '';

  @override
  LiveEngineState build() => const LiveEngineState();

  TelemetryRepository get _repo => ref.read(telemetryRepositoryProvider);

  /// Oturum başında çağrılır. [history] çocuğun önceki denemeleri.
  void startSession({
    required String studentId,
    required String category,
    required String skill,
    required String difficulty,
    required List<ActivityAttempt> history,
  }) {
    if (state.active) endSession(completed: false);
    final baseline = PersonalBaseline.fromAttempts(history);
    _detector = OverloadDetector(baseline: baseline);
    _policy = AdaptationPolicy(baseline: baseline);
    _seenQuestionIds
      ..clear()
      ..addAll(history.map((a) => a.questionId));
    _triesByQuestion.clear();
    _replaysForCurrent = 0;
    _category = category;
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
      },
    );
  }

  void onQuestionShown(String questionId) {
    if (!state.active) return;
    if (questionId != state.questionId) _replaysForCurrent = 0;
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
    final event = _record(
      TelemetryEventType.answer,
      questionId: qid,
      data: {
        'correct': attempt.correct,
        'latencyMs': attempt.durationMs,
        'tryIndex': tryIndex,
        'replays': _replaysForCurrent,
        'category': attempt.category,
        if (novel != null) 'novel': novel,
      },
    );
    _seenQuestionIds.add(qid);
    _observe(
      event,
      answerCorrect: attempt.correct,
      latencyMs: attempt.durationMs,
    );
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

  /// Oturum bitince ya da çocuk erken çıkınca çağrılır.
  void endSession({required bool completed}) {
    if (!state.active) return;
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
    unawaited(_repo.record(event));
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
