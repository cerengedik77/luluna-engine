/// LuLuna motoru — oyun içi olay kaydı.
///
/// Ham olaylar yalnızca cihazda tutulur; sunucuya gönderilmez.
/// Kamera, mikrofon ya da kalp atışı gibi biyometrik veri içermez.
enum TelemetryEventType {
  sessionStart,
  sessionEnd,
  questionShown,
  instructionSpoken,
  instructionReplayed,
  tap,
  answer,
  idle,
  appPaused,
  appResumed,
  earlyExit,
  adaptation,
  breakShown,
  breakTaken,
  hintShown,
  teacherLabel,
}

class TelemetryEvent {
  const TelemetryEvent({
    required this.type,
    required this.at,
    required this.studentId,
    required this.sessionId,
    this.questionId,
    this.data = const {},
  });

  final TelemetryEventType type;
  final DateTime at;
  final String studentId;
  final String sessionId;
  final String? questionId;

  /// Olay türüne göre ek alanlar (ör. answer: correct, latencyMs, tryIndex).
  final Map<String, Object?> data;

  bool? get correct => data['correct'] as bool?;

  int? get latencyMs => (data['latencyMs'] as num?)?.toInt();

  int? get durationMs => (data['durationMs'] as num?)?.toInt();

  /// Aynı soruda kaçıncı deneme (1 = ilk deneme).
  int get tryIndex => (data['tryIndex'] as num?)?.toInt() ?? 1;

  /// Bu cevaptan önce yönergenin kaç kez tekrar dinletildiği.
  int get replaysBefore => (data['replays'] as num?)?.toInt() ?? 0;

  /// Soru öğrenci için yeni mi (daha önce hiç görülmedi).
  bool? get novel => data['novel'] as bool?;

  String? get category => data['category'] as String?;

  Map<String, dynamic> toMap() => {
        't': type.name,
        'at': at.millisecondsSinceEpoch,
        's': studentId,
        'ss': sessionId,
        if (questionId != null) 'q': questionId,
        if (data.isNotEmpty) 'd': data,
      };

  static TelemetryEvent? fromMap(Map<String, dynamic> map) {
    final type = TelemetryEventType.values.asNameMap()[map['t']];
    final atMs = (map['at'] as num?)?.toInt();
    if (type == null || atMs == null) return null;
    final rawData = map['d'];
    return TelemetryEvent(
      type: type,
      at: DateTime.fromMillisecondsSinceEpoch(atMs),
      studentId: map['s'] as String? ?? '',
      sessionId: map['ss'] as String? ?? '',
      questionId: map['q'] as String?,
      data: rawData is Map
          ? Map<String, Object?>.from(rawData)
          : const <String, Object?>{},
    );
  }
}
