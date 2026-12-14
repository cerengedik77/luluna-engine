import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/engine/domain/skill_phase.dart';
import 'package:luluna/features/engine/domain/telemetry_event.dart';
import 'package:luluna/features/engine/domain/trial.dart';
import 'package:luluna/features/engine/domain/validation.dart';

final _t0 = DateTime(2026, 12, 1, 10);

/// Bir oturum: [n] ilk deneme, ilk [ok] tanesi bağımsız doğru.
List<Trial> _session(
  String key,
  DateTime start, {
  int n = 10,
  required int ok,
  int latencyMs = 4000,
  bool novel = false,
  String prefix = 'q',
}) {
  return [
    for (var i = 0; i < n; i++)
      Trial(
        studentId: 'kid',
        skill: 'mathematics',
        category: 'addition',
        questionId: '$prefix$key$i',
        sessionKey: key,
        at: start.add(Duration(seconds: 20 * i)),
        correct: i < ok,
        tryIndex: 1,
        prompt: PromptLevel.independent,
        novel: novel,
        latencyMs: latencyMs,
      ),
  ];
}

ActivityAttempt _attempt(
  String id,
  String q,
  DateTime at, {
  required bool correct,
}) =>
    ActivityAttempt(
      id: id,
      studentId: 'kid',
      skill: 'mathematics',
      category: 'addition',
      difficulty: 'easy',
      questionId: q,
      givenAnswer: 'x',
      correct: correct,
      attemptedAt: at,
      durationMs: 3000,
    );

