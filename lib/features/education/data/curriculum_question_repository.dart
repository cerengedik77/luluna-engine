import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../../core/turkish_text.dart';
import '../../../data/models/education_question.dart';
import '../../../data/models/skill_level.dart';
import '../domain/question_selection.dart';

/// Offline müfredat havuzu (`assets/curriculum/questions.json`).
/// `imageUrl` doluysa runtime'da Gemini görsel üretimi yapılmaz.
class CurriculumQuestionRepository {
  CurriculumQuestionRepository();

  List<EducationQuestion>? _cache;
  static const assetPath = 'assets/curriculum/questions.json';

  Future<List<EducationQuestion>> load() async {
    if (_cache != null) return _cache!;
    try {
      final raw = await rootBundle.loadString(assetPath);
      final list = jsonDecode(raw) as List<dynamic>;
      _cache = [
        for (final e in list)
          if (e is Map)
            fromCurriculumMap(Map<String, dynamic>.from(e)),
      ];
      debugPrint(
        '[Curriculum] ${_cache!.length} soru yüklendi '
        '(${_cache!.where(hasUsableImage).length} görselli)',
      );
    } catch (e) {
      debugPrint('[Curriculum] seed yok/okunamadı: $e');
      _cache = const [];
    }
    return _cache!;
  }

  static EducationQuestion fromCurriculumMap(Map<String, dynamic> map) {
    final area = map['area'] as String?;
    final skill = area == 'language'
        ? SkillArea.language
        : SkillArea.mathematics;
    final category =
        map['category'] as String? ?? map['skill'] as String? ?? 'addition';
    final difficulty =
        SkillTier.values.asNameMap()[map['difficulty'] as String?] ??
            SkillTier.easy;
    final correctAnswer = TurkishText.capitalize(
      '${map['correctAnswer'] ?? map['answer'] ?? ''}',
    );
    final rawChoices = TurkishText.capitalizeAll([
      for (final e in (map['choices'] as List? ?? const [])) '$e',
    ]);
    final choices = sanitizeZeroCountChoices(
      rawChoices,
      correctAnswer: correctAnswer,
    )..shuffle(Random());
    return EducationQuestion(
      id: map['id'] as String? ?? '',
      category: category,
      skill: skill,
      difficulty: difficulty,
      instruction: map['instruction'] as String? ?? '',
      questionText: map['questionText'] as String? ?? '',
      imageUrl: map['imageUrl'] as String?,
      solutionImageUrl:
          map['solutionImageUrl'] as String? ?? map['imageUrl'] as String?,
      choices: choices,
      correctAnswer: correctAnswer,
      explanation: map['explanation'] as String?,
      metadata: {
        'area': area ?? skill.name,
        'curriculum': true,
        'type': 'multipleChoice',
        'needsImage': map['needsImage'] ?? true,
      },
    );
  }

  /// Sayma / sayı şıklarında doğru cevap 0 değilse “0” çeldiricisini kaldırır.
  static List<String> sanitizeZeroCountChoices(
    List<String> choices, {
    required String correctAnswer,
  }) {
    if (correctAnswer.trim() == '0') return List<String>.from(choices);
    final looksNumeric = choices.every(
      (c) => int.tryParse(c.trim()) != null,
    );
    if (!looksNumeric) return List<String>.from(choices);

    final used = <String>{};
    final out = <String>[];
    for (final c in choices) {
      if (c.trim() == '0') continue;
      if (used.add(c)) out.add(c);
    }
    var n = 1;
    while (out.length < choices.length && n < 100) {
      final s = '$n';
      if (s != '0' && used.add(s)) out.add(s);
      n++;
    }
    return out;
  }

  static bool hasUsableImage(EducationQuestion q) => q.hasUsableImage;

  /// Yeterli görselli soru varsa — AI tamamen atlanır.
  Future<List<EducationQuestion>?> pickReady({
    required SkillArea skill,
    required String category,
    required SkillTier difficulty,
    required int count,
    List<String> excludeIds = const [],
  }) async {
    final all = await load();
    final ready = all
        .where(
          (q) =>
              q.skill == skill &&
              q.category == category &&
              q.difficulty == difficulty &&
              hasUsableImage(q),
        )
        .toList();
    if (ready.length < count) {
      debugPrint(
        '[Curriculum] $category/$difficulty görselli ${ready.length}<$count '
        '→ AI/yerel yedek',
      );
      return null;
    }
    debugPrint(
      '[Curriculum] $category/$difficulty — $count görselli soru (Gemini yok)',
    );
    return QuestionSelection.pickWithoutRecent(
      pool: ready,
      recentIds: excludeIds,
      count: count,
    );
  }

  /// Seviyesiz kategoriler (ör. 5N1K): tüm benzersiz görselli sorular, tekrarsız.
  Future<List<EducationQuestion>?> pickAllUnique({
    required SkillArea skill,
    required String category,
  }) async {
    final all = await load();
    final ready = all
        .where(
          (q) =>
              q.skill == skill &&
              q.category == category &&
              hasUsableImage(q),
        )
        .toList()
      ..sort((a, b) {
        final byTier = a.difficulty.index.compareTo(b.difficulty.index);
        if (byTier != 0) return byTier;
        return a.id.compareTo(b.id);
      });

    // Aynı metin/cevap (eski easy/medium/hard kopyaları) tek kalsın.
    final unique = <String, EducationQuestion>{};
    for (final q in ready) {
      final key =
          '${q.questionText.trim().toLowerCase()}|${q.correctAnswer.trim().toLowerCase()}';
      unique.putIfAbsent(key, () => q);
    }
    final out = unique.values.toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (out.isEmpty) {
      debugPrint('[Curriculum] $category — benzersiz görselli soru yok');
      return null;
    }
    debugPrint(
      '[Curriculum] $category — ${out.length} benzersiz soru (seviyesiz)',
    );
    return out;
  }

  /// Sabit metin havuzu (görsel sonra eklenebilir).
  Future<List<EducationQuestion>?> pickBank({
    required SkillArea skill,
    required String category,
    required SkillTier difficulty,
    required int count,
    List<String> excludeIds = const [],
  }) async {
    final all = await load();
    final bank = all
        .where(
          (q) =>
              q.skill == skill &&
              q.category == category &&
              q.difficulty == difficulty,
        )
        .toList();
    if (bank.length < count) return null;
    return QuestionSelection.pickWithoutRecent(
      pool: bank,
      recentIds: excludeIds,
      count: count,
    );
  }
}
