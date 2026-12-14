import '../../education/domain/activity_models.dart';
import 'engine_stats.dart';
import 'telemetry_event.dart';
import 'trial.dart';

/// Öğretmen paneli için eğitsel ilerleme göstergeleri.
///
/// Bunlar tanı ya da klinik ölçüm değildir; oyun davranışından çıkarılan
/// eğitsel gözlem verisidir.
class EngineIndicators {
  const EngineIndicators({
    required this.windowDays,
    required this.attemptCount,
    this.sessionCount,
    this.activeMinutes,
    this.idleMinutes,
    this.reactionMedianMs,
    this.reactionTrendPct,
    this.reactionEarlyMs,
    this.reactionLateMs,
    this.errorRate,
    this.longestErrorStreak = 0,
    this.impulsiveErrorShare,
    this.topMissedCategories = const [],
    this.instructionFollowingRate,
    this.instructionSample = 0,
    this.novelAccuracy,
    this.familiarAccuracy,
    this.novelSample = 0,
    this.familiarSample = 0,
    this.focusMinutesMedian,
    this.overloadEpisodes = 0,
    this.breaksTaken = 0,
  });

  /// Göstergelerin güvenilir sayılması için en az deneme.
  static const minAttempts = 10;

  /// Genellemenin hesaplanması için yeni ve tanıdık örneklerde en az deneme.
  static const minGeneralizationSample = 5;

  final int windowDays;
  final int attemptCount;

  // Cihazdaki oturum kayıtlarından (aynı cihazda oynandıysa dolu).
  final int? sessionCount;
  final double? activeMinutes;
  final double? idleMinutes;
  final double? focusMinutesMedian;
  final int overloadEpisodes;
  final int breaksTaken;

  /// Cevap süresi medyanı (ms).
  final double? reactionMedianMs;

  /// Dönemin ikinci yarısında cevap süresi ilk yarıya göre yüzde kaç
  /// değişti. Negatif = hızlandı.
  final double? reactionTrendPct;

  /// Dönemin ilk ve ikinci yarısındaki cevap süresi medyanları (ms).
  final double? reactionEarlyMs;
  final double? reactionLateMs;

  /// Eğilim yalnızca anlamlı bir fark varsa raporlanır: en az 300 ms ve
  /// %20 değişim. Çok kısa sürelerde küçük farklar dev yüzdelere dönüşmesin.
  bool get hasMeaningfulReactionTrend {
    final a = reactionEarlyMs;
    final b = reactionLateMs;
    if (a == null || b == null || a <= 0) return false;
    final diff = (b - a).abs();
    return diff >= 300 && diff / a >= 0.2;
  }

  final double? errorRate;
  final int longestErrorStreak;

  /// Yanlışların ne kadarı kişisel hızın çok altında (düşünmeden) verildi.
  final double? impulsiveErrorShare;
  final List<String> topMissedCategories;

  /// Soruların ne kadarı ilk denemede, yönerge tekrarı olmadan doğru yapıldı.
  final double? instructionFollowingRate;
  final int instructionSample;

  /// İlk kez görülen örneklerde başarı (genelleme).
  final double? novelAccuracy;

  /// Daha önce görülmüş örneklerde başarı.
  final double? familiarAccuracy;
  final int novelSample;
  final int familiarSample;

  bool get hasEnoughData => attemptCount >= minAttempts;

  /// Yeni örneklerdeki başarının tanıdık örneklere oranı (1 ≈ tam genelleme).
  double? get generalizationRatio {
    if (novelAccuracy == null || familiarAccuracy == null) return null;
    if (novelSample < minGeneralizationSample ||
        familiarSample < minGeneralizationSample) {
      return null;
    }
    if (familiarAccuracy == 0) return null;
    final r = novelAccuracy! / familiarAccuracy!;
    return r > 1.5 ? 1.5 : r;
  }
}

class IndicatorEngine {
  const IndicatorEngine({this.windowDays = 14});

  final int windowDays;

