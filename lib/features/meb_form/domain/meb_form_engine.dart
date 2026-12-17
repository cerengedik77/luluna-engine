import '../../engine/domain/trial.dart';
import 'meb_form_models.dart';
import 'meb_osb_form.dart';

/// Uygulamadaki etkinlik kategorisi → formdaki hedef kodları.
///
/// Yalnızca tablette gözlenebilen, cevabı uygulamanın doğru/yanlış olarak
/// kaydedebildiği hedefler buradadır. Diğer hedefler öğretmen ya da aile
/// gözlemiyle işaretlenir.
const mebGoalsByCategory = <String, List<String>>{
  'categorization': ['1.1.1'],
  'patternComplete': ['1.1.2', '6.2.3'],
  'oddOne': ['1.1.3'],
  'puzzle': ['1.1.4'],
  'match': ['1.1.5'],
  'flash': ['1.1.5'],
  'coloring': ['1.4.2'],
  'straightLine': ['1.4.3'],
  'wavyLine': ['1.4.3'],
  'connectDots': ['1.4.3'],
  'aac': ['2.6.1'],
  'communication': ['3.1.2'],
  'emotion': ['3.2.1'],
  'alphabetical': ['4.2.1'],
  'five_w1h': ['4.6.4'],
  'concepts': ['5.1.2'],
  'rhythmic_counting': ['5.3.1'],
  'number_recognition': ['5.3.3'],
  'digit': ['5.3.6'],
  'number_ordering': ['5.3.7'],
  'fractions': ['5.4.1'],
  'addition': ['5.5.1'],
  'subtraction': ['5.5.2'],
  'shape': ['5.6.1'],
  'dataRead': ['5.8.1'],
  'tally': ['5.8.1'],
};

/// Bir hedefe kanıt sağlayan kategoriler.
List<String> categoriesForGoal(String code) => [
      for (final e in mebGoalsByCategory.entries)
        if (e.value.contains(code)) e.key,
    ];

/// Formun tüm hedefleri, koda göre.
final Map<String, MebGoal> mebGoalByCode = {
  for (final m in mebOsbForm)
    for (final g in m.goals) g.code: g,
};

MebModule mebModuleOf(String code) =>
    mebOsbForm.firstWhere((m) => m.no == int.parse(code.split('.').first));

MebSection mebSectionOf(String code) {
  final parts = code.split('.');
  return mebModuleOf(code)
      .sections
      .firstWhere((s) => s.no == int.parse(parts[1]));
}

/// Elle girilen işaret (öğretmen ya da aile).
class MebManualMark {
  const MebManualMark(this.mark, this.source, this.date, {this.note = ''});
  final MebMark mark;
  final MebMarkSource source;
  final DateTime date;
  final String note;
}

abstract final class MebFormEngine {
  /// Uygulama verisinden bir hedefin sonucu.
  ///
  /// Kural (formdaki ölçütle aynı dil): ilgili etkinliklerdeki son 4 ilk
  /// denemeden en az 3'ü (3/4) ya da 4'ü (%100) **bağımsız** doğru ise "+".
  /// İpucuyla gelen doğru, MEB performans kaydında olduğu gibi "+" sayılmaz.
  /// 4'ten az deneme varsa sonuç verilmez.
  static MebGoalResult fromTrials(
    MebGoal goal,
    List<Trial> trials, {
    DateTime? until,
  }) {
    final cats = categoriesForGoal(goal.code).toSet();
    if (cats.isEmpty) {
      return MebGoalResult(
        goal: goal,
        mark: null,
        source: null,
        evidence: 'Tabletle ölçülmüyor; gözlemle işaretlenir.',
      );
    }
    final first = [
      for (final t in trials)
        if (cats.contains(t.category) &&
            t.isFirstTry &&
            (until == null || !t.at.isAfter(until)))
          t,
    ]..sort((a, b) => a.at.compareTo(b.at));
    if (first.length < 4) {
      return MebGoalResult(
        goal: goal,
        mark: null,
        source: null,
        evidence: first.isEmpty
            ? 'Henüz deneme yok.'
            : 'Yetersiz veri: ${first.length}/4 deneme.',
      );
    }
    final last = first.sublist(first.length - 4);
    final ok = last.where((t) => t.isIndependentCorrect).length;
    final codes = [
      for (final t in last) t.correct ? mebPromptCode(t.prompt) : '−',
    ];
    final mark =
        ok >= goal.criterion.requiredOfFour ? MebMark.plus : MebMark.minus;
    return MebGoalResult(
      goal: goal,
      mark: mark,
      source: MebMarkSource.app,
      evidence:
          'Son 4 deneme: ${codes.join(' ')} → $ok/4 bağımsız '
          '(ölçüt ${goal.criterion.label})',
      date: last.last.at,
      promptCodes: codes,
    );
  }

