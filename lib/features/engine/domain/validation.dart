import 'telemetry_event.dart';

/// Motorun bir oturum hakkındaki tespiti; öğretmen doğrular.
class SessionVerdict {
  const SessionVerdict({
    required this.sessionId,
    required this.start,
    required this.category,
    required this.overload,
    required this.signals,
    this.teacherAgrees,
  });

  final String sessionId;
  final DateTime start;
  final String category;

  /// Motor bu oturumda yüklenme gördü mü (uyaranı azalttı mı).
  final bool overload;
  final List<String> signals;

  /// Öğretmenin cevabı; henüz etiketlenmediyse null.
  final bool? teacherAgrees;

  bool get labeled => teacherAgrees != null;
}

class ValidationSummary {
  const ValidationSummary({required this.verdicts});

  final List<SessionVerdict> verdicts;

  List<SessionVerdict> get labeled =>
      verdicts.where((v) => v.labeled).toList();

  List<SessionVerdict> get unlabeled =>
      verdicts.where((v) => !v.labeled).toList();

  /// Motor ile öğretmen arasındaki uyum oranı (etiketli oturumlarda).
  double? get agreement {
    final l = labeled;
    if (l.isEmpty) return null;
    return l.where((v) => v.teacherAgrees == true).length / l.length;
  }
}

/// Cihazdaki oturum olaylarından motor tespitlerini çıkarır ve öğretmen
/// etiketleriyle birleştirir.
abstract final class ValidationBuilder {
  static ValidationSummary build(List<TelemetryEvent> events) {
    final labels = <String, bool>{};
    final starts = <String, TelemetryEvent>{};
    final ended = <String>{};
    final escalated = <String, List<String>>{};

    for (final e in events) {
      switch (e.type) {
        case TelemetryEventType.sessionStart:
          starts[e.sessionId] = e;
        case TelemetryEventType.sessionEnd:
        case TelemetryEventType.earlyExit:
          ended.add(e.sessionId);
        case TelemetryEventType.adaptation:
          if (e.data['escalated'] == true) {
            final list = escalated.putIfAbsent(e.sessionId, () => []);
            final raw = e.data['signals'];
            if (raw is List) {
              for (final s in raw) {
                if (s is String && !list.contains(s)) list.add(s);
              }
            }
          }
        case TelemetryEventType.teacherLabel:
          final target = e.data['target'];
          final agrees = e.data['agrees'];
          if (target is String && agrees is bool) labels[target] = agrees;
        default:
          break;
      }
    }

    final verdicts = [
      for (final id in starts.keys)
        if (ended.contains(id))
          SessionVerdict(
            sessionId: id,
            start: starts[id]!.at,
            category: starts[id]!.category ?? '',
            overload: escalated.containsKey(id),
            signals: escalated[id] ?? const [],
            teacherAgrees: labels[id],
          ),
    ]..sort((a, b) => b.start.compareTo(a.start));
    return ValidationSummary(verdicts: verdicts);
  }
}
