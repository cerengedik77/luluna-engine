import 'dart:math';

import '../../../data/models/education_question.dart';
import 'activity_models.dart';

/// Son N denemede görülen soruları (mümkünse) tekrar gösterme politikası.
/// Mock ve Supabase yolları aynı fonksiyonu kullanır.
abstract final class QuestionSelection {
  static const recentWindow = 10;
  static const minPoolSize = 10;

  /// Aynı kategori + zorluk için en son görülen benzersiz questionId listesi.
  static List<String> recentQuestionIds({
    required List<ActivityAttempt> attempts,
    required String category,
    required String difficulty,
    int window = recentWindow,
  }) {
    final filtered = attempts
        .where((a) => a.category == category && a.difficulty == difficulty)
        .toList()
      ..sort((a, b) => b.attemptedAt.compareTo(a.attemptedAt));
    final ids = <String>[];
    for (final a in filtered) {
      if (!ids.contains(a.questionId)) ids.add(a.questionId);
      if (ids.length >= window) break;
    }
    return ids;
  }

  /// İçerik parmak izi — aynı metin/cevap farklı id ile tekrar etmesin.
  static String contentKey(EducationQuestion q) =>
      '${q.category}|${q.difficulty.name}|${q.questionText.trim()}|${q.correctAnswer}';

  /// Oturum içi tekillik anahtarı.
  /// Sayı tanımada aynı sayı = aynı soru.
  /// Toplama/çıkarmada aynı işlem (ör. 7−3) = aynı soru (nesne farklı olsa bile).
  static String sessionKey(EducationQuestion q) {
    final cat = q.category;
    final tier = q.difficulty.name;
    if (cat == 'number_recognition' ||
        cat == 'learn_numbers' ||
        cat == 'learn_digits') {
      return '$cat|$tier|n:${q.correctAnswer.trim()}';
    }
    if (cat == 'addition' || cat == 'subtraction') {
      final nums = RegExp(r'\d+')
          .allMatches(q.questionText)
          .map((m) => m.group(0)!)
          .toList();
      if (nums.length >= 2) {
        final op = cat == 'addition' ? '+' : '-';
        return '$cat|$tier|op:${nums[0]}$op${nums[1]}';
      }
    }
    if (cat == 'multiplication' || cat == 'division') {
      final a = q.metadata['a'];
      final b = q.metadata['b'];
      if (a != null && b != null) {
        final op = cat == 'multiplication' ? '×' : '÷';
        return '$cat|$tier|op:$a$op$b';
      }
      final nums = RegExp(r'\d+')
          .allMatches(q.questionText)
          .map((m) => m.group(0)!)
          .toList();
      if (nums.length >= 2) {
        final op = cat == 'multiplication' ? '×' : '÷';
        return '$cat|$tier|op:${nums[0]}$op${nums[1]}';
      }
    }
    return contentKey(q);
  }

  /// Havuz [recentIds] uzunluğundan büyükse recent hariç tutulur; değilse tekrar serbest.
  /// Oturum içinde id ve [sessionKey] olarak benzersiz seçilir — asla doldurma tekrarı yok.
  static List<EducationQuestion> pickWithoutRecent({
    required List<EducationQuestion> pool,
    required List<String> recentIds,
    required int count,
    Random? random,
  }) {
    if (pool.isEmpty || count <= 0) return const [];
    final rng = random ?? Random();
    final allowRepeatFromRecent = pool.length <= recentIds.length;

    List<EducationQuestion> candidates;
    if (allowRepeatFromRecent) {
      candidates = [...pool];
    } else {
      candidates =
          pool.where((q) => !recentIds.contains(q.id)).toList(growable: false);
      if (candidates.isEmpty) candidates = [...pool];
    }

    // Önce oturum anahtarına göre tekilleştir.
    final byKey = <String, EducationQuestion>{};
    for (final q in candidates) {
      byKey.putIfAbsent(sessionKey(q), () => q);
    }
    final uniquePool = byKey.values.toList()..shuffle(rng);

    final result = <EducationQuestion>[];
    final usedIds = <String>{};
    final usedKeys = <String>{};

    for (final q in uniquePool) {
      if (result.length >= count) break;
      final key = sessionKey(q);
      if (!usedIds.add(q.id)) continue;
      if (!usedKeys.add(key)) continue;
      result.add(q);
    }

    // Benzersiz soru yetmiyorsa: kalan adaylardan yalnızca henüz kullanılmayanları ekle.
    // Tekrar (aynı id / aynı sessionKey) asla eklenmez.
    if (result.length < count) {
      final rest = [...candidates]..shuffle(rng);
      for (final q in rest) {
        if (result.length >= count) break;
        final key = sessionKey(q);
        if (usedKeys.contains(key)) continue;
        if (!usedIds.add(q.id)) continue;
        usedKeys.add(key);
        result.add(q);
      }
    }

    return result;
  }

  /// Üreticiden büyük havuz alıp recent filtresi uygular.
  static List<EducationQuestion> fromGenerator({
    required List<EducationQuestion> Function(int poolSize) buildPool,
    required List<String> recentIds,
    required int count,
    Random? random,
  }) {
    final poolSize = max(minPoolSize, count * 2);
    final raw = buildPool(poolSize);
    final unique = <String, EducationQuestion>{};
    for (final q in raw) {
      unique.putIfAbsent(sessionKey(q), () => q);
    }
    return pickWithoutRecent(
      pool: unique.values.toList(),
      recentIds: recentIds,
      count: count,
      random: random,
    );
  }

  /// Listeyi oturum anahtarına göre tekrarsız kısaltır (öğretmen birleşimi sonrası).
  static List<EducationQuestion> dedupeSession(
    List<EducationQuestion> questions,
  ) {
    final out = <EducationQuestion>[];
    final used = <String>{};
    for (final q in questions) {
      if (used.add(sessionKey(q))) out.add(q);
    }
    return out;
  }
}
