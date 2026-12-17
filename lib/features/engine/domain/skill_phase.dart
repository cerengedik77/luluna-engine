import 'engine_stats.dart';
import 'trial.dart';

/// Özel eğitimde öğrenme aşamaları.
enum LearningPhase {
  acquisition('Edinim', 'Beceriyi yardımsız yapabiliyor mu?'),
  fluency('Akıcılık', 'Hızlı ve akıcı yapıyor mu?'),
  maintenance('Kalıcılık', 'Aradan zaman geçince hatırlıyor mu?'),
  generalization('Genelleme', 'Yeni örneklerde yapabiliyor mu?');

  const LearningPhase(this.label, this.question);
  final String label;
  final String question;
}

/// Aşama geçiş ölçütleri. Pilot verisiyle akademik ortakla ayarlanacak.
class PhaseCriteria {
  /// Öğretmenin BEP'teki ölçütüyle edinim eşiğini değiştirir.
  PhaseCriteria withAcquisition({double? rate, int? sessions}) => PhaseCriteria(
        minFirstTriesPerSession: minFirstTriesPerSession,
        acquisitionRate: rate ?? acquisitionRate,
        acquisitionSessions: sessions ?? acquisitionSessions,
        fluencyRate: fluencyRate,
        fluencySessions: fluencySessions,
        fluencyLatencyFactor: fluencyLatencyFactor,
        minFluencyTargetMs: minFluencyTargetMs,
        maintenanceGap: maintenanceGap,
        maintenanceRate: maintenanceRate,
        generalizationMinTrials: generalizationMinTrials,
        generalizationRate: generalizationRate,
      );

  /// İnsan dilinde ölçüt, ör. "Art arda 3 oturumda %80 bağımsız doğru".
  String get acquisitionText =>
      'Art arda $acquisitionSessions oturumda '
      '%${(acquisitionRate * 100).round()} yardımsız doğru';

  const PhaseCriteria({
    this.minFirstTriesPerSession = 5,
    this.acquisitionRate = 0.8,
    this.acquisitionSessions = 3,
    this.fluencyRate = 0.9,
    this.fluencySessions = 2,
    this.fluencyLatencyFactor = 0.75,
    this.minFluencyTargetMs = 1500,
    this.maintenanceGap = const Duration(days: 3),
    this.maintenanceRate = 0.8,
    this.generalizationMinTrials = 5,
    this.generalizationRate = 0.8,
  });

  /// Bir oturumun sayılması için o alanda en az ilk deneme.
  final int minFirstTriesPerSession;
  final double acquisitionRate;
  final int acquisitionSessions;
  final double fluencyRate;
  final int fluencySessions;

  /// Akıcılık hedefi: edinimdeki doğru cevap süresinin bu katı.
  final double fluencyLatencyFactor;
  final int minFluencyTargetMs;
  final Duration maintenanceGap;
  final double maintenanceRate;
  final int generalizationMinTrials;
  final double generalizationRate;
}

/// Bir oturumun aşama hesabındaki özeti.
class PhaseSession {
  const PhaseSession({
    required this.key,
    required this.start,
    required this.firstTries,
    required this.independent,
    this.correctLatencyMedianMs,
  });

  final String key;
  final DateTime start;
  final int firstTries;
  final int independent;
  final double? correctLatencyMedianMs;

  double get independentRate => firstTries == 0 ? 0 : independent / firstTries;
}

class SkillPhaseStatus {
  const SkillPhaseStatus({
    required this.skill,
    required this.category,
    required this.phase,
    required this.completed,
    required this.progress,
    required this.nextStep,
    required this.sessionCount,
    this.lastIndependentRate,
    this.fluencyTargetMs,
    this.maintenanceDue,
    this.maintenanceFailed = false,
    this.criterionMetAt,
    this.sessionsToCriterion,
    this.criterion = const PhaseCriteria(),
  });

  final String skill;
  final String category;
  final LearningPhase phase;

  /// Genelleme ölçütü de karşılandı.
  final bool completed;

  /// Mevcut aşamanın ölçütüne ilerleme (ör. "2 / 3 oturum").
  final String progress;

  /// Öğretmene önerilen sıradaki adım.
  final String nextStep;
  final int sessionCount;
  final double? lastIndependentRate;
  final double? fluencyTargetMs;
  final DateTime? maintenanceDue;
  final bool maintenanceFailed;

