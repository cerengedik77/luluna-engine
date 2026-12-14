import 'engine_stats.dart';
import 'overload_detector.dart';

/// Ekrandaki uyaran yoğunluğu.
enum StimulusLevel {
  /// Uygulamanın olağan görünümü.
  normal('Normal'),

  /// Titreşim yok, ikincil göstergeler gizli, yanlışta açılır pencere yok.
  reduced('Azaltılmış'),

  /// Azaltılmışa ek olarak mola önerilir, yönerge sakin tekrarlanır.
  minimal('En az');

  const StimulusLevel(this.label);
  final String label;
}

class AdaptationDecision {
  const AdaptationDecision({
    required this.stimulus,
    required this.offerBreak,
    required this.replayInstruction,
    required this.challengeReady,
    required this.changed,
    required this.reason,
  });

  static const initial = AdaptationDecision(
    stimulus: StimulusLevel.normal,
    offerBreak: false,
    replayInstruction: false,
    challengeReady: false,
    changed: false,
    reason: '',
  );

  final StimulusLevel stimulus;
  final bool offerBreak;

  /// Yönergenin sakin biçimde yeniden dinletilmesi önerilir.
  final bool replayInstruction;

  /// Çocuk mevcut zorlukta rahat; öğretmene üst seviye önerisi gider.
  /// Seviye otomatik değişmez — öğretmen onaylar.
  final bool challengeReady;

  /// Uyaran düzeyi bu adımda değişti mi.
  final bool changed;
  final String reason;
}

/// Oturum içi küçük uyarlamalar. Seviye (kolay/orta/zor) değişikliği
/// burada yapılmaz; öğretmen onayına kalır.
class AdaptationPolicy {
  AdaptationPolicy({
    this.baseline = PersonalBaseline.fallback,
    this.calmStreakToRelax = 3,
    this.minQuestionsBetweenChanges = 2,
    this.breakCooldown = const Duration(minutes: 3),
    this.challengeStreak = 5,
    this.escalationCooldown = const Duration(seconds: 20),
  });

  final PersonalBaseline baseline;
  final int calmStreakToRelax;
  final int minQuestionsBetweenChanges;
  final Duration breakCooldown;
  final int challengeStreak;
  final Duration escalationCooldown;

  StimulusLevel _level = StimulusLevel.normal;
  OverloadLevel _lastAssessedLevel = OverloadLevel.calm;
  DateTime? _lastEscalationAt;
  int _questionsSinceChange = 0;
  int _calmStreak = 0;
  int _correctStreak = 0;
  final List<int> _streakLatencies = [];
  DateTime? _lastBreakAt;
  int _highCount = 0;

  StimulusLevel get level => _level;

  /// Bir cevaptan ya da davranış sinyalinden sonra çağrılır.
  ///
  /// [answerCorrect] ve [latencyMs] yalnızca cevap olayında doludur.
  AdaptationDecision update({
    required OverloadAssessment assessment,
    required DateTime now,
    bool? answerCorrect,
    int? latencyMs,
  }) {
    final previous = _level;
    var offerBreak = false;
    var replay = false;
    var reason = '';

    if (answerCorrect != null) {
      _questionsSinceChange++;
      if (answerCorrect) {
        _correctStreak++;
        if (latencyMs != null) _streakLatencies.add(latencyMs);
        final relaxedPace = latencyMs == null ||
            latencyMs <= baseline.medianLatencyMs * 1.5;
        _calmStreak = relaxedPace ? _calmStreak + 1 : 0;
      } else {
        _correctStreak = 0;
        _streakLatencies.clear();
        _calmStreak = 0;
      }
    }

    final newEpisode = assessment.level != _lastAssessedLevel;
    _lastAssessedLevel = assessment.level;

    switch (assessment.level) {
      case OverloadLevel.high:
        _calmStreak = 0;
        // Aynı yüklenme anı her dokunuşta yeniden sayılmasın.
        final escalationCooled = _lastEscalationAt == null ||
            now.difference(_lastEscalationAt!) >= escalationCooldown;
        if (newEpisode || escalationCooled) {
          if (newEpisode) _highCount++;
          if (_level != StimulusLevel.minimal && escalationCooled) {
            _level = StimulusLevel.values[_level.index + 1];
            _questionsSinceChange = 0;
            _lastEscalationAt = now;
          }
        }
        replay = newEpisode;
        final cooled = _lastBreakAt == null ||
            now.difference(_lastBreakAt!) >= breakCooldown;
        if (cooled && (_level == StimulusLevel.minimal || _highCount >= 2)) {
          offerBreak = true;
          _lastBreakAt = now;
        }
        reason = _signalText(assessment);
      case OverloadLevel.watch:
        _calmStreak = 0;
        if (_level == StimulusLevel.normal) {
          _level = StimulusLevel.reduced;
          _questionsSinceChange = 0;
          _lastEscalationAt = now;
        }
        replay = answerCorrect == false;
        reason = _signalText(assessment);
      case OverloadLevel.calm:
        if (_level != StimulusLevel.normal &&
            _calmStreak >= calmStreakToRelax &&
            _questionsSinceChange >= minQuestionsBetweenChanges) {
          _level = StimulusLevel.values[_level.index - 1];
          _questionsSinceChange = 0;
          _calmStreak = 0;
          reason = 'Art arda sakin ve doğru cevaplar';
        }
    }

    final challengeReady = _correctStreak >= challengeStreak &&
        _level == StimulusLevel.normal &&
        (EngineStats.median(_streakLatencies) ?? double.infinity) <
            baseline.medianLatencyMs;

    return AdaptationDecision(
      stimulus: _level,
      offerBreak: offerBreak,
      replayInstruction: replay,
      challengeReady: challengeReady,
      changed: _level != previous,
      reason: reason,
    );
  }

  /// Mola alındıktan sonra kısa vadeli sayaçları sıfırlar.
  void onBreakTaken() {
    _highCount = 0;
    _calmStreak = 0;
  }

  static String _signalText(OverloadAssessment a) =>
      a.signals.map((s) => s.label).join(', ');
}
