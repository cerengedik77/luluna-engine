import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../education/domain/activity_models.dart';
import '../../education/domain/level_suggestion.dart';
import 'adaptation_policy.dart';
import 'indicators.dart';

enum PlanGoal {
  warmUp('Kolay başlangıç'),
  reinforce('Tekrar çalışılacak'),
  generalize('Yeni örneklerle deneme');

  const PlanGoal(this.label);
  final String label;
}

class SessionPlanItem {
  const SessionPlanItem({
    required this.area,
    required this.category,
    required this.difficulty,
    required this.goal,
    required this.reason,
    required this.accuracy,
    required this.sample,
  });

  final SkillArea area;
  final String category;
  final SkillTier difficulty;
  final PlanGoal goal;
  final String reason;
  final double accuracy;
  final int sample;
}

class SessionPlan {
  const SessionPlan({
    required this.items,
    required this.suggestedMinutes,
    required this.suggestedStimulus,
    required this.notes,
  });

  final List<SessionPlanItem> items;
  final int suggestedMinutes;
  final StimulusLevel suggestedStimulus;
  final List<String> notes;

  bool get isEmpty => items.isEmpty;
}

/// Sonraki seans için öneri üretir. Son karar öğretmendedir.
class SessionPlanner {
  const SessionPlanner({
    this.windowDays = 14,
    this.minSample = 5,
    this.weakThreshold = 0.7,
    this.strongThreshold = 0.85,
  });

  final int windowDays;
  final int minSample;
  final double weakThreshold;
  final double strongThreshold;

  SessionPlan plan({
    required List<ActivityAttempt> attempts,
    required EngineIndicators indicators,
    Map<String, SkillTier> approved = const {},
    List<LevelSuggestion> levelSuggestions = const [],
    DateTime? now,
  }) {
    final end = now ?? DateTime.now();
    final start = end.subtract(Duration(days: windowDays));
    final stats = <String, _CategoryStat>{};
    for (final a in attempts) {
      if (a.attemptedAt.isBefore(start)) continue;
      final area = SkillArea.values.asNameMap()[a.skill];
      if (area == null || a.category.isEmpty) continue;
      final s = stats.putIfAbsent(a.category, () => _CategoryStat(area));
      s.total++;
      if (a.correct) s.correct++;
    }

    final usable = stats.entries
        .where((e) => e.value.total >= minSample)
        .toList()
      ..sort((a, b) => a.value.accuracy.compareTo(b.value.accuracy));

    SkillTier tierFor(String category) {
      final key = SkillKeys.fromCategory(category);
      return (key == null ? null : approved[key]) ?? SkillTier.easy;
    }

    final items = <SessionPlanItem>[];
    final used = <String>{};

    // Isınma: en rahat olduğu alan.
    final strongest = usable.isEmpty ? null : usable.last;
    if (strongest != null && strongest.value.accuracy >= 0.8) {
      items.add(SessionPlanItem(
        area: strongest.value.area,
        category: strongest.key,
        difficulty: tierFor(strongest.key),
        goal: PlanGoal.warmUp,
        reason: 'Başarı %${_pct(strongest.value.accuracy)}; '
            'seansa güvenle başlamak için.',
        accuracy: strongest.value.accuracy,
        sample: strongest.value.total,
      ));
      used.add(strongest.key);
    }

    // Pekiştirme: en zorlandığı en fazla iki alan.
    for (final e in usable) {
      if (items.where((i) => i.goal == PlanGoal.reinforce).length >= 2) break;
      if (e.value.accuracy >= weakThreshold || used.contains(e.key)) continue;
      items.add(SessionPlanItem(
        area: e.value.area,
        category: e.key,
        difficulty: tierFor(e.key),
        goal: PlanGoal.reinforce,
        reason: 'Son $windowDays günde ${e.value.total} denemede '
            'başarı %${_pct(e.value.accuracy)}.',
        accuracy: e.value.accuracy,
        sample: e.value.total,
      ));
      used.add(e.key);
    }

    // Genelleme: tanıdık örneklerde iyi, yenilerde zayıfsa.
    final ratio = indicators.generalizationRatio;
    if (ratio != null && ratio < 0.8) {
      for (final e in usable.reversed) {
        if (used.contains(e.key)) continue;
        if (e.value.accuracy < strongThreshold) continue;
        items.add(SessionPlanItem(
          area: e.value.area,
          category: e.key,
          difficulty: tierFor(e.key),
          goal: PlanGoal.generalize,
          reason: 'Tanıdık örneklerde başarılı; yeni örneklerde başarı '
              'tanıdıklara göre %${_pct(ratio)} düzeyinde.',
          accuracy: e.value.accuracy,
          sample: e.value.total,
        ));
        break;
      }
    }

    final focus = indicators.focusMinutesMedian;
    final minutes = focus == null ? 10 : focus.round().clamp(5, 25).toInt();

    final stimulus = indicators.overloadEpisodes >= 5
        ? StimulusLevel.minimal
        : indicators.overloadEpisodes >= 2
            ? StimulusLevel.reduced
            : StimulusLevel.normal;

    final notes = <String>[
      if (usable.isEmpty)
        'Öneri için her alanda en az $minSample deneme gerekiyor.',
      if (indicators.overloadEpisodes >= 2)
        'Son $windowDays günde ${indicators.overloadEpisodes} kez uyaran '
            'azaltıldı; seansa azaltılmış uyaranla başlamak önerilir.',
      for (final s in levelSuggestions)
        if (s.differsFromCurrent)
          '${SkillKeys.label(s.skillKey)}: ${s.currentLevel.label} → '
              '${s.suggestedLevel.label} önerisi (onayınız gerekir).',
    ];

    return SessionPlan(
      items: items,
      suggestedMinutes: minutes,
      suggestedStimulus: stimulus,
      notes: notes,
    );
  }

  static int _pct(double v) => (v * 100).round();
}

class _CategoryStat {
  _CategoryStat(this.area);
  final SkillArea area;
  int total = 0;
  int correct = 0;
  double get accuracy => total == 0 ? 0 : correct / total;
}