  EngineIndicators compute({
    required List<ActivityAttempt> attempts,
    List<TelemetryEvent> events = const [],
    DateTime? now,
  }) {
    final end = now ?? DateTime.now();
    final start = end.subtract(Duration(days: windowDays));

    final all = [...attempts]
      ..sort((a, b) => a.attemptedAt.compareTo(b.attemptedAt));
    final inWindow =
        all.where((a) => !a.attemptedAt.isBefore(start)).toList();
    final windowEvents = events.where((e) => !e.at.isBefore(start)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));

    if (inWindow.isEmpty) {
      return EngineIndicators(
        windowDays: windowDays,
        attemptCount: 0,
        sessionCount: _sessionIds(windowEvents).isEmpty
            ? null
            : _sessionIds(windowEvents).length,
      );
    }

    // --- Tepki hızı ---
    final latencies = [
      for (final a in inWindow)
        if ((a.durationMs ?? 0) > 0) a.durationMs!,
    ];
    final reactionMedian = EngineStats.median(latencies);
    double? trend;
    double? early;
    double? late;
    if (latencies.length >= 12) {
      final half = latencies.length ~/ 2;
      early = EngineStats.median(latencies.sublist(0, half));
      late = EngineStats.median(latencies.sublist(half));
      if (early != null && late != null && early > 0) {
        trend = (late - early) / early * 100;
      }
    }

    // --- Hata örüntüsü ---
    final wrong = inWindow.where((a) => !a.correct).toList();
    final errorRate = wrong.length / inWindow.length;
    var longest = 0;
    var run = 0;
    for (final a in inWindow) {
      run = a.correct ? 0 : run + 1;
      if (run > longest) longest = run;
    }
    double? impulsiveShare;
    if (reactionMedian != null && wrong.isNotEmpty) {
      final scaled = reactionMedian * 0.35;
      final limit = scaled < 800 ? 800.0 : scaled;
      final impulsive = wrong
          .where((a) => a.durationMs != null && a.durationMs! < limit)
          .length;
      impulsiveShare = impulsive / wrong.length;
    }
    final missedByCategory = <String, int>{};
    for (final a in wrong) {
      missedByCategory[a.category] = (missedByCategory[a.category] ?? 0) + 1;
    }
    final topMissed = missedByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // --- Yönerge takibi ---
    final follow = _instructionFollowing(inWindow, windowEvents);

    // --- Genelleme ---
    final seenBefore = <String>{
      for (final a in all)
        if (a.attemptedAt.isBefore(start)) a.questionId,
    };
    var novelN = 0, novelOk = 0, famN = 0, famOk = 0;
    final firstTryCounted = <String>{};
    for (final a in inWindow) {
      if (a.questionId.isEmpty) continue;
      // Her sorunun yalnızca o gösterimdeki ilk denemesi sayılır.
      final d = a.attemptedAt;
      final presentationKey = '${a.questionId}@${d.year}-${d.month}-${d.day}';
      if (!firstTryCounted.add(presentationKey)) continue;
      if (seenBefore.contains(a.questionId)) {
        famN++;
        if (a.correct) famOk++;
      } else {
        novelN++;
        if (a.correct) novelOk++;
        seenBefore.add(a.questionId);
      }
    }

    // --- Cihaz içi oturum verisi ---
    final sessions = _sessionIds(windowEvents);
    double? activeMin;
    double? idleMin;
    double? focusMedian;
    var overload = 0;
    var breaks = 0;
    if (sessions.isNotEmpty) {
      var activeMs = 0;
      var idleMs = 0;
      final focus = <double>[];
      for (final id in sessions) {
        final evs = windowEvents.where((e) => e.sessionId == id).toList();
        final begin = evs.first.at;
        final finish = evs.last.at;
        final idle = evs
            .where((e) => e.type == TelemetryEventType.idle)
            .fold<int>(0, (sum, e) => sum + (e.durationMs ?? 0));
        final total = finish.difference(begin).inMilliseconds;
        idleMs += idle;
        final active = total - idle;
        if (active > 0) activeMs += active;
        final f = _focusMinutes(evs);
        if (f != null) focus.add(f);
      }
      activeMin = activeMs / 60000;
      idleMin = idleMs / 60000;
      focusMedian = EngineStats.median(focus);
      overload = windowEvents
          .where((e) =>
              e.type == TelemetryEventType.adaptation &&
              e.data['escalated'] == true)
          .length;
      breaks = windowEvents
          .where((e) => e.type == TelemetryEventType.breakTaken)
          .length;
    }

