import '../../../data/models/skill_level.dart';
import '../../language/data/language_categories.dart';
import '../../mathematics/data/math_categories.dart';
import '../../tracing/domain/tracing_analyzer.dart';

/// Öğretmenin atayabileceği ödev becerileri — mevcut öğrenci hub’larıyla hizalı.
abstract final class HomeworkCatalog {
  static const assignableSkills = <SkillArea>[
    SkillArea.mathematics,
    SkillArea.language,
    SkillArea.puzzle,
    SkillArea.tracing,
    SkillArea.coloring,
    SkillArea.visualPerception,
    SkillArea.communication,
    SkillArea.dailyLife,
  ];

  static bool isQuestionSession(SkillArea skill) =>
      skill == SkillArea.mathematics || skill == SkillArea.language;

  static List<({String id, String title})> categoriesFor(SkillArea skill) {
    return switch (skill) {
      SkillArea.mathematics => [
          for (final c in MathCategories.mvp) (id: c.id, title: c.title),
        ],
      SkillArea.language => [
          for (final c in LanguageCategories.mvp) (id: c.id, title: c.title),
        ],
      SkillArea.puzzle => const [(id: 'puzzle', title: 'Yapboz')],
      SkillArea.tracing => [
          for (final k in TracingActivityKind.hub)
            (id: k.name, title: k.label),
        ],
      SkillArea.coloring => const [(id: 'coloring', title: 'Boyama')],
      SkillArea.visualPerception => const [
          (id: 'categorization', title: 'Eşleştirme'),
          (id: 'cognition', title: 'Mantık / Veri'),
          (id: 'memory', title: 'Hafıza / Dikkat'),
        ],
      SkillArea.communication => const [
          (id: 'speech', title: 'Konuşma / Sosyal'),
        ],
      SkillArea.dailyLife => const [
          (id: 'aac', title: 'AAC Panosu'),
          (id: 'scenario', title: 'Senaryo'),
        ],
      SkillArea.fineMotor => const [(id: 'tracing', title: 'Çizgi')],
    };
  }

  /// Bir modül denemesinin kategorisini, ödevde seçilen kategoriye çevirir
  /// (ör. hafıza oyunundaki 'match' denemesi 'memory' ödevini karşılar).
  static String hubOf(String category) {
    final c = category.toLowerCase();
    if (c == 'match' || c == 'flash' || c.contains('memory')) return 'memory';
    if (const {
          'patterncomplete',
          'oddone',
          'eventorder',
          'dataread',
          'tally',
          'cognition',
        }.contains(c)) {
      return 'cognition';
    }
    if (c.contains('categor')) return 'categorization';
    if (const {'pronunciation', 'communication', 'emotion', 'speech', 'social'}
        .contains(c)) {
      return 'speech';
    }
    if (c.startsWith('routine') || c.contains('scenario')) return 'scenario';
    if (c.contains('aac')) return 'aac';
    return category;
  }

  /// Bu deneme bu ödevin alanına mı ait?
  static bool attemptFits({
    required SkillArea assignedSkill,
    required String assignedCategory,
    required String attemptSkill,
    required String attemptCategory,
  }) {
    if (assignedCategory.isNotEmpty &&
        (attemptCategory == assignedCategory ||
            hubOf(attemptCategory) == assignedCategory)) {
      return true;
    }
    if (attemptSkill == assignedSkill.name) {
      // Aynı alanda tek kategori varsa ya da kategori belirtilmemişse yeter.
      return assignedCategory.isEmpty ||
          categoriesFor(assignedSkill).length <= 1 ||
          assignedCategory == attemptSkill;
    }
    return false;
  }

  static String? studentRoute({
    required SkillArea skill,
    required String category,
    required SkillTier difficulty,
    required int questionCount,
    required String assignmentId,
  }) {
    final q =
        'count=$questionCount&assignmentId=${Uri.encodeComponent(assignmentId)}';
    return switch (skill) {
      SkillArea.mathematics => '/student/math/$category/${difficulty.name}?$q',
      SkillArea.language => LanguageCategories.isFlatSession(category)
          ? '/student/language/$category?$q'
          : '/student/language/$category/${difficulty.name}?$q',
      SkillArea.puzzle => '/student/puzzle',
      SkillArea.tracing => '/student/tracing/$category',
      SkillArea.coloring => '/student/coloring',
      SkillArea.visualPerception => switch (category) {
          'cognition' => '/student/cognition',
          'memory' => '/student/memory',
          _ => '/student/categorize',
        },
      SkillArea.communication => '/student/speech',
      SkillArea.dailyLife => switch (category) {
          'aac' => '/student/daily-life/aac',
          'scenario' => '/student/daily-life',
          _ => '/student/daily-life',
        },
      SkillArea.fineMotor => '/student/tracing',
    };
  }
}
