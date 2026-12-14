import '../../education/domain/activity_models.dart';
import 'telemetry_event.dart';

/// Cevaptan önce alınan destek.
enum PromptLevel {
  /// Destek yok.
  none('ipucusuz'),

  /// Çocuk yönergeyi tekrar dinledi.
  replay('yönerge tekrarıyla'),

  /// Bekleme süresi dolunca ipucu gösterildi.
  hint('ipuçlu');

  const PromptLevel(this.label);
  final String label;

  static PromptLevel parse(Object? raw) =>
      PromptLevel.values.asNameMap()[raw] ?? PromptLevel.none;
}

/// LuLuna'nın ortak deneme formatı: her modülün her cevabı.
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

  bool get isFirstTry => tryIndex == 1;

  /// Motorun temel ölçüsü: ilk denemede, desteksiz doğru.
  bool get isIndependentCorrect =>
      isFirstTry && correct && prompt == PromptLevel.none;
}

/// Denemeleri (buluta senkronlanan kanonik kayıt) cihazdaki olaylarla
/// zenginleştirip ortak formatta deneme listesi üretir.
abstract final class TrialBuilder {
  /// Bir deneme ile cevap olayının aynı cevap sayılması için en fazla fark.
  static const matchWindow = Duration(seconds: 5);

  static List<Trial> build({
    required List<ActivityAttempt> attempts,
    List<TelemetryEvent> events = const [],
  }) {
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

      trials.add(Trial(
        studentId: a.studentId,
        skill: a.skill,
        category: a.category,
        questionId: a.questionId,
        sessionKey: sessionKey,
        at: a.attemptedAt,
        correct: a.correct,
        tryIndex: match?.tryIndex ?? tryIndex,
        prompt: match == null ? PromptLevel.none : _prompt(match),
        novel: tryIndex == 1 && novel,
        latencyMs: a.durationMs ?? match?.latencyMs,
        stimulus: match?.data['stimulus'] as String?,
      ));
    }
    return trials;
  }

  static PromptLevel _prompt(TelemetryEvent e) {
    final explicit = e.data['prompt'];
    if (explicit != null) return PromptLevel.parse(explicit);
    return e.replaysBefore > 0 ? PromptLevel.replay : PromptLevel.none;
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