  /// BEP ölçütünün (edinim) karşılandığı oturumun tarihi.
  final DateTime? criterionMetAt;

  /// Ölçüte ulaşana kadar geçen ölçülebilir oturum sayısı.
  final int? sessionsToCriterion;

  /// Bu alanda kullanılan ölçüt (öğretmen girdiyse onunki).
  final PhaseCriteria criterion;
}

/// Denemelerden her beceri alanının öğrenme aşamasını tespit eder.
class SkillPhaseEngine {
  const SkillPhaseEngine({this.criteria = const PhaseCriteria()});

  final PhaseCriteria criteria;

  List<SkillPhaseStatus> evaluateAll(
    List<Trial> trials, {
    DateTime? now,
    Map<String, PhaseCriteria> overrides = const {},
  }) {
    final byCategory = <String, List<Trial>>{};
    for (final t in trials) {
      if (t.category.isEmpty) continue;
      byCategory.putIfAbsent(t.category, () => []).add(t);
    }
    final result = [
      for (final e in byCategory.entries)
        overrides[e.key] == null
            ? evaluate(e.value, now: now)
            : SkillPhaseEngine(criteria: overrides[e.key]!)
                .evaluate(e.value, now: now),
    ]..sort((a, b) => b.sessionCount.compareTo(a.sessionCount));
    return result;
  }

  /// Tek bir alanın denemeleri (aynı kategori).
  SkillPhaseStatus evaluate(List<Trial> trials, {DateTime? now}) {
    final c = criteria;
    final sorted = [...trials]..sort((a, b) => a.at.compareTo(b.at));
    final sessions = sessionsOf(sorted);
    final skill = sorted.isEmpty ? '' : sorted.first.skill;
    final category = sorted.isEmpty ? '' : sorted.first.category;

    var phase = LearningPhase.acquisition;
    var streak = 0;
    final acquisitionLatencies = <double>[];
    double? fluencyTarget;
    DateTime? fluentAt;
    DateTime? maintainedAt;
    var maintenanceFailed = false;
    DateTime? criterionMetAt;
    int? sessionsToCriterion;
    var sessionIndex = 0;

    for (final s in sessions) {
      sessionIndex++;
      switch (phase) {
        case LearningPhase.acquisition:
          if (s.correctLatencyMedianMs != null) {
            acquisitionLatencies.add(s.correctLatencyMedianMs!);
          }
          streak = s.independentRate >= c.acquisitionRate ? streak + 1 : 0;
          if (streak >= c.acquisitionSessions) {
            phase = LearningPhase.fluency;
            streak = 0;
            criterionMetAt = s.start;
            sessionsToCriterion = sessionIndex;
            final base = EngineStats.median(acquisitionLatencies);
            fluencyTarget = base == null
                ? null
                : _max(c.minFluencyTargetMs.toDouble(),
                    base * c.fluencyLatencyFactor);
          }
        case LearningPhase.fluency:
          final fastEnough = fluencyTarget == null ||
              (s.correctLatencyMedianMs != null &&
                  s.correctLatencyMedianMs! <= fluencyTarget);
          streak = s.independentRate >= c.fluencyRate && fastEnough
              ? streak + 1
              : 0;
          if (streak >= c.fluencySessions) {
            phase = LearningPhase.maintenance;
            streak = 0;
            fluentAt = s.start;
            maintenanceFailed = false;
          }
        case LearningPhase.maintenance:
          if (s.start.difference(fluentAt!) < c.maintenanceGap) {
            // Kontrol için henüz erken; bu oturum ölçüte sayılmaz.
            continue;
          }
          if (s.independentRate >= c.maintenanceRate) {
            phase = LearningPhase.generalization;
            maintainedAt = s.start;
          } else {
            phase = LearningPhase.fluency;
            maintenanceFailed = true;
            streak = 0;
          }
        case LearningPhase.generalization:
          break;
      }
    }

    // Genelleme: kalıcılıktan sonra ilk kez görülen örneklerde başarı.
    var completed = false;
    var novelN = 0;
    var novelOk = 0;
    if (phase == LearningPhase.generalization && maintainedAt != null) {
      for (final t in sorted) {
        if (t.at.isBefore(maintainedAt) || !t.isFirstTry || !t.novel) continue;
        novelN++;
        if (t.isIndependentCorrect) novelOk++;
      }
      completed = novelN >= c.generalizationMinTrials &&
          novelOk / novelN >= c.generalizationRate;
    }

    final last = sessions.isEmpty ? null : sessions.last;
    final maintenanceDue = phase == LearningPhase.maintenance && fluentAt != null
        ? fluentAt.add(c.maintenanceGap)
        : null;

    return SkillPhaseStatus(
      skill: skill,
      category: category,
      phase: phase,
      completed: completed,
      sessionCount: sessions.length,
      lastIndependentRate: last?.independentRate,
      fluencyTargetMs: fluencyTarget,
      maintenanceDue: maintenanceDue,
      maintenanceFailed: maintenanceFailed,
      criterionMetAt: criterionMetAt,
      sessionsToCriterion: sessionsToCriterion,
      criterion: c,
      progress: _progress(phase, streak, completed, novelN, novelOk,
          maintenanceDue, now ?? DateTime.now()),
      nextStep: _nextStep(phase, completed, maintenanceFailed, sessions,
          maintenanceDue, now ?? DateTime.now()),
    );
  }

