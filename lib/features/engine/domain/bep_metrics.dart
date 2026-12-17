import 'skill_map.dart';
import 'skill_phase.dart';
import 'trial.dart';

/// Bir BEP hedefi (etkinlik alanı) için raporlanan ortak metrikler.
///
/// Her metrik MEB destek eğitim programındaki ölçme diline ya da özel eğitim
/// ölçme literatürüne dayanır (bkz. `docs/METRIK_DAYANAKLARI.md`).
/// Aşırı yüklenme gibi iç sinyaller burada yoktur; yalnızca uyarlama için
/// kullanılırlar.
class GoalMetrics {
  const GoalMetrics({
    required this.skill,
    required this.category,
    required this.status,
    required this.meb,
    required this.responseType,
    required this.firstTries,
    required this.independentCorrect,
    required this.promptCounts,
    required this.correctTotal,
    required this.lastSessionRate,
  });

  final String skill;
  final String category;
  final SkillPhaseStatus status;

  /// MEB programındaki karşılığı (öneri; BEP ekibi onaylar).
  final MebRef? meb;
  final ResponseType responseType;

  /// Değerlendirme penceresindeki ilk denemeler.
  final int firstTries;

  /// İlk denemede ipucusuz doğru.
  final int independentCorrect;

  /// Doğru cevaplar hangi ipucuyla geldi.
  final Map<PromptLevel, int> promptCounts;

  /// İlk denemedeki tüm doğrular (ipuculu dahil).
  final int correctTotal;

  /// Son ölçülebilir oturumdaki bağımsız doğru oranı.
  final double? lastSessionRate;

  /// Bağımsız doğru tepki yüzdesi (pencere içi).
  double? get independentRate =>
      firstTries == 0 ? null : independentCorrect / firstTries;

  /// Sabit bekleme süresi dolmadan gelen doğruların oranı:
  /// ipucu kontrolünün çocuğa geçip geçmediğini gösterir.
  double? get beforePromptRate =>
      correctTotal == 0 ? null : independentCorrect / correctTotal;

  /// İlk denemede yardımla (ipucuyla) doğru oranı.
  double? get promptedRate => firstTries == 0
      ? null
      : (correctTotal - independentCorrect) / firstTries;

  /// En sık gereken ipucu düzeyi (bağımsız hariç).
  PromptLevel? get mostCommonPrompt {
    PromptLevel? best;
    var n = 0;
    for (final e in promptCounts.entries) {
      if (e.key == PromptLevel.independent) continue;
      if (e.value > n) {
        best = e.key;
        n = e.value;
      }
    }
    return best;
  }

  /// Öğretmen panelindeki durum cümlesi.
  String get statusLabel {
    if (status.completed) return 'Tamamlandı';
    if (status.criterionMetAt != null) {
      return 'Ölçüt karşılandı · ${status.phase.label}';
    }
    return 'Çalışılıyor · ${status.phase.label}';
  }

  /// Velinin anlayacağı dil.
  String get parentLabel {
    if (status.completed) return 'Öğrendi; yeni örneklerde de yapıyor.';
    if (status.phase == LearningPhase.maintenance ||
        status.phase == LearningPhase.generalization) {
      return 'Öğrendi; hatırlayıp hatırlamadığına bakılıyor.';
    }
    if (status.criterionMetAt != null) return 'Yardımsız yapıyor; hızlanıyor.';
    final r = independentRate;
    if (r == null) return 'Yeni başladı.';
    final tenths = (r * 10).round();
    return '10 sorudan yaklaşık $tenths tanesini yardımsız yapıyor.';
  }
}

/// Öğretmen ve veli için ipucunun uygulamadaki karşılığı.
String promptPlainLabel(PromptLevel p) => switch (p) {
      PromptLevel.independent => 'Yardım gerekmedi',
      PromptLevel.gestural => 'Jest ya da işaretle yardım',
      PromptLevel.verbal => 'Soruyu tekrar dinledi',
      PromptLevel.visual => 'Ekranda doğru şık gösterildi',
      PromptLevel.model => 'Yetişkin yapıp gösterdi',
      PromptLevel.physical => 'Elinden tutularak yardım',
    };

abstract final class GoalMetricsBuilder {
  /// [window] kadar geriye bakarak (varsayılan 30 gün) her alanın metrikleri.
  static List<GoalMetrics> build({
    required List<Trial> trials,
    required List<SkillPhaseStatus> phases,
    DateTime? now,
    Duration window = const Duration(days: 30),
  }) {
    final since = (now ?? DateTime.now()).subtract(window);
    final byCategory = <String, List<Trial>>{};
    for (final t in trials) {
      if (t.category.isEmpty || t.at.isBefore(since)) continue;
      byCategory.putIfAbsent(t.category, () => []).add(t);
    }
    final out = <GoalMetrics>[];
    for (final status in phases) {
      final ts = byCategory[status.category] ?? const <Trial>[];
      final first = ts.where((t) => t.isFirstTry).toList();
      final counts = <PromptLevel, int>{};
      var correct = 0;
      var independent = 0;
      for (final t in first) {
        if (!t.correct) continue;
        correct++;
        counts[t.prompt] = (counts[t.prompt] ?? 0) + 1;
        if (t.isIndependentCorrect) independent++;
      }
      out.add(GoalMetrics(
        skill: status.skill,
        category: status.category,
        status: status,
        meb: mebForCategory(status.category),
        responseType: ResponseType.forCategory(status.category),
        firstTries: first.length,
        independentCorrect: independent,
        promptCounts: counts,
        correctTotal: correct,
        lastSessionRate: status.lastIndependentRate,
      ));
    }
    return out;
  }

  static String pct(double? v) => v == null ? '—' : '%${(v * 100).round()}';
}
