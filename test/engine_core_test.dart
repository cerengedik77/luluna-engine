import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/engine/data/telemetry_repository.dart';
import 'package:luluna/features/engine/domain/adaptation_policy.dart';
import 'package:luluna/features/engine/domain/engine_stats.dart';
import 'package:luluna/features/engine/domain/indicators.dart';
import 'package:luluna/features/engine/domain/overload_detector.dart';
import 'package:luluna/features/engine/domain/session_planner.dart';
import 'package:luluna/features/engine/domain/telemetry_event.dart';
import 'package:luluna/features/engine/presentation/teacher_engine_section.dart';

final _t0 = DateTime(2026, 12, 10, 10);

TelemetryEvent _ev(
  TelemetryEventType type,
  int secondsFromStart, {
  String session = 's1',
  Map<String, Object?> data = const {},
}) {
  return TelemetryEvent(
    type: type,
    at: _t0.add(Duration(seconds: secondsFromStart)),
    studentId: 'kid',
    sessionId: session,
    questionId: 'q',
    data: data,
  );
}

TelemetryEvent _answer(int sec, {required bool correct, int latencyMs = 5000}) =>
    _ev(TelemetryEventType.answer, sec,
        data: {'correct': correct, 'latencyMs': latencyMs, 'tryIndex': 1});

ActivityAttempt _attempt(
  int i, {
  required bool correct,
  String category = 'addition',
  String skill = 'mathematics',
  String? questionId,
  int durationMs = 5000,
  DateTime? at,
}) {
  return ActivityAttempt(
    id: 'a$i',
    studentId: 'kid',
    skill: skill,
    category: category,
    difficulty: 'easy',
    questionId: questionId ?? 'q$i',
    givenAnswer: 'x',
    correct: correct,
    attemptedAt: at ?? _t0.add(Duration(minutes: i)),
    durationMs: durationMs,
  );
}

