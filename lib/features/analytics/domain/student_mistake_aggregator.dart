import '../../education/domain/activity_models.dart';
import 'analytics_service.dart';
import 'mistake_display_labels.dart';

/// Öğretmen için çapraz oturum hata özeti — soru / kategori bazlı.
class StudentMistakeGroup {
  const StudentMistakeGroup({
    required this.questionId,
    required this.category,
    required this.skill,
    required this.difficulty,
    required this.wrongCount,
    required this.wrongAnswers,
    required this.lastAttemptedAt,
  });

  final String questionId;
  final String category;
  final String skill;
  final String difficulty;
  final int wrongCount;
  final List<String> wrongAnswers;
  final DateTime lastAttemptedAt;

  String get categoryLabel => AnalyticsService.categoryLabel(category);

  String get skillLabel => AnalyticsService.skillKeyLabel(skill);

  String get difficultyLabel => MistakeDisplayLabels.difficultyLabel(difficulty);

  /// Veli/öğretmen için kısa Türkçe soru özeti (teknik ID gösterilmez).
  String get questionDisplayLabel => MistakeDisplayLabels.questionSummary(
        questionId: questionId,
        category: category,
        difficulty: difficulty,
      );
}

abstract final class StudentMistakeAggregator {
  /// Yanlış denemeleri soru + kategori ile gruplar; en sık hatalı üstte.
  static List<StudentMistakeGroup> fromAttempts(
    List<ActivityAttempt> attempts, {
    int? limit,
  }) {
    final wrong = [for (final a in attempts) if (!a.correct) a];
    if (wrong.isEmpty) return const [];

    final buckets = <String, List<ActivityAttempt>>{};
    for (final a in wrong) {
      final key = '${a.category}::${a.questionId}';
      buckets.putIfAbsent(key, () => []).add(a);
    }

    final groups = <StudentMistakeGroup>[];
    for (final list in buckets.values) {
      list.sort((a, b) => b.attemptedAt.compareTo(a.attemptedAt));
      final seen = <String>{};
      final answers = <String>[];
      for (final a in list) {
        final g = a.givenAnswer.trim();
        if (g.isEmpty) continue;
        final norm = g.toLowerCase();
        if (seen.add(norm)) answers.add(g);
      }
      final first = list.first;
      groups.add(
        StudentMistakeGroup(
          questionId: first.questionId,
          category: first.category,
          skill: first.skill,
          difficulty: first.difficulty,
          wrongCount: list.length,
          wrongAnswers: answers,
          lastAttemptedAt: first.attemptedAt,
        ),
      );
    }

    groups.sort((a, b) {
      final byCount = b.wrongCount.compareTo(a.wrongCount);
      if (byCount != 0) return byCount;
      return b.lastAttemptedAt.compareTo(a.lastAttemptedAt);
    });

    if (limit != null && groups.length > limit) {
      return groups.take(limit).toList();
    }
    return groups;
  }

  static int totalWrongAttempts(List<ActivityAttempt> attempts) =>
      attempts.where((a) => !a.correct).length;
}