    return EngineIndicators(
      windowDays: windowDays,
      attemptCount: inWindow.length,
      sessionCount: sessions.isEmpty ? null : sessions.length,
      activeMinutes: activeMin,
      idleMinutes: idleMin,
      reactionMedianMs: reactionMedian,
      reactionTrendPct: trend,
      reactionEarlyMs: early,
      reactionLateMs: late,
      errorRate: errorRate,
      longestErrorStreak: longest,
      impulsiveErrorShare: impulsiveShare,
      topMissedCategories: [for (final e in topMissed.take(3)) e.key],
      instructionFollowingRate: follow.$1,
      instructionSample: follow.$2,
      novelAccuracy: novelN == 0 ? null : novelOk / novelN,
      familiarAccuracy: famN == 0 ? null : famOk / famN,
      novelSample: novelN,
      familiarSample: famN,
      focusMinutesMedian: focusMedian,
      overloadEpisodes: overload,
      breaksTaken: breaks,
    );
  }

  /// (oran, örnek sayısı). Cihazda cevap olayı varsa onu, yoksa denemeleri
  /// kullanır.
  (double?, int) _instructionFollowing(
    List<ActivityAttempt> attempts,
    List<TelemetryEvent> events,
  ) {
    final firstTries = events
        .where((e) =>
            e.type == TelemetryEventType.answer && e.tryIndex == 1)
        .toList();
    if (firstTries.length >= EngineIndicators.minAttempts) {
      final ok = firstTries
          .where((e) =>
              e.correct == true &&
              e.replaysBefore == 0 &&
              PromptLevel.parse(e.data['prompt']).isIndependent)
          .length;
      return (ok / firstTries.length, firstTries.length);
    }
    // Denemelerden: aynı sorunun art arda denemeleri tek gösterimdir.
    var presentations = 0;
    var firstOk = 0;
    String? lastQuestion;
    for (final a in attempts) {
      if (a.questionId != lastQuestion) {
        presentations++;
        if (a.correct) firstOk++;
        lastQuestion = a.questionId;
      }
    }
    if (presentations == 0) return (null, 0);
    return (firstOk / presentations, presentations);
  }

  /// Oturum başından dikkatin ilk dağıldığı ana kadar geçen dakika:
  /// art arda iki yanlış, uzun duraksama ya da erken çıkış.
  double? _focusMinutes(List<TelemetryEvent> evs) {
    final begin = evs.firstWhere(
      (e) => e.type == TelemetryEventType.sessionStart,
      orElse: () => evs.first,
    );
    var wrongRun = 0;
    for (final e in evs) {
      if (e.type == TelemetryEventType.answer) {
        wrongRun = e.correct == true ? 0 : wrongRun + 1;
        if (wrongRun >= 2) return _minutes(begin.at, e.at);
      }
      if (e.type == TelemetryEventType.idle ||
          e.type == TelemetryEventType.earlyExit) {
        return _minutes(begin.at, e.at);
      }
      if (e.type == TelemetryEventType.sessionEnd) {
        return _minutes(begin.at, e.at);
      }
    }
    return null;
  }

  static double _minutes(DateTime a, DateTime b) =>
      b.difference(a).inMilliseconds / 60000;

  static List<String> _sessionIds(List<TelemetryEvent> events) {
    final ids = <String>[];
    final seen = <String>{};
    for (final e in events) {
      if (e.sessionId.isEmpty) continue;
      if (seen.add(e.sessionId)) ids.add(e.sessionId);
    }
    return ids;
  }
}
