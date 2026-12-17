import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/features/engine/domain/trial.dart';
import 'package:luluna/features/meb_form/domain/meb_form_engine.dart';
import 'package:luluna/features/meb_form/domain/meb_form_models.dart';
import 'package:luluna/features/meb_form/domain/meb_osb_form.dart';

Trial _t(String cat, int i, PromptLevel p, {bool correct = true}) => Trial(
      studentId: 'kid',
      skill: 'mathematics',
      category: cat,
      questionId: '$cat$i',
      sessionKey: 's$i',
      at: DateTime(2026, 12, 1).add(Duration(minutes: i)),
      correct: correct,
      tryIndex: 1,
      prompt: p,
      novel: false,
      latencyMs: 2000,
    );

void main() {
  test('form: 10 modül, kodlar benzersiz, eşlemeler geçerli', () {
    expect(mebOsbForm, hasLength(10));
    expect(mebGoalByCode.length, mebOsbFormGoalCount);
    for (final codes in mebGoalsByCategory.values) {
      for (final c in codes) {
        expect(mebGoalByCode.containsKey(c), isTrue, reason: c);
      }
    }
    expect(mebGoalByCode['3.2.1']!.text, 'Duyguları tanır.');
    expect(mebGoalByCode['5.3.3']!.criterion, MebCriterion.all);
  });

  test('3/4 ölçüt: son 4 denemede 3 bağımsız doğru → +', () {
    final goal = mebGoalByCode['1.1.1']!; // Nesne resimlerini gruplar. 3/4
    final trials = [
      _t('categorization', 1, PromptLevel.independent),
      _t('categorization', 2, PromptLevel.visual),
      _t('categorization', 3, PromptLevel.independent),
      _t('categorization', 4, PromptLevel.independent),
    ];
    final r = MebFormEngine.fromTrials(goal, trials);
    expect(r.mark, MebMark.plus);
    expect(r.promptCodes, ['B', 'Gİ', 'B', 'B']);
  });

  test('%100 ölçüt: ipuculu doğru + sayılmaz', () {
    final goal = mebGoalByCode['5.3.3']!;
    final trials = [
      for (var i = 0; i < 3; i++)
        _t('number_recognition', i, PromptLevel.independent),
      _t('number_recognition', 9, PromptLevel.verbal),
    ];
    expect(MebFormEngine.fromTrials(goal, trials).mark, MebMark.minus);
  });

  test('4 denemeden azsa sonuç yok; öğretmen işareti önce gelir', () {
    final trials = [_t('addition', 1, PromptLevel.independent)];
    final goal = mebGoalByCode['5.5.1']!;
    expect(MebFormEngine.fromTrials(goal, trials).mark, isNull);
    final all = MebFormEngine.evaluate(
      trials: trials,
      teacher: {
        '5.5.1': MebManualMark(
          MebMark.plus,
          MebMarkSource.teacher,
          DateTime(2026, 12, 2),
        ),
      },
      family: {
        '3.1.1': MebManualMark(
          MebMark.minus,
          MebMarkSource.family,
          DateTime(2026, 12, 2),
        ),
      },
    );
    final byCode = {for (final r in all) r.goal.code: r};
    expect(byCode['5.5.1']!.source, MebMarkSource.teacher);
    expect(byCode['3.1.1']!.mark, MebMark.minus);
    final modules = MebFormEngine.suggestedModules(all);
    expect(modules.map((m) => m.no), [3]);
  });

  test('aylık tablo yalnızca verisi olan hedefleri içerir', () {
    final trials = [
      for (var i = 0; i < 4; i++)
        _t('addition', i, PromptLevel.independent),
    ];
    final grid = MebFormEngine.monthlyGrid(
      trials,
      [DateTime(2026, 11), DateTime(2026, 12)],
    );
    expect(grid.keys, ['5.5.1']);
    expect(grid['5.5.1'], [null, MebMark.plus]);
  });
}