void main() {
  group('TrialBuilder', () {
    test('denemeler olaylarla eşleşir; ipucu ve oturum taşınır', () {
      final attempts = [
        _attempt('a1', 'q1', _t0, correct: false),
        _attempt('a2', 'q1', _t0.add(const Duration(seconds: 5)),
            correct: true),
        _attempt('a3', 'q2', _t0.add(const Duration(seconds: 20)),
            correct: true),
      ];
      final events = [
        TelemetryEvent(
          type: TelemetryEventType.answer,
          at: _t0.add(const Duration(milliseconds: 40)),
          studentId: 'kid',
          sessionId: 'es_1',
          questionId: 'q1',
          data: const {'correct': false, 'tryIndex': 1, 'prompt': 'none'},
        ),
        TelemetryEvent(
          type: TelemetryEventType.answer,
          at: _t0.add(const Duration(seconds: 5, milliseconds: 30)),
          studentId: 'kid',
          sessionId: 'es_1',
          questionId: 'q1',
          data: const {'correct': true, 'tryIndex': 2, 'prompt': 'hint'},
        ),
      ];
      final trials = TrialBuilder.build(attempts: attempts, events: events);
      expect(trials, hasLength(3));
      expect(trials[0].sessionKey, 'es_1');
      expect(trials[0].isFirstTry, isTrue);
      expect(trials[0].novel, isTrue);
      expect(trials[1].tryIndex, 2);
      expect(trials[1].prompt, PromptLevel.model);
      expect(trials[1].isIndependentCorrect, isFalse);
      // Olayı olmayan deneme gün bazlı oturuma düşer.
      expect(trials[2].sessionKey, startsWith('day_mathematics_addition_'));
      expect(trials[2].isIndependentCorrect, isTrue);
    });

    test('aynı soru daha önce görüldüyse yeni sayılmaz', () {
      final trials = TrialBuilder.build(attempts: [
        _attempt('a1', 'q1', _t0, correct: true),
        _attempt('a2', 'q1', _t0.add(const Duration(days: 2)), correct: true),
      ]);
      expect(trials[0].novel, isTrue);
      expect(trials[1].novel, isFalse);
    });
  });

  group('SkillPhaseEngine', () {
    const engine = SkillPhaseEngine();

    test('az denemeli oturum sayılmaz', () {
      final s = engine.evaluate(_session('s1', _t0, n: 3, ok: 3));
      expect(s.sessionCount, 0);
      expect(s.phase, LearningPhase.acquisition);
    });

    test('3 oturum üst üste %80 bağımsız doğru → akıcılık', () {
      final trials = [
        ..._session('s1', _t0, ok: 8),
        ..._session('s2', _t0.add(const Duration(days: 1)), ok: 9),
        ..._session('s3', _t0.add(const Duration(days: 2)), ok: 8),
      ];
      final s = engine.evaluate(trials, now: _t0.add(const Duration(days: 3)));
      expect(s.phase, LearningPhase.fluency);
      expect(s.fluencyTargetMs, 3000);
    });

    test('seri bozulursa edinimde kalır', () {
      final trials = [
        ..._session('s1', _t0, ok: 8),
        ..._session('s2', _t0.add(const Duration(days: 1)), ok: 5),
        ..._session('s3', _t0.add(const Duration(days: 2)), ok: 8),
      ];
      final s = engine.evaluate(trials);
      expect(s.phase, LearningPhase.acquisition);
      expect(s.progress, startsWith('1 / 3'));
    });

    test('tam yol: akıcılık, kalıcılık ve genelleme tamamlanır', () {
      final d = (int n) => _t0.add(Duration(days: n));
      final trials = [
        ..._session('a1', d(0), ok: 9),
        ..._session('a2', d(1), ok: 9),
        ..._session('a3', d(2), ok: 9),
        // Akıcılık: %90 ve hedef süre (3000 ms) altında.
        ..._session('f1', d(3), ok: 10, latencyMs: 2500),
        ..._session('f2', d(4), ok: 10, latencyMs: 2500),
        // Erken kontrol sayılmaz.
        ..._session('m0', d(5), ok: 2),
        // 3 gün sonra kalıcılık kontrolü.
        ..._session('m1', d(8), ok: 9),
        // Yeni örneklerde genelleme.
        ..._session('g1', d(9), ok: 5, n: 6, novel: true, prefix: 'n'),
      ];
      final s = engine.evaluate(trials, now: d(10));
      expect(s.phase, LearningPhase.generalization);
      expect(s.completed, isTrue);
    });

    test('kalıcılık kontrolü geçilemezse akıcılığa döner', () {
      final d = (int n) => _t0.add(Duration(days: n));
      final trials = [
        ..._session('a1', d(0), ok: 9),
        ..._session('a2', d(1), ok: 9),
        ..._session('a3', d(2), ok: 9),
        ..._session('f1', d(3), ok: 10, latencyMs: 2500),
        ..._session('f2', d(4), ok: 10, latencyMs: 2500),
        ..._session('m1', d(9), ok: 4),
      ];
      final s = engine.evaluate(trials, now: d(10));
      expect(s.phase, LearningPhase.fluency);
      expect(s.maintenanceFailed, isTrue);
    });

    test('kalıcılık beklenirken kontrol tarihi verilir', () {
      final d = (int n) => _t0.add(Duration(days: n));
      final trials = [
        ..._session('a1', d(0), ok: 9),
        ..._session('a2', d(1), ok: 9),
        ..._session('a3', d(2), ok: 9),
        ..._session('f1', d(3), ok: 10, latencyMs: 2500),
        ..._session('f2', d(4), ok: 10, latencyMs: 2500),
      ];
      final s = engine.evaluate(trials, now: d(5));
      expect(s.phase, LearningPhase.maintenance);
      expect(s.maintenanceDue, d(4).add(const Duration(days: 3)));
      expect(s.progress, contains('Kontrol tarihi'));
    });
  });

  group('ValidationBuilder', () {
    TelemetryEvent ev(
      TelemetryEventType t,
      String session,
      int min, [
      Map<String, Object?> data = const {},
    ]) =>
        TelemetryEvent(
          type: t,
          at: _t0.add(Duration(minutes: min)),
          studentId: 'kid',
          sessionId: session,
          data: data,
        );

    test('tespitler ve uyum oranı', () {
      final events = [
        ev(TelemetryEventType.sessionStart, 's1', 0, {'category': 'addition'}),
        ev(TelemetryEventType.adaptation, 's1', 2,
            {'escalated': true, 'signals': ['errorBurst']}),
        ev(TelemetryEventType.sessionEnd, 's1', 5),
        ev(TelemetryEventType.sessionStart, 's2', 10),
        ev(TelemetryEventType.earlyExit, 's2', 12),
        ev(TelemetryEventType.sessionStart, 's3', 20),
        ev(TelemetryEventType.teacherLabel, 'label', 30,
            {'target': 's1', 'agrees': true}),
        ev(TelemetryEventType.teacherLabel, 'label', 31,
            {'target': 's2', 'agrees': false}),
      ];
      final v = ValidationBuilder.build(events);
      expect(v.verdicts, hasLength(2)); // s3 bitmedi
      final s1 = v.verdicts.firstWhere((e) => e.sessionId == 's1');
      expect(s1.overload, isTrue);
      expect(s1.signals, ['errorBurst']);
      expect(s1.category, 'addition');
      expect(v.agreement, 0.5);
      expect(v.unlabeled, isEmpty);
    });
  });
}