  /// Denemeleri oturumlara böler; yalnızca yeterli ilk denemesi olanlar.
  List<PhaseSession> sessionsOf(List<Trial> sorted) {
    final order = <String>[];
    final groups = <String, List<Trial>>{};
    for (final t in sorted) {
      if (!groups.containsKey(t.sessionKey)) order.add(t.sessionKey);
      groups.putIfAbsent(t.sessionKey, () => []).add(t);
    }
    final sessions = <PhaseSession>[];
    for (final key in order) {
      final ts = groups[key]!;
      final first = ts.where((t) => t.isFirstTry).toList();
      if (first.length < criteria.minFirstTriesPerSession) continue;
      final independent = first.where((t) => t.isIndependentCorrect).toList();
      sessions.add(PhaseSession(
        key: key,
        start: ts.first.at,
        firstTries: first.length,
        independent: independent.length,
        correctLatencyMedianMs: EngineStats.median([
          for (final t in independent)
            if (t.latencyMs != null) t.latencyMs!,
        ]),
      ));
    }
    return sessions;
  }

  String _progress(
    LearningPhase phase,
    int streak,
    bool completed,
    int novelN,
    int novelOk,
    DateTime? due,
    DateTime now,
  ) {
    final c = criteria;
    switch (phase) {
      case LearningPhase.acquisition:
        return '$streak / ${c.acquisitionSessions} oturum '
            '%${(c.acquisitionRate * 100).round()} yardımsız doğru';
      case LearningPhase.fluency:
        return '$streak / ${c.fluencySessions} oturum akıcı';
      case LearningPhase.maintenance:
        if (due != null && now.isBefore(due)) {
          return 'Kontrol tarihi: ${_date(due)}';
        }
        return 'Kalıcılık kontrolü yapılabilir';
      case LearningPhase.generalization:
        if (completed) return 'Tamamlandı';
        return 'Yeni örneklerde $novelOk / $novelN doğru '
            '(en az ${c.generalizationMinTrials})';
    }
  }

  String _nextStep(
    LearningPhase phase,
    bool completed,
    bool maintenanceFailed,
    List<PhaseSession> sessions,
    DateTime? due,
    DateTime now,
  ) {
    if (sessions.isEmpty) {
      return 'Ölçüm için bir oturumda en az '
          '${criteria.minFirstTriesPerSession} soru gerekli.';
    }
    switch (phase) {
      case LearningPhase.acquisition:
        return 'Aynı alanda ipucuyla çalışmaya devam; bekleme süresi 5 sn.';
      case LearningPhase.fluency:
        return maintenanceFailed
            ? 'Kalıcılık kontrolü geçilemedi; kısa ve sık tekrarla pekiştirin.'
            : 'Ölçüt karşılandı. Hız için kısa tekrarlar; bekleme süresi 3 sn.';
      case LearningPhase.maintenance:
        return due != null && now.isBefore(due)
            ? 'Bu alana ${_date(due)} tarihine kadar ara verin, sonra kontrol edin.'
            : 'Kalıcılık kontrolü için bu alanı bir kez ödev olarak atayın.';
      case LearningPhase.generalization:
        return completed
            ? 'Hedef karşılandı. BEP\'te bir sonraki hedefe geçilebilir.'
            : 'Yeni görsel ve bağlamlarla çalışın.';
    }
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  static double _max(double a, double b) => a > b ? a : b;
}
