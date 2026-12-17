import '../../education/domain/activity_models.dart';
import 'skill_map.dart';
import 'telemetry_event.dart';

/// Cevaptan önce alınan destek: özel eğitimin standart ipucu hiyerarşisi,
/// en azdan en çoğa. Motorun temel ölçüsü bağımsız doğrudur; desteğin zamanla
/// azalması ilerleme demektir.
enum PromptLevel {
  /// Destek yok.
  independent('bağımsız'),

  /// Jest veya işaretle yönlendirme.
  gestural('jest/işaret ile'),

  /// Sözel ipucu. Uygulamada: çocuk yönergeyi tekrar dinledi.
  verbal('sözel ipucuyla'),

  /// Görsel ipucu. Uygulamada: bekleme süresi dolunca doğru şık işaretlendi.
  visual('görsel ipucuyla'),

  /// Model olma (yetişkin gösterir). Eski kayıtlardaki `hint` buraya düşer.
  model('model olarak'),

  /// Fiziksel yardım.
  physical('fiziksel yardımla');

  const PromptLevel(this.label);
  final String label;

  bool get isIndependent => this == independent;

  /// Deneme formatı v1 adları (`none`, `replay`, `hint`) da okunur.
  static PromptLevel parse(Object? raw) => switch (raw) {
        'none' => independent,
        'replay' => verbal,
        'hint' => model,
        _ => PromptLevel.values.asNameMap()[raw] ?? independent,
      };
}

/// Denemenin gerçekleştiği ortam.
enum TrialContext {
  app('Uygulama'),
  home('Ev'),
  classroom('Sınıf'),
  community('Toplum'),
  glasses('Gözlük');

  const TrialContext(this.label);
  final String label;

  static TrialContext parse(Object? raw) =>
      TrialContext.values.asNameMap()[raw] ?? app;
}

/// Denemeyi kaydeden kaynak.
enum TrialSource {
  game('Oyun'),
  teacherObservation('Öğretmen gözlemi'),
  parentObservation('Veli gözlemi'),
  device('Cihaz');

  const TrialSource(this.label);
  final String label;

  static TrialSource parse(Object? raw) =>
      TrialSource.values.asNameMap()[raw] ?? game;
}

/// LuLuna'nın ortak deneme formatı (v2): her kaynağın her cevabı.
///
/// Oyun, öğretmen gözlemi ya da ileride gözlük; hepsi bu formatta kaydedilir
/// ve motor kaynağa bakmadan aynı şekilde okur.
class Trial {
  const Trial({
    required this.studentId,
    required this.skill,
    required this.category,
    required this.questionId,
    required this.sessionKey,
    required this.at,
    required this.correct,
    required this.tryIndex,
    required this.prompt,
    required this.novel,
    this.latencyMs,
    this.stimulus,
    this.skillId,
    this.goalId,
    this.context = TrialContext.app,
    this.source = TrialSource.game,
    this.stepId,
  });

  final String studentId;
  final String skill;
  final String category;
  final String questionId;

  /// Oturum: cihazdaki olay kaydından; yoksa alan + gün.
  final String sessionKey;
  final DateTime at;
  final bool correct;
  final int tryIndex;
  final PromptLevel prompt;

  /// Çocuk bu soruyu ilk kez mi görüyor.
  final bool novel;
  final int? latencyMs;

  /// O andaki ekran uyaran düzeyi (normal, reduced, minimal).
  final String? stimulus;

  /// Beceri haritasındaki beceri (ör. `mat.toplama`). Çözülemezse boş.
  final String? skillId;

  /// Beceri haritasındaki hedef (ör. `mat.toplama.h1`).
  final String? goalId;

  final TrialContext context;
  final TrialSource source;

  /// Rutin içindeki adım (ör. `brush`).
  final String? stepId;

  bool get isFirstTry => tryIndex == 1;

  /// Motorun temel ölçüsü: ilk denemede, desteksiz doğru.
  bool get isIndependentCorrect =>
      isFirstTry && correct && prompt.isIndependent;
}

