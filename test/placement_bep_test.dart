import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/engine/domain/bep_metrics.dart';
import 'package:luluna/features/engine/domain/skill_map.dart';
import 'package:luluna/features/engine/domain/skill_phase.dart';
import 'package:luluna/features/engine/domain/trial.dart';
import 'package:luluna/features/placement/domain/placement.dart';

final _t0 = DateTime(2026, 12, 1, 10);

List<Trial> _session(String key, DateTime start,
    {required int ok, int n = 10, PromptLevel wrongPrompt = PromptLevel.visual}) {
  return [
    for (var i = 0; i < n; i++)
      Trial(
        studentId: 'kid',
        skill: 'mathematics',
        category: 'addition',
        questionId: 'q$key$i',
        sessionKey: key,
        at: start.add(Duration(seconds: 20 * i)),
        // İlk [ok] tanesi bağımsız doğru; kalanı ipucuyla doğru.
        correct: true,
        tryIndex: 1,
        prompt: i < ok ? PromptLevel.independent : wrongPrompt,
        novel: false,
        latencyMs: 3000,
      ),
  ];
}

ActivityAttempt _plc(String cat, SkillTier tier, bool ok, int i) =>
    ActivityAttempt(
      id: 'plc_$cat$i',
      studentId: 'kid',
      skill: 'mathematics',
      category: cat,
      difficulty: tier.name,
      questionId: '${placementQuestionPrefix}x$i',
      givenAnswer: '',
      correct: ok,
      attemptedAt: _t0.add(Duration(seconds: i)),
    );

void main() {
  group('Giriş değerlendirmesi', () {
    const all = {SkillTier.easy, SkillTier.medium, SkillTier.hard};

    test('kolaydan başlar, iki doğruyla bir üste çıkar', () {
      expect(
        PlacementRules.nextTier(asked: {}, correct: {}, available: all),
        SkillTier.easy,
      );
      expect(
        PlacementRules.nextTier(
          asked: {SkillTier.easy: 2},
          correct: {SkillTier.easy: 2},
          available: all,
        ),
        SkillTier.medium,
      );
      expect(
        PlacementRules.nextTier(
          asked: {SkillTier.easy: 2},
          correct: {SkillTier.easy: 1},
          available: all,
        ),
        isNull,
      );
    });

    test('düzey: hiç doğru yoksa temel, kısmi başarıda o basamak', () {
      expect(
        PlacementRules.level(
          asked: {SkillTier.easy: 2},
          correct: {},
        ),
        PlacementLevel.foundation,
      );
      expect(
        PlacementRules.level(
          asked: {SkillTier.easy: 2, SkillTier.medium: 2},
          correct: {SkillTier.easy: 2, SkillTier.medium: 1},
        ),
        PlacementLevel.medium,
      );
      expect(
        PlacementRules.level(
          asked: {SkillTier.easy: 2, SkillTier.medium: 2},
          correct: {SkillTier.easy: 2},
        ),
        PlacementLevel.easy,
      );
      expect(
        PlacementRules.level(
          asked: {
            SkillTier.easy: 2,
            SkillTier.medium: 2,
            SkillTier.hard: 2,
          },
          correct: {
            SkillTier.easy: 2,
            SkillTier.medium: 2,
            SkillTier.hard: 1,
          },
        ),
        PlacementLevel.hard,
      );
    });

    test('kayıtlardan sonuç üretir, oyun kayıtlarını karıştırmaz', () {
      final attempts = [
        _plc('addition', SkillTier.easy, true, 1),
        _plc('addition', SkillTier.easy, true, 2),
        _plc('addition', SkillTier.medium, false, 3),
        _plc('addition', SkillTier.medium, true, 4),
        ActivityAttempt(
          id: 'game1',
          studentId: 'kid',
          skill: 'mathematics',
          category: 'addition',
          difficulty: 'hard',
          questionId: 'math_addition_hard_01',
          givenAnswer: '',
          correct: true,
          attemptedAt: _t0,
        ),
      ];
      final r = PlacementRules.fromAttempts(attempts);
      expect(r, hasLength(1));
      expect(r.single.level, PlacementLevel.medium);
      expect(r.single.detail,
          "Kolay sorularda 2'de 2 doğru · Orta sorularda 2'de 1 doğru");
    });
  });

  group('BEP metrikleri', () {
    test('öğretmen ölçütü aşama hesabını değiştirir', () {
      final trials = [
        _session('s1', _t0, ok: 7),
        _session('s2', _t0.add(const Duration(days: 1)), ok: 7),
      ].expand((e) => e).toList();
      final def = const SkillPhaseEngine().evaluateAll(trials).single;
      expect(def.criterionMetAt, isNull);
      final loose = const SkillPhaseEngine().evaluateAll(
        trials,
        overrides: {
          'addition':
              const PhaseCriteria().withAcquisition(rate: 0.7, sessions: 2),
        },
      ).single;
      expect(loose.criterionMetAt, isNotNull);
      expect(loose.sessionsToCriterion, 2);
      expect(loose.criterion.acquisitionText,
          'Art arda 2 oturumda %70 yardımsız doğru');
    });

    test('ipucu beklemeden doğru ve en sık ipucu', () {
      final trials = _session('s1', DateTime.now(), ok: 6);
      final phases = const SkillPhaseEngine().evaluateAll(trials);
      final m = GoalMetricsBuilder.build(trials: trials, phases: phases).single;
      expect(m.independentRate, closeTo(0.6, 0.001));
      expect(m.beforePromptRate, closeTo(0.6, 0.001));
      expect(m.mostCommonPrompt, PromptLevel.visual);
      expect(m.meb?.modul, 'Erken Matematik');
      expect(m.responseType, ResponseType.selecting);
    });

    test('duygu tanıma doğrulanmış MEB hedefine bağlı', () {
      expect(mebBySkill['sos.duygu_tanima']?.hedef, '3.2.1 Duyguları tanır.');
    });
  });

  group('Yetişkin gözlemi', () {
    test('son cevaplar ve öncelik sırası', () {
      ActivityAttempt obs(String id, ObservationAnswer a, int sec) =>
          ActivityAttempt(
            id: 'o$id$sec',
            studentId: 'kid',
            skill: 'observation',
            category: observationCategory,
            difficulty: '',
            questionId: '$observationQuestionPrefix$id',
            givenAnswer: a.name,
            correct: a == ObservationAnswer.does,
            attemptedAt: _t0.add(Duration(seconds: sec)),
          );
      final answers = observationsFromAttempts([
        obs('3.2.2', ObservationAnswer.does, 1),
        obs('3.2.2', ObservationAnswer.withHelp, 2),
        obs('8.1.1', ObservationAnswer.notYet, 3),
      ]);
      expect(answers['3.2.2'], ObservationAnswer.withHelp);
      final p = observationPriorities(answers);
      expect(p.map((e) => e.id), ['8.1.1', '3.2.2']);
      // Gözlem kayıtları yoklama sonucuna karışmaz.
      expect(PlacementRules.fromAttempts([obs('8.1.1', ObservationAnswer.does, 1)]),
          isEmpty);
    });
  });
}