void main() {
  group('EngineStats', () {
    test('medyan ve MAD', () {
      expect(EngineStats.median([3, 1, 2]), 2);
      expect(EngineStats.median([1, 2, 3, 4]), 2.5);
      expect(EngineStats.median(<int>[]), isNull);
      expect(EngineStats.mad([1, 1, 2, 2, 4, 6, 9]), 1);
    });

    test('kişisel ortalama veri azken varsayılana döner', () {
      final b = PersonalBaseline.fromAttempts([
        for (var i = 0; i < 3; i++) _attempt(i, correct: true),
      ]);
      expect(b.isPersonal, isFalse);
      expect(b.medianLatencyMs, PersonalBaseline.fallback.medianLatencyMs);
    });

    test('kişisel ortalama yeterli veriyle hesaplanır', () {
      final b = PersonalBaseline.fromAttempts([
        for (var i = 0; i < 10; i++)
          _attempt(i, correct: i.isEven, durationMs: 3000 + i * 100),
      ]);
      expect(b.isPersonal, isTrue);
      expect(b.medianLatencyMs, closeTo(3450, 1));
      expect(b.accuracy, 0.5);
    });
  });

  group('OverloadDetector', () {
    test('sakin oyunda sinyal yok', () {
      final d = OverloadDetector();
      d.add(_answer(5, correct: true));
      final a = d.add(_answer(12, correct: true));
      expect(a.level, OverloadLevel.calm);
      expect(a.signals, isEmpty);
    });

    test('3 saniyede 8 dokunma = hızlı dokunma', () {
      final d = OverloadDetector();
      OverloadAssessment? last;
      for (var i = 0; i < 8; i++) {
        last = d.add(TelemetryEvent(
          type: TelemetryEventType.tap,
          at: _t0.add(Duration(milliseconds: 300 * i)),
          studentId: 'kid',
          sessionId: 's1',
        ));
      }
      expect(last!.signals, contains(OverloadSignal.rapidTapping));
      expect(last.level, OverloadLevel.watch);
    });

    test('art arda hata + düşünmeden cevap = yüksek', () {
      final d = OverloadDetector();
      d.add(_answer(1, correct: false, latencyMs: 400));
      d.add(_answer(2, correct: false, latencyMs: 400));
      final a = d.add(_answer(3, correct: false, latencyMs: 400));
      expect(a.signals, contains(OverloadSignal.errorBurst));
      expect(a.signals, contains(OverloadSignal.impulsiveGuessing));
      expect(a.level, OverloadLevel.high);
    });

    test('doğru cevap hata serisini bozar', () {
      final d = OverloadDetector();
      d.add(_answer(1, correct: false));
      d.add(_answer(2, correct: false));
      d.add(_answer(3, correct: true));
      final a = d.add(_answer(4, correct: false));
      expect(a.signals, isNot(contains(OverloadSignal.errorBurst)));
    });

    test('uzun duraksama sinyali', () {
      final d = OverloadDetector();
      final a = d.add(_ev(TelemetryEventType.idle, 30,
          data: {'durationMs': 30000}));
      expect(a.signals, contains(OverloadSignal.freeze));
    });

    test('pencere dışındaki olaylar unutulur', () {
      final d = OverloadDetector();
      d.add(_ev(TelemetryEventType.idle, 0, data: {'durationMs': 30000}));
      final a = d.assess(_t0.add(const Duration(minutes: 5)));
      expect(a.signals, isNot(contains(OverloadSignal.freeze)));
    });
  });

  group('AdaptationPolicy', () {
    const high = OverloadAssessment(
      score: 0.7,
      level: OverloadLevel.high,
      signals: [OverloadSignal.errorBurst],
    );
    const watch = OverloadAssessment(
      score: 0.4,
      level: OverloadLevel.watch,
      signals: [OverloadSignal.rapidTapping],
    );

    test('izleme düzeyi uyaranı azaltır', () {
      final p = AdaptationPolicy();
      final d = p.update(assessment: watch, now: _t0);
      expect(d.stimulus, StimulusLevel.reduced);
      expect(d.changed, isTrue);
      expect(d.offerBreak, isFalse);
    });

    test('yüksek yüklenme tekrarında mola önerilir', () {
      final p = AdaptationPolicy();
      p.update(assessment: high, now: _t0);
      p.update(assessment: OverloadAssessment.calm, now: _t0);
      final d = p.update(
        assessment: high,
        now: _t0.add(const Duration(seconds: 30)),
      );
      expect(d.stimulus, StimulusLevel.minimal);
      expect(d.offerBreak, isTrue);
    });

    test('aynı yüklenme anı her dokunuşta yükseltmez', () {
      final p = AdaptationPolicy();
      p.update(assessment: high, now: _t0);
      final d = p.update(
        assessment: high,
        now: _t0.add(const Duration(seconds: 2)),
      );
      expect(d.stimulus, StimulusLevel.reduced);
    });

    test('sakin ve doğru cevaplarla uyaran normale döner', () {
      final p = AdaptationPolicy();
      p.update(assessment: watch, now: _t0);
      AdaptationDecision d = AdaptationDecision.initial;
      for (var i = 1; i <= 3; i++) {
        d = p.update(
          assessment: OverloadAssessment.calm,
          now: _t0.add(Duration(seconds: 10 * i)),
          answerCorrect: true,
          latencyMs: 3000,
        );
      }
      expect(d.stimulus, StimulusLevel.normal);
    });

    test('hızlı ve doğru seri öğretmene üst seviye işareti verir', () {
      final p = AdaptationPolicy();
      AdaptationDecision d = AdaptationDecision.initial;
      for (var i = 0; i < 5; i++) {
        d = p.update(
          assessment: OverloadAssessment.calm,
          now: _t0.add(Duration(seconds: 10 * i)),
          answerCorrect: true,
          latencyMs: 2000,
        );
      }
      expect(d.challengeReady, isTrue);
      expect(d.stimulus, StimulusLevel.normal);
    });
  });

  group('IndicatorEngine', () {
    final now = _t0.add(const Duration(days: 1));

    test('veri yokken boş göstergeler', () {
      final i = const IndicatorEngine().compute(attempts: [], now: now);
      expect(i.attemptCount, 0);
      expect(i.hasEnoughData, isFalse);
    });

    test('hata oranı, en uzun seri ve sık hata yapılan alan', () {
      final attempts = [
        _attempt(0, correct: true),
        _attempt(1, correct: false, category: 'subtraction'),
        _attempt(2, correct: false, category: 'subtraction'),
        _attempt(3, correct: false, category: 'addition'),
        _attempt(4, correct: true),
      ];
      final i = const IndicatorEngine().compute(attempts: attempts, now: now);
      expect(i.errorRate, closeTo(0.6, 0.001));
      expect(i.longestErrorStreak, 3);
      expect(i.topMissedCategories.first, 'subtraction');
    });

    test('genelleme: yeni ve tanıdık örnekler ayrılır', () {
      final old = _t0.subtract(const Duration(days: 30));
      final attempts = [
        // Önceden görülmüş sorular.
        for (var k = 0; k < 6; k++)
          _attempt(100 + k, correct: true, questionId: 'f$k', at: old),
        // Pencere içinde tanıdık sorular: hepsi doğru.
        for (var k = 0; k < 6; k++)
          _attempt(k, correct: true, questionId: 'f$k'),
        // Pencere içinde yeni sorular: yarısı doğru.
        for (var k = 0; k < 6; k++)
          _attempt(10 + k, correct: k.isEven, questionId: 'n$k'),
      ];
      final i = const IndicatorEngine().compute(attempts: attempts, now: now);
      expect(i.familiarAccuracy, 1.0);
      expect(i.novelAccuracy, 0.5);
      expect(i.generalizationRatio, closeTo(0.5, 0.001));
    });

    test('yönerge takibi denemelerden hesaplanır', () {
      final attempts = [
        _attempt(0, correct: true, questionId: 'a'),
        _attempt(1, correct: false, questionId: 'b'),
        _attempt(2, correct: true, questionId: 'b'),
        _attempt(3, correct: true, questionId: 'c'),
      ];
      final i = const IndicatorEngine().compute(attempts: attempts, now: now);
      expect(i.instructionSample, 3);
      expect(i.instructionFollowingRate, closeTo(2 / 3, 0.001));
    });

    test('cihaz oturumundan süre, duraksama ve dikkat süresi', () {
      final events = [
        _ev(TelemetryEventType.sessionStart, 0),
        _answer(60, correct: true),
        _ev(TelemetryEventType.idle, 120, data: {'durationMs': 30000}),
        _answer(180, correct: true),
        _ev(TelemetryEventType.adaptation, 200, data: {'escalated': true}),
        _ev(TelemetryEventType.breakTaken, 210),
        _ev(TelemetryEventType.sessionEnd, 300),
      ];
      final i = const IndicatorEngine().compute(
        attempts: [_attempt(0, correct: true)],
        events: events,
        now: now,
      );
      expect(i.sessionCount, 1);
      expect(i.activeMinutes, closeTo(4.5, 0.01));
      expect(i.idleMinutes, closeTo(0.5, 0.01));
      expect(i.focusMinutesMedian, closeTo(2, 0.01));
      expect(i.overloadEpisodes, 1);
      expect(i.breaksTaken, 1);
    });
  });

  group('SessionPlanner', () {
    final now = _t0.add(const Duration(days: 1));

    test('zayıf alanı pekiştirme, güçlü alanı ısınma olarak önerir', () {
      final attempts = [
        for (var i = 0; i < 6; i++)
          _attempt(i, correct: true, category: 'addition'),
        for (var i = 0; i < 6; i++)
          _attempt(10 + i, correct: i == 0, category: 'subtraction'),
      ];
      final ind = const IndicatorEngine().compute(attempts: attempts, now: now);
      final plan = const SessionPlanner().plan(
        attempts: attempts,
        indicators: ind,
        now: now,
      );
      expect(plan.items.first.goal, PlanGoal.warmUp);
      expect(plan.items.first.category, 'addition');
      final reinforce =
          plan.items.where((e) => e.goal == PlanGoal.reinforce).toList();
      expect(reinforce.single.category, 'subtraction');
      expect(reinforce.single.area, SkillArea.mathematics);
      expect(plan.suggestedStimulus, StimulusLevel.normal);
    });

    test('veri yetersizse not düşer', () {
      final attempts = [_attempt(0, correct: true)];
      final ind = const IndicatorEngine().compute(attempts: attempts, now: now);
      final plan = const SessionPlanner().plan(
        attempts: attempts,
        indicators: ind,
        now: now,
      );
      expect(plan.isEmpty, isTrue);
      expect(plan.notes, isNotEmpty);
    });
  });

  group('TelemetryRepository', () {
    test('olaylar tamponlanır, oturum sonunda yazılır, sınır korunur', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = TelemetryRepository(prefs, maxEventsPerStudent: 5);
      for (var i = 0; i < 4; i++) {
        await repo.record(_ev(TelemetryEventType.tap, i));
      }
      expect(prefs.getString('engine_telemetry_v1_kid'), isNull);
      expect(repo.forStudent('kid').length, 4);
      await repo.record(_ev(TelemetryEventType.sessionEnd, 10));
      await repo.record(_ev(TelemetryEventType.sessionEnd, 11));
      final fresh = TelemetryRepository(prefs, maxEventsPerStudent: 5);
      expect(fresh.forStudent('kid').length, 5);
      expect(fresh.forStudent('kid').last.type, TelemetryEventType.sessionEnd);
      await fresh.clear('kid');
      expect(fresh.forStudent('kid'), isEmpty);
    });

    test('olay serileştirme gidiş-dönüş', () {
      final e = _answer(5, correct: false, latencyMs: 1200);
      final back = TelemetryEvent.fromMap(e.toMap())!;
      expect(back.type, TelemetryEventType.answer);
      expect(back.correct, isFalse);
      expect(back.latencyMs, 1200);
      expect(back.at, e.at);
    });
  });

  group('Gösterim', () {
    test('bir dakikanın altı saniye olarak yazılır', () {
      expect(EngineFormat.duration(null), '—');
      expect(EngineFormat.duration(0), '0 sn');
      expect(EngineFormat.duration(40 / 60), '40 sn');
      expect(EngineFormat.duration(1.5), '1 dk 30 sn');
      expect(EngineFormat.duration(2), '2 dk');
      expect(EngineFormat.duration(12.4), '12 dk');
    });

    test('çok kısa sürelerde küçük fark eğilim sayılmaz', () {
      const tiny = EngineIndicators(
        windowDays: 14,
        attemptCount: 20,
        reactionEarlyMs: 200,
        reactionLateMs: 680,
      );
      expect(tiny.hasMeaningfulReactionTrend, isTrue);
      const flat = EngineIndicators(
        windowDays: 14,
        attemptCount: 20,
        reactionEarlyMs: 200,
        reactionLateMs: 450,
      );
      expect(flat.hasMeaningfulReactionTrend, isFalse);
      const slower = EngineIndicators(
        windowDays: 14,
        attemptCount: 20,
        reactionEarlyMs: 4000,
        reactionLateMs: 4500,
      );
      expect(slower.hasMeaningfulReactionTrend, isFalse);
    });
  });
}
