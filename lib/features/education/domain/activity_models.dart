import '../../../data/models/education_question.dart';

/// Aktivite denemesi — analytics (PHASE 7) için temel kayıt.
class ActivityAttempt {
  const ActivityAttempt({
    required this.id,
    required this.studentId,
    required this.skill,
    required this.category,
    required this.difficulty,
    required this.questionId,
    required this.givenAnswer,
    required this.correct,
    required this.attemptedAt,
    this.durationMs,
    this.deviationScore,
  });

  final String id;
  final String studentId;
  final String skill;
  final String category;
  final String difficulty;
  final String questionId;
  final String givenAnswer;
  final bool correct;
  final DateTime attemptedAt;
  final int? durationMs;

  /// Path takip sapması (px) — motor beceriler (Faz 11).
  final double? deviationScore;

  Map<String, dynamic> toMap() => {
        'id': id,
        'studentId': studentId,
        'skill': skill,
        'category': category,
        'difficulty': difficulty,
        'questionId': questionId,
        'givenAnswer': givenAnswer,
        'correct': correct,
        'attemptedAt': attemptedAt.toIso8601String(),
        'durationMs': durationMs,
        'deviationScore': deviationScore,
      };

  factory ActivityAttempt.fromMap(Map<String, dynamic> map) {
    return ActivityAttempt(
      id: map['id'] as String? ?? '',
      studentId: map['studentId'] as String? ?? '',
      skill: map['skill'] as String? ?? '',
      category: map['category'] as String? ?? '',
      difficulty: map['difficulty'] as String? ?? '',
      questionId: map['questionId'] as String? ?? '',
      givenAnswer: map['givenAnswer'] as String? ?? '',
      correct: map['correct'] as bool? ?? false,
      attemptedAt:
          DateTime.tryParse(map['attemptedAt'] as String? ?? '') ??
              DateTime.now(),
      durationMs: map['durationMs'] as int?,
      deviationScore: (map['deviationScore'] as num?)?.toDouble(),
    );
  }
}

class ActivitySessionResult {
  const ActivitySessionResult({
    required this.skill,
    required this.category,
    required this.difficulty,
    required this.total,
    required this.correctCount,
    required this.wrongCount,
    required this.attempts,
    required this.finishedAt,
  });

  final String skill;
  final String category;
  final String difficulty;
  final int total;
  final int correctCount;
  final int wrongCount;
  final List<ActivityAttempt> attempts;
  final DateTime finishedAt;

  /// İlk denemede doğru bilinen soru sayısı.
  /// (Yanlış sonrası tekrar ederek tamamlanan sorular buraya girmez.)
  int get firstTryCorrectCount {
    final firstByQuestion = <String, ActivityAttempt>{};
    for (final a in attempts) {
      firstByQuestion.putIfAbsent(a.questionId, () => a);
    }
    return [
      for (final a in firstByQuestion.values)
        if (a.correct) a,
    ].length;
  }

  /// İlk deneme başarı oranı — tekrarlarla tamamlanan oturumda da dürüst skor.
  double get scorePercent =>
      total == 0 ? 0 : (firstTryCorrectCount / total) * 100;

  /// Yanlış denenen sorular (doğru cevap gösterilmez).
  List<SessionMistakeSummary> mistakesFor(
    List<EducationQuestion> questions,
  ) {
    final byId = <String, List<ActivityAttempt>>{};
    for (final a in attempts) {
      byId.putIfAbsent(a.questionId, () => []).add(a);
    }
    final out = <SessionMistakeSummary>[];
    for (var i = 0; i < questions.length; i++) {
      final q = questions[i];
      final list = byId[q.id] ?? const <ActivityAttempt>[];
      final wrong = [for (final a in list) if (!a.correct) a];
      if (wrong.isEmpty) continue;
      out.add(
        SessionMistakeSummary(
          questionId: q.id,
          questionNumber: i + 1,
          instruction: q.instruction,
          questionText: q.questionText,
          wrongCount: wrong.length,
          wrongAnswers: [
            for (final a in wrong)
              if (a.givenAnswer.trim().isNotEmpty) a.givenAnswer,
          ],
        ),
      );
    }
    return out;
  }
}

/// Oturum sonunda hata özeti — doğru cevap bilerek yok.
class SessionMistakeSummary {
  const SessionMistakeSummary({
    required this.questionId,
    required this.questionNumber,
    required this.instruction,
    required this.questionText,
    required this.wrongCount,
    this.wrongAnswers = const [],
  });

  final String questionId;
  final int questionNumber;
  final String instruction;
  final String questionText;
  final int wrongCount;
  final List<String> wrongAnswers;
}

/// Modül kategori tanımı.
class ActivityCategoryDef {
  const ActivityCategoryDef({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    this.tag,
  });

  final String id;
  final String title;
  final String description;
  /// Material icon anahtarı (UI map eder).
  final String iconName;
  /// Stitch satırında renkli etiket (ör. "1-20 Arası").
  final String? tag;
}
