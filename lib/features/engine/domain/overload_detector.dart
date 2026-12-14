import 'engine_stats.dart';
import 'telemetry_event.dart';

/// Duyusal / bilişsel yüklenme düzeyi (eğitsel gözlem, tanı değildir).
enum OverloadLevel { calm, watch, high }

/// Yüklenme puanına katkı veren davranış sinyalleri.
enum OverloadSignal {
  /// Kısa sürede çok sayıda dokunma (rastgele dokunma).
  rapidTapping('Hızlı ve rastgele dokunma'),

  /// Art arda yanlış cevaplar.
  errorBurst('Art arda hata'),

  /// Uzun süre hiçbir etkileşim olmaması (donma).
  freeze('Uzun duraksama'),

  /// Kişisel hızına göre çok hızlı verilen yanlış cevaplar.
  impulsiveGuessing('Düşünmeden cevaplama'),

  /// Yönergenin kısa sürede tekrar tekrar dinletilmesi.
  replayLoop('Yönergeyi sık tekrar dinleme');

  const OverloadSignal(this.label);
  final String label;
}

class OverloadAssessment {
  const OverloadAssessment({
    required this.score,
    required this.level,
    required this.signals,
  });

  static const calm = OverloadAssessment(
    score: 0,
    level: OverloadLevel.calm,
    signals: [],
  );

  /// 0–1 arası birleşik puan.
  final double score;
  final OverloadLevel level;
  final List<OverloadSignal> signals;
}

/// Eşikler — pilot verisiyle yeniden ayarlanacak ilk değerler.
class OverloadConfig {
  const OverloadConfig({
    this.window = const Duration(seconds: 60),
    this.rapidTapSpan = const Duration(seconds: 3),
    this.rapidTapCount = 8,
    this.errorBurstCount = 3,
    this.severeErrorBurstCount = 5,
    this.minFreezeMs = 20000,
    this.freezeLatencyFactor = 4,
    this.impulsiveLatencyFactor = 0.35,
    this.minImpulsiveMs = 800,
    this.replayLoopCount = 3,
    this.watchThreshold = 0.35,
    this.highThreshold = 0.6,
  });

  final Duration window;
  final Duration rapidTapSpan;
  final int rapidTapCount;
  final int errorBurstCount;
  final int severeErrorBurstCount;
  final int minFreezeMs;
  final double freezeLatencyFactor;
  final double impulsiveLatencyFactor;
  final int minImpulsiveMs;
  final int replayLoopCount;
  final double watchThreshold;
  final double highThreshold;
}

/// Oturum içinde, yalnızca oyun davranışından yüklenme sinyali çıkarır.
///
/// Kural tabanlı ilk sürüm: her sinyal bir ağırlık taşır, toplam puan
/// eşikleri geçince düzey yükselir. Pilot verisi biriktikçe bu kurallar
/// öğrenen bir modelle değiştirilecek.
class OverloadDetector {
  OverloadDetector({
    this.baseline = PersonalBaseline.fallback,
    this.config = const OverloadConfig(),
  });

  final PersonalBaseline baseline;
  final OverloadConfig config;

  final List<TelemetryEvent> _recent = [];
  final List<bool> _answers = [];

  /// Olayı ekler ve güncel değerlendirmeyi döner.
  OverloadAssessment add(TelemetryEvent event) {
    _recent.add(event);
    if (event.type == TelemetryEventType.answer && event.correct != null) {
      _answers.add(event.correct!);
    }
    return assess(event.at);
  }

  OverloadAssessment assess(DateTime now) {
    final from = now.subtract(config.window);
    _recent.removeWhere((e) => e.at.isBefore(from));

    final signals = <OverloadSignal>[];
    var score = 0.0;

    if (_hasRapidTapping()) {
      signals.add(OverloadSignal.rapidTapping);
      score += 0.4;
    }

    final streak = _trailingWrong();
    if (streak >= config.severeErrorBurstCount) {
      signals.add(OverloadSignal.errorBurst);
      score += 0.5;
    } else if (streak >= config.errorBurstCount) {
      signals.add(OverloadSignal.errorBurst);
      score += 0.35;
    }

    if (_hasFreeze()) {
      signals.add(OverloadSignal.freeze);
      score += 0.25;
    }

    if (_hasImpulsiveGuessing()) {
      signals.add(OverloadSignal.impulsiveGuessing);
      score += 0.3;
    }

    final replays = _recent
        .where((e) => e.type == TelemetryEventType.instructionReplayed)
        .length;
    if (replays >= config.replayLoopCount) {
      signals.add(OverloadSignal.replayLoop);
      score += 0.15;
    }

    final clamped = score > 1 ? 1.0 : score;
    final level = clamped >= config.highThreshold
        ? OverloadLevel.high
        : clamped >= config.watchThreshold
            ? OverloadLevel.watch
            : OverloadLevel.calm;
    return OverloadAssessment(score: clamped, level: level, signals: signals);
  }

  /// Mola sonrası gibi durumlarda kısa süreli sinyalleri sıfırlar.
  void resetShortTerm() {
    _recent.clear();
    _answers.clear();
  }

  bool _hasRapidTapping() {
    final taps = [
      for (final e in _recent)
        if (e.type == TelemetryEventType.tap) e.at,
    ];
    if (taps.length < config.rapidTapCount) return false;
    var start = 0;
    for (var end = 0; end < taps.length; end++) {
      while (taps[end].difference(taps[start]) > config.rapidTapSpan) {
        start++;
      }
      if (end - start + 1 >= config.rapidTapCount) return true;
    }
    return false;
  }

  int _trailingWrong() {
    var n = 0;
    for (var i = _answers.length - 1; i >= 0; i--) {
      if (_answers[i]) break;
      n++;
    }
    return n;
  }

  bool _hasFreeze() {
    final limit = _max(
      config.minFreezeMs.toDouble(),
      baseline.medianLatencyMs * config.freezeLatencyFactor,
    );
    return _recent.any(
      (e) =>
          e.type == TelemetryEventType.idle &&
          (e.durationMs ?? 0) >= limit,
    );
  }

  bool _hasImpulsiveGuessing() {
    final limit = _max(
      config.minImpulsiveMs.toDouble(),
      baseline.medianLatencyMs * config.impulsiveLatencyFactor,
    );
    final answers = [
      for (final e in _recent)
        if (e.type == TelemetryEventType.answer) e,
    ];
    final last = answers.length > 3
        ? answers.sublist(answers.length - 3)
        : answers;
    final impulsive = last.where(
      (e) => e.correct == false && (e.latencyMs ?? 1 << 30) < limit,
    );
    return impulsive.length >= 2;
  }

  static double _max(double a, double b) => a > b ? a : b;
}