  /// Formun tamamı için geçerli sonuçlar.
  ///
  /// Öncelik: öğretmen işareti > uygulama verisi > aile gözlemi.
  static List<MebGoalResult> evaluate({
    required List<Trial> trials,
    Map<String, MebManualMark> teacher = const {},
    Map<String, MebManualMark> family = const {},
  }) {
    final out = <MebGoalResult>[];
    for (final goal in mebGoalByCode.values) {
      final t = teacher[goal.code];
      if (t != null) {
        out.add(MebGoalResult(
          goal: goal,
          mark: t.mark,
          source: MebMarkSource.teacher,
          evidence: t.note.isEmpty ? 'Öğretmen gözlemi' : t.note,
          date: t.date,
        ));
        continue;
      }
      final app = fromTrials(goal, trials);
      if (app.assessed) {
        out.add(app);
        continue;
      }
      final f = family[goal.code];
      if (f != null) {
        out.add(MebGoalResult(
          goal: goal,
          mark: f.mark,
          source: MebMarkSource.family,
          evidence: f.note.isEmpty ? 'Aile gözlemi (giriş)' : f.note,
          date: f.date,
        ));
        continue;
      }
      out.add(app);
    }
    return out;
  }

  /// Formun son sayfasındaki "Modül Önerileri": değerlendirilmiş hedeflerinden
  /// en az biri "−" olan modüller.
  static List<MebModule> suggestedModules(List<MebGoalResult> results) {
    final minus = {
      for (final r in results)
        if (r.mark == MebMark.minus) r.goal.moduleNo,
    };
    return [
      for (final m in mebOsbForm)
        if (minus.contains(m.no)) m,
    ];
  }

  /// Dönem sonu performans tablosu: hedef × ay "+/−" (uygulama verisi).
  ///
  /// Her ay için o ayın sonuna kadarki son 4 deneme değerlendirilir; o ay hiç
  /// deneme yoksa boş bırakılır.
  static Map<String, List<MebMark?>> monthlyGrid(
    List<Trial> trials,
    List<DateTime> monthStarts,
  ) {
    final grid = <String, List<MebMark?>>{};
    for (final code in {for (final v in mebGoalsByCategory.values) ...v}) {
      final goal = mebGoalByCode[code];
      if (goal == null) continue;
      final cats = categoriesForGoal(code).toSet();
      final row = <MebMark?>[];
      var any = false;
      for (final start in monthStarts) {
        final end = DateTime(start.year, start.month + 1);
        final inMonth = trials.any((t) =>
            cats.contains(t.category) &&
            !t.at.isBefore(start) &&
            t.at.isBefore(end));
        if (!inMonth) {
          row.add(null);
          continue;
        }
        final r = fromTrials(
          goal,
          trials,
          until: end.subtract(const Duration(milliseconds: 1)),
        );
        row.add(r.mark);
        if (r.mark != null) any = true;
      }
      if (any) grid[code] = row;
    }
    return grid;
  }
}