/// Denemeleri (buluta senkronlanan kanonik kayıt) cihazdaki olaylarla
/// zenginleştirip ortak formatta deneme listesi üretir.
abstract final class TrialBuilder {
  /// Bir deneme ile cevap olayının aynı cevap sayılması için en fazla fark.
  static const matchWindow = Duration(seconds: 5);

  static List<Trial> build({
    required List<ActivityAttempt> attempts,
    List<TelemetryEvent> events = const [],
    SkillMap? skillMap,
  }) {
    final map = skillMap ?? SkillMap.v1;
    final sorted = [...attempts]
      ..sort((a, b) => a.attemptedAt.compareTo(b.attemptedAt));

    final answersByQuestion = <String, List<TelemetryEvent>>{};
    for (final e in events) {
      if (e.type != TelemetryEventType.answer) continue;
      final q = e.questionId;
      if (q == null || q.isEmpty) continue;
      answersByQuestion.putIfAbsent(q, () => []).add(e);
    }
    final used = <TelemetryEvent>{};

    final seen = <String>{};
    final trials = <Trial>[];
    String? lastKey;
    var tryIndex = 0;

    for (final a in sorted) {
      final match = _match(answersByQuestion[a.questionId], a, used);
      if (match != null) used.add(match);

      final day = _day(a.attemptedAt);
      final sessionKey = match?.sessionId.isNotEmpty == true
          ? match!.sessionId
          : 'day_${a.skill}_${a.category}_$day';

      // Aynı oturumda aynı sorunun art arda denemeleri tek gösterimdir.
      final presentation = '$sessionKey|${a.questionId}';
      tryIndex = presentation == lastKey ? tryIndex + 1 : 1;
      lastKey = presentation;

      final novel = !seen.contains(a.questionId);
      if (a.questionId.isNotEmpty) seen.add(a.questionId);

      final data = match?.data ?? const <String, Object?>{};
      final stepId = data['step'] as String?;
      final explicitGoal = data['goalId'] as String?;
      final node = explicitGoal != null
          ? map.skillOfGoal(explicitGoal)
          : map.resolve(
              category: a.category,
              questionId: a.questionId,
              stepId: stepId,
            );

      trials.add(Trial(
        studentId: a.studentId,
        skill: a.skill,
        category: a.category,
        questionId: a.questionId,
        sessionKey: sessionKey,
        at: a.attemptedAt,
        correct: a.correct,
        tryIndex: match?.tryIndex ?? tryIndex,
        prompt: match == null ? PromptLevel.independent : _prompt(match),
        novel: tryIndex == 1 && novel,
        latencyMs: a.durationMs ?? match?.latencyMs,
        stimulus: data['stimulus'] as String?,
        skillId: node?.id,
        goalId: explicitGoal ?? node?.primaryGoal.id,
        context: TrialContext.parse(data['context']),
        source: TrialSource.parse(data['source']),
        stepId: stepId,
      ));
    }
    return trials;
  }

  static PromptLevel _prompt(TelemetryEvent e) {
    final explicit = e.data['prompt'];
    if (explicit != null) return PromptLevel.parse(explicit);
    return e.replaysBefore > 0 ? PromptLevel.verbal : PromptLevel.independent;
  }

  static TelemetryEvent? _match(
    List<TelemetryEvent>? candidates,
    ActivityAttempt a,
    Set<TelemetryEvent> used,
  ) {
    if (candidates == null) return null;
    TelemetryEvent? best;
    var bestGap = matchWindow.inMilliseconds + 1;
    for (final e in candidates) {
      if (used.contains(e)) continue;
      if (e.correct != null && e.correct != a.correct) continue;
      final gap = e.at.difference(a.attemptedAt).inMilliseconds.abs();
      if (gap < bestGap) {
        best = e;
        bestGap = gap;
      }
    }
    return best;
  }

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
}
