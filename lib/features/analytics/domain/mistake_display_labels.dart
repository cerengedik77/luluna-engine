import '../../../data/models/skill_level.dart';
import 'analytics_service.dart';

/// Veli / öğretmen hata listesi — teknik ID yerine Türkçe, kısa metinler.
abstract final class MistakeDisplayLabels {
  static String difficultyLabel(String raw) {
    final key = raw.trim().toLowerCase();
    if (key.isEmpty) return '—';
    return SkillTier.values.asNameMap()[key]?.label ??
        switch (key) {
          'beginner' => 'Kolay',
          'advanced' => 'Zor',
          _ => _titleCase(key),
        };
  }

  /// Örn. `math-number_recognition-0-3-elma` → `Sayı Tanıma · Kolay · 1. soru`
  static String questionSummary({
    required String questionId,
    required String category,
    required String difficulty,
  }) {
    final cat = AnalyticsService.categoryLabel(category);
    final diff = difficultyLabel(difficulty);
    final index = _questionIndex(questionId, category);
    if (index != null) {
      return '$cat · $diff · ${index + 1}. soru';
    }
    return '$cat · $diff';
  }

  static int? _questionIndex(String questionId, String category) {
    final id = questionId.trim();
    if (id.isEmpty) return null;

    final cat = RegExp.escape(category.trim());
    if (cat.isNotEmpty) {
      final withCategory = RegExp('^(?:math|lang)-$cat-(\\d+)');
      final m = withCategory.firstMatch(id);
      if (m != null) return int.tryParse(m.group(1)!);
    }

    final patterns = <RegExp>[
      RegExp(r'^math-(?:add|sub|mul|div|frac|wp)-(?:easy|medium|hard)-(\d+)'),
      RegExp(r'^math-(?:order|rhythm|fill|tally|table-max|table-min|table-count|table-daily)-(\d+)'),
      RegExp(r'^lang-[a-z0-9]+-(?:easy|medium|hard)-(\d+)'),
      RegExp(r'^lang-concept-(\d+)'),
      RegExp(r'^lang-[a-z]+-(\d+)'),
    ];
    for (final p in patterns) {
      final m = p.firstMatch(id);
      if (m != null) return int.tryParse(m.group(1)!);
    }
    return null;
  }

  static String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }
}
