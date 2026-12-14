import '../../education/domain/activity_models.dart';

/// Motorun kullandığı küçük istatistik yardımcıları.
abstract final class EngineStats {
  static double? median(Iterable<num> values) {
    final list = values.map((e) => e.toDouble()).toList()..sort();
    if (list.isEmpty) return null;
    final mid = list.length ~/ 2;
    if (list.length.isOdd) return list[mid];
    return (list[mid - 1] + list[mid]) / 2;
  }

  /// Medyan mutlak sapma — aykırı değerlere dayanıklı yayılım ölçüsü.
  static double? mad(Iterable<num> values) {
    final m = median(values);
    if (m == null) return null;
    return median(values.map((v) => (v - m).abs()));
  }
}

/// Çocuğun kendi geçmişinden çıkarılan kişisel ortalama.
///
/// Motor bir çocuğu başka çocuklarla değil, kendi olağan hızı ve
/// başarısıyla karşılaştırır.
class PersonalBaseline {
  const PersonalBaseline({
    required this.sampleSize,
    required this.medianLatencyMs,
    required this.madLatencyMs,
    required this.accuracy,
  });

  /// Veri yokken kullanılan güvenli varsayılan.
  static const fallback = PersonalBaseline(
    sampleSize: 0,
    medianLatencyMs: 6000,
    madLatencyMs: 2500,
    accuracy: 0.7,
  );

  /// Kişisel değerin güvenilir sayılması için gereken en az deneme.
  static const minSamples = 8;

  final int sampleSize;
  final double medianLatencyMs;
  final double madLatencyMs;
  final double accuracy;

  bool get isPersonal => sampleSize >= minSamples;

  /// Son [window] denemeden kişisel ortalama. Yetersizse [fallback].
  factory PersonalBaseline.fromAttempts(
    Iterable<ActivityAttempt> attempts, {
    String? category,
    int window = 60,
  }) {
    final relevant = attempts
        .where((a) => category == null || a.category == category)
        .toList()
      ..sort((a, b) => b.attemptedAt.compareTo(a.attemptedAt));
    final recent = relevant.take(window).toList();
    final latencies = [
      for (final a in recent)
        if (a.durationMs != null && a.durationMs! > 0) a.durationMs!,
    ];
    if (latencies.length < minSamples) {
      return PersonalBaseline(
        sampleSize: latencies.length,
        medianLatencyMs: fallback.medianLatencyMs,
        madLatencyMs: fallback.madLatencyMs,
        accuracy: recent.isEmpty
            ? fallback.accuracy
            : recent.where((a) => a.correct).length / recent.length,
      );
    }
    final med = EngineStats.median(latencies)!;
    final spread = EngineStats.mad(latencies)!;
    return PersonalBaseline(
      sampleSize: latencies.length,
      medianLatencyMs: med,
      madLatencyMs: spread < 300 ? 300 : spread,
      accuracy: recent.where((a) => a.correct).length / recent.length,
    );
  }
}
