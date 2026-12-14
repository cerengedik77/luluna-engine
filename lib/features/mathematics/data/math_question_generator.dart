import 'dart:math';

import '../../../data/models/education_question.dart';
import '../../../data/models/skill_level.dart';
import '../../education/domain/activity_engine.dart';
import '../../education/domain/question_selection.dart';
import '../../education/domain/scene_visual_spec.dart';

/// Matematik soru üretici — seviye ve kategoriye göre üretir.
class MathQuestionGenerator implements QuestionGenerator {
  MathQuestionGenerator({Random? random}) : _rng = random ?? Random();

  final Random _rng;

  @override
  SkillArea get skill => SkillArea.mathematics;

  @override
  List<EducationQuestion> generate({
    required String category,
    required SkillTier difficulty,
    int count = 10,
    List<String> excludeIds = const [],
  }) {
    final pool = <String, EducationQuestion>{};
    final target = max(QuestionSelection.minPoolSize, count * 3);
    for (var i = 0; i < 120 && pool.length < target; i++) {
      final q = _one(category: category, difficulty: difficulty, index: i);
      final stableId = _stableId(q);
      final built = EducationQuestion(
        id: stableId,
        category: q.category,
        skill: q.skill,
        difficulty: q.difficulty,
        instruction: q.instruction,
        questionText: q.questionText,
        imageUrl: q.imageUrl ?? 'mock://math/${q.category}',
        solutionImageUrl:
            q.solutionImageUrl ?? 'mock://math/${q.category}/solution',
        audioUrl: q.audioUrl,
        choices: q.choices,
        correctAnswer: q.correctAnswer,
        explanation: q.explanation,
        metadata: q.metadata,
      );
      pool.putIfAbsent(QuestionSelection.sessionKey(built), () => built);
    }
    return QuestionSelection.pickWithoutRecent(
      pool: pool.values.toList(),
      recentIds: excludeIds,
      count: count,
      random: _rng,
    );
  }

  String _stableId(EducationQuestion q) {
    final key =
        '${q.category}|${q.difficulty.name}|${q.questionText}|${q.correctAnswer}';
    return 'math-${q.category}-${q.difficulty.name}-${key.hashCode.abs()}';
  }

  EducationQuestion _one({
    required String category,
    required SkillTier difficulty,
    required int index,
  }) {
    return switch (category) {
      'learn_numbers' || 'learn_digits' || 'number_recognition' =>
        _numberRecognition(difficulty, index, category),
      'number_ordering' => _numberOrdering(difficulty, index),
      'rhythmic_counting' => _rhythmic(difficulty, index),
      'fill_blank' => _fillBlank(difficulty, index),
      'addition' => _addition(difficulty, index),
      'subtraction' => _subtraction(difficulty, index),
      'multiplication' => _multiplication(difficulty, index),
      'division' => _division(difficulty, index),
      'fractions' => _fractions(difficulty, index),
      'word_problems' => _wordProblem(difficulty, index),
      'chart_reading' || 'table_reading' => _table(difficulty, index, category),
      'tally' => _tally(difficulty, index),
      _ => _addition(difficulty, index),
    };
  }

  int _maxFor(SkillTier d) => switch (d) {
        SkillTier.easy => 10,
        SkillTier.medium => 20,
        SkillTier.hard => 50,
      };

  /// Sayı şıkları — doğru cevap 0 değilse “0” asla çeldirici olmaz
  /// (görsel sayma / kaç tane sorularında sıfır anlamsız).
  List<String> _choicesAround(int correct, {int count = 4}) {
    final minChoice = correct <= 0 ? 0 : 1;
    final set = <int>{correct};
    var guard = 0;
    while (set.length < count && guard < 100) {
      guard++;
      final delta = _rng.nextInt(5) + 1;
      final candidate = _rng.nextBool()
          ? correct + delta
          : (correct - delta).clamp(minChoice, 999);
      if (candidate == 0 && correct != 0) continue;
      set.add(candidate);
    }
    var step = 1;
    while (set.length < count && step < 40) {
      final up = correct + step;
      if (up <= 999) set.add(up);
      if (set.length >= count) break;
      final down = correct - step;
      if (down >= minChoice && (down != 0 || correct == 0)) {
        set.add(down);
      }
      step++;
    }
    final list = set.take(count).map((e) => '$e').toList()..shuffle(_rng);
    return list;
  }

  static const _countObjects = [
    'elma',
    'top',
    'kalem',
    'kitap',
    'balık',
    'yıldız',
    'çiçek',
    'araba',
    'kuş',
    'karpuz',
  ];

  /// Cevap eğilimi (katı sınır yok; seviyeler örtüşebilir).
  /// Kolay ~1–6, orta ~4–11, zor ~8+ (ör. kolayda 6, zorda 8–9 olabilir).
  int _resultForTier(SkillTier d, int index) {
    return switch (d) {
      SkillTier.easy => 1 + (index % 6), // 1–6
      SkillTier.medium => 4 + (index % 8), // 4–11
      SkillTier.hard => 8 + (index % 8), // 8–15
    };
  }

  (int, int) _addendsForSum(int sum, int index) {
    final a = 1 + (index % (sum - 1).clamp(1, sum - 1));
    final b = sum - a;
    return (a, b);
  }

  (int, int) _subPartsForDiff(int diff, int index) {
    final take = 1 + (index % 5);
    return (diff + take, take);
  }

  EducationQuestion _numberRecognition(
    SkillTier d,
    int index,
    String category,
  ) {
    final obj = _countObjects[index % _countObjects.length];
    // Kolay 1–5 · Orta 3–8 · Zor 6–10.
    final n = switch (d) {
      SkillTier.easy => 1 + (index % 5),
      SkillTier.medium => 3 + (index % 6),
      SkillTier.hard => 6 + (index % 5),
    };
    return EducationQuestion(
      id: 'math-$category-$index-$n-$obj',
      category: category,
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: 'Görsele bak. Kaç tane var?',
      questionText: 'Görselde kaç $obj vardır?',
      choices: _choicesAround(n),
      correctAnswer: '$n',
      explanation: '$n $obj var.',
      metadata: {
        'type': 'multipleChoice',
        'count': n,
        'object': obj,
      },
    );
  }

  EducationQuestion _numberOrdering(SkillTier d, int index) {
    final start = _rng.nextInt(_maxFor(d) - 3) + 1;
    final nums = [start, start + 1, start + 2];
    if (d != SkillTier.easy) nums.add(start + 3);
    if (d == SkillTier.hard) nums.add(start + 4);
    final shuffled = [...nums]..shuffle(_rng);
    return EducationQuestion(
      id: 'math-order-$index-$start',
      category: 'number_ordering',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: 'Küçükten büyüğe sırala.',
      questionText: shuffled.join(' · '),
      choices: shuffled.map((e) => '$e').toList(),
      correctAnswer: nums.join(','),
      explanation: 'Doğru sıra: ${nums.join(', ')}',
      metadata: {
        'type': 'order',
        'items': shuffled.map((e) => '$e').toList(),
        'correctOrder': nums.map((e) => '$e').toList(),
      },
    );
  }

  EducationQuestion _rhythmic(SkillTier d, int index) {
    final step = switch (d) {
      SkillTier.easy => 2,
      SkillTier.medium => (index % 2 == 0) ? 2 : 5,
      SkillTier.hard => [2, 5, 10][index % 3],
    };
    final start = step * (1 + (index % 4));
    final seq = [start, start + step, start + 2 * step, start + 3 * step];
    final missingIdx = 1 + (index % 3);
    final missing = seq[missingIdx];
    final shown = seq.map((e) => e == missing ? '?' : '$e').join(' - ');
    return EducationQuestion(
      id: 'math-rhythm-$index-$step-$start',
      category: 'rhythmic_counting',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: '$step’şer ritmik say.',
      questionText: shown,
      choices: _choicesAround(missing),
      correctAnswer: '$missing',
      explanation: '$step’şer sayınca eksik sayı $missing olur.',
      metadata: const {'type': 'multipleChoice'},
    );
  }

  EducationQuestion _fillBlank(SkillTier d, int index) {
    final start = _rng.nextInt(15) + 1;
    final holes = switch (d) {
      SkillTier.easy => 1,
      SkillTier.medium => 2,
      SkillTier.hard => 3,
    };
    final values = List.generate(5, (i) => start + i);
    final holeIndexes = <int>{};
    while (holeIndexes.length < holes) {
      holeIndexes.add(_rng.nextInt(values.length));
    }
    final firstHole = holeIndexes.reduce((a, b) => a < b ? a : b);
    final text = [
      for (var i = 0; i < values.length; i++)
        holeIndexes.contains(i) ? '?' : '${values[i]}',
    ].join(' - ');
    final ans = values[firstHole];
    return EducationQuestion(
      id: 'math-fill-$index-$start',
      category: 'fill_blank',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: 'İlk boşluğa gelecek sayıyı seç.',
      questionText: text,
      choices: _choicesAround(ans),
      correctAnswer: '$ans',
      explanation: 'Dizi: ${values.join(', ')}',
      metadata: {
        'type': 'multipleChoice',
        'sequence': values,
        'holes': holeIndexes.toList(),
      },
    );
  }

  EducationQuestion _addition(SkillTier d, int index) {
    // Toplam eğilimi: kolay ~2–7, orta ~5–12, zor ~8–16 (örtüşmeli).
    final sum = switch (d) {
      SkillTier.easy => 2 + (index % 6), // 2–7
      SkillTier.medium => 5 + (index % 8), // 5–12
      SkillTier.hard => 8 + (index % 9), // 8–16
    };
    final (a, b) = _addendsForSum(sum, index);
    final story = SceneVisualSpec.mathAddStory(index: index, a: a, b: b);
    final distractorNote = d == SkillTier.hard
        ? '\n(${story.spec.character} ${8 + index % 5} yaşında — bu bilgi gerekmez.)'
        : '';
    return EducationQuestion(
      id: 'math-add-${d.name}-$index-$a-$b',
      category: 'addition',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: d == SkillTier.hard
          ? 'Gerekli bilgiyi bul ve çöz.'
          : d == SkillTier.easy
              ? 'Görsele bak, toplamı bul.'
              : 'Problemi oku ve görsele bak.',
      questionText: '${story.text}$distractorNote',
      imageUrl: 'mock://math/addition/${story.spec.template}',
      solutionImageUrl:
          'mock://math/addition/${story.spec.template}/solution',
      choices: _choicesAround(sum),
      correctAnswer: '$sum',
      explanation: story.explanation,
      metadata: {
        'type': 'multipleChoice',
        'a': a,
        'b': b,
        'sceneVisual': story.spec.toMap(),
        if (d == SkillTier.hard) 'twoStep': true,
      },
    );
  }

  EducationQuestion _subtraction(SkillTier d, int index) {
    // Fark eğilimi: kolay ~1–6, orta ~4–10, zor ~6–14 (örtüşmeli).
    final diff = switch (d) {
      SkillTier.easy => 1 + (index % 6),
      SkillTier.medium => 4 + (index % 7),
      SkillTier.hard => 6 + (index % 9),
    };
    final (start, take) = _subPartsForDiff(diff, index);
    final story =
        SceneVisualSpec.mathSubStory(index: index, start: start, take: take);
    final distractor = d == SkillTier.hard
        ? '\n(${story.spec.character} ${9 + index % 4} yaşında — gerekmez.)'
        : '';
    return EducationQuestion(
      id: 'math-sub-${d.name}-$index-$start-$take',
      category: 'subtraction',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: d == SkillTier.hard
          ? 'Gerekli bilgiyi bul ve çöz.'
          : 'Problemi oku ve görsele bak.',
      questionText: '${story.text}$distractor',
      imageUrl: 'mock://math/subtraction/${story.spec.template}',
      solutionImageUrl:
          'mock://math/subtraction/${story.spec.template}/solution',
      choices: _choicesAround(diff),
      correctAnswer: '$diff',
      explanation: story.explanation,
      metadata: {
        'type': 'multipleChoice',
        'a': start,
        'b': take,
        'sceneVisual': story.spec.toMap(),
        if (d == SkillTier.hard) 'twoStep': true,
      },
    );
  }

  EducationQuestion _multiplication(SkillTier d, int index) {
    return switch (d) {
      SkillTier.easy => () {
          final groups = 2 + (index % 3);
          final each = 2 + ((index ~/ 3) % 3);
          final p = groups * each;
          final obj = _countObjects[index % _countObjects.length];
          return EducationQuestion(
            id: 'math-mul-e-$index-$groups-$each-$obj',
            category: 'multiplication',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Grupları say. Toplamı bul.',
            questionText:
                '$groups grup $obj vardır. Her grupta $each tane vardır. Toplam kaç $obj vardır?',
            choices: _choicesAround(p),
            correctAnswer: '$p',
            explanation: '$groups × $each = $p',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'multiply',
              'a': groups,
              'b': each,
              'object': obj,
            },
          );
        }(),
      SkillTier.medium => () {
          final groups = 2 + (index % 3);
          final each = 2 + ((index ~/ 3) % 4);
          final p = groups * each;
          final obj = _countObjects[(index + 3) % _countObjects.length];
          return EducationQuestion(
            id: 'math-mul-m-$index-$groups-$each-$obj',
            category: 'multiplication',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Grupları say. Toplamı bul.',
            questionText:
                '$groups grup $obj vardır. Her grupta $each tane vardır. Toplam kaç $obj vardır?',
            choices: _choicesAround(p),
            correctAnswer: '$p',
            explanation: '$groups × $each = $p',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'multiply',
              'a': groups,
              'b': each,
              'object': obj,
            },
          );
        }(),
      SkillTier.hard => () {
          final groups = 3 + (index % 2);
          final each = 2 + ((index ~/ 2) % 3);
          final p = groups * each;
          final obj = _countObjects[(index + 5) % _countObjects.length];
          return EducationQuestion(
            id: 'math-mul-h-$index-$groups-$each-$obj',
            category: 'multiplication',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Grupları say. Toplamı bul.',
            questionText:
                '$groups grup $obj vardır. Her grupta $each tane vardır. Toplam kaç $obj vardır?',
            choices: _choicesAround(p),
            correctAnswer: '$p',
            explanation: '$groups × $each = $p',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'multiply',
              'a': groups,
              'b': each,
              'object': obj,
            },
          );
        }(),
    };
  }

  EducationQuestion _division(SkillTier d, int index) {
    return switch (d) {
      SkillTier.easy => () {
          final groups = 2;
          final each = 2 + (index % 4); // 2–5
          final total = groups * each;
          final obj = _countObjects[index % _countObjects.length];
          return EducationQuestion(
            id: 'math-div-e-$index-$total-$groups',
            category: 'division',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Eşit paylaş.',
            questionText:
                '$total $obj $groups kutuya eşit paylaşılıyor. '
                'Her kutuda kaç $obj olur?',
            choices: _choicesAround(each),
            correctAnswer: '$each',
            explanation: '$total ÷ $groups = $each',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'divide',
              'a': total,
              'b': groups,
              'object': obj,
            },
          );
        }(),
      SkillTier.medium => () {
          final boxes = 2 + (index % 2); // 2–3
          final each = 3 + ((index ~/ 2) % 2); // 3–4
          final total = boxes * each;
          final obj = _countObjects[index % _countObjects.length];
          return EducationQuestion(
            id: 'math-div-m-$index-$total-$boxes',
            category: 'division',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Eşit paylaş.',
            questionText:
                '$total $obj $boxes kutuya eşit paylaşılıyor. '
                'Her kutuda kaç $obj olur?',
            choices: _choicesAround(each),
            correctAnswer: '$each',
            explanation: '$total ÷ $boxes = $each',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'divide',
              'a': total,
              'b': boxes,
              'object': obj,
            },
          );
        }(),
      SkillTier.hard => () {
          final boxes = 3 + (index % 2); // 3–4
          final each = 3 + ((index ~/ 2) % 2); // 3–4
          final total = boxes * each;
          final obj = _countObjects[index % _countObjects.length];
          return EducationQuestion(
            id: 'math-div-h-$index-$total-$boxes',
            category: 'division',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Eşit paylaş.',
            questionText:
                '$total $obj $boxes kutuya eşit paylaşılıyor. '
                'Her kutuda kaç $obj olur?',
            choices: _choicesAround(each),
            correctAnswer: '$each',
            explanation: '$total ÷ $boxes = $each',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'divide',
              'a': total,
              'b': boxes,
              'object': obj,
            },
          );
        }(),
    };
  }

  /// Temel kesir: yarım / çeyrek / bir bütünün parçası.
  EducationQuestion _fractions(SkillTier d, int index) {
    return switch (d) {
      SkillTier.easy => () {
          const configs = <(int whole, int shaded, String answer, List<String> choices)>[
            (2, 1, '1/2', ['1/2', '1/4', '1/3', '2/2']),
            (4, 1, '1/4', ['1/4', '1/2', '1/3', '2/4']),
            (4, 2, '1/2', ['1/2', '1/4', '3/4', '2/2']),
            (4, 3, '3/4', ['3/4', '1/4', '1/2', '2/4']),
            (3, 1, '1/3', ['1/3', '1/2', '2/3', '1/4']),
            (3, 2, '2/3', ['2/3', '1/3', '1/2', '3/3']),
            (6, 1, '1/6', ['1/6', '1/2', '1/3', '2/6']),
            (6, 3, '1/2', ['1/2', '1/3', '1/6', '3/6']),
            (8, 2, '1/4', ['1/4', '1/2', '1/8', '2/8']),
            (8, 4, '1/2', ['1/2', '1/4', '1/8', '4/8']),
          ];
          final c = configs[index % configs.length];
          final parts = List.generate(
            c.$1,
            (i) => i < c.$2 ? '■' : '□',
          ).join(' ');
          return EducationQuestion(
            id: 'math-frac-e-${c.$1}-${c.$2}-${c.$3}',
            category: 'fractions',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Boyalı kısmı bul.',
            questionText: '$parts\n\nBoyalı kısım hangi kesirdir?',
            choices: c.$4,
            correctAnswer: c.$3,
            explanation: '${c.$2} / ${c.$1} = ${c.$3}',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'fraction_basic',
              'numerator': c.$2,
              'denominator': c.$1,
              'whole': c.$1,
              'shaded': c.$2,
            },
          );
        }(),
      SkillTier.medium => () {
          final total = [4, 6, 8, 10, 12][index % 5];
          final obj = _countObjects[index % _countObjects.length];
          final half = total ~/ 2;
          return EducationQuestion(
            id: 'math-frac-m-$total-$obj',
            category: 'fractions',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Yarısını bul.',
            questionText: '$total $obj vardır. Yarısı kaç $obj olur?',
            choices: _choicesAround(half),
            correctAnswer: '$half',
            explanation: '$total ÷ 2 = $half (1/2)',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'fraction_basic',
              'numerator': 1,
              'denominator': 2,
              'whole': total,
              'a': total,
              'b': 2,
              'object': obj,
            },
          );
        }(),
      SkillTier.hard => () {
          const configs = <(int total, int parts, String label)>[
            (4, 4, 'çeyrek'),
            (8, 4, 'çeyrek'),
            (12, 4, 'çeyrek'),
            (6, 3, 'üçte bir'),
            (9, 3, 'üçte bir'),
            (12, 3, 'üçte bir'),
            (10, 5, 'beşte bir'),
            (8, 4, 'çeyrek'),
            (6, 3, 'üçte bir'),
            (4, 4, 'çeyrek'),
          ];
          final c = configs[index % configs.length];
          final piece = c.$1 ~/ c.$2;
          final obj = _countObjects[index % _countObjects.length];
          final partWord = switch (c.$3) {
            'çeyrek' => 'çeyreği',
            'üçte bir' => 'üçte biri',
            _ => 'beşte biri',
          };
          return EducationQuestion(
            id: 'math-frac-h-${c.$1}-${c.$2}-$obj',
            category: 'fractions',
            skill: SkillArea.mathematics,
            difficulty: d,
            instruction: 'Kesiri bul.',
            questionText: '${c.$1} $obj vardır. $partWord kaç $obj olur?',
            choices: _choicesAround(piece),
            correctAnswer: '$piece',
            explanation: '${c.$1} ÷ ${c.$2} = $piece',
            metadata: {
              'type': 'multipleChoice',
              'operationType': 'fraction_basic',
              'numerator': 1,
              'denominator': c.$2,
              'whole': c.$1,
            },
          );
        }(),
    };
  }

  EducationQuestion _wordProblem(SkillTier d, int index) {
    final sum = switch (d) {
      SkillTier.easy => 2 + (index % 6),
      SkillTier.medium => 5 + (index % 8),
      SkillTier.hard => 8 + (index % 9),
    };
    final (a, b) = _addendsForSum(sum, index);
    final story = SceneVisualSpec.mathAddStory(index: index, a: a, b: b);
    final distractor = d == SkillTier.hard
        ? '\n(${story.spec.character} ${7 + index % 6} yaşında — gerekmez.)'
        : '';
    return EducationQuestion(
      id: 'math-wp-${d.name}-$index-$a-$b',
      category: 'word_problems',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: d == SkillTier.hard
          ? 'Gerekli bilgiyi bul ve çöz.'
          : 'Problemi oku ve görsele bak.',
      questionText: '${story.text}$distractor',
      imageUrl: 'mock://math/wp/${story.spec.template}',
      solutionImageUrl: 'mock://math/wp/${story.spec.template}/solution',
      choices: _choicesAround(sum),
      correctAnswer: '$sum',
      explanation: story.explanation,
      metadata: {
        'type': 'multipleChoice',
        'a': a,
        'b': b,
        'sceneVisual': story.spec.toMap(),
        if (d == SkillTier.hard) 'twoStep': true,
      },
    );
  }

  EducationQuestion _table(SkillTier d, int index, String category) {
    const names = ['Ayşe', 'Mehmet', 'Merve', 'Aslı'];
    const days = ['Pzt', 'Sal', 'Çar', 'Per', 'Cum'];
    final matrix = <List<bool>>[
      [true, false, false, false, false],
      [true, true, true, true, true],
      [false, true, false, true, false],
      [true, false, true, false, true],
    ];
    final counts = matrix.map((r) => r.where((e) => e).length).toList();
    final maxIdx = counts.indexOf(counts.reduce((a, b) => a > b ? a : b));
    final minIdx = counts.indexOf(counts.reduce((a, b) => a < b ? a : b));

    final mode = index % 3;
    if (mode == 0) {
      return EducationQuestion(
        id: 'math-table-max-$index',
        category: category,
        skill: SkillArea.mathematics,
        difficulty: d,
        instruction: 'Tabloya bak.',
        questionText: 'En fazla işaretlenen kim?',
        choices: names,
        correctAnswer: names[maxIdx],
        explanation: '${names[maxIdx]} en fazla işarete sahip.',
        metadata: {
          'type': 'table',
          'headers': days,
          'rows': [
            for (var i = 0; i < names.length; i++)
              {'label': names[i], 'cells': matrix[i]},
          ],
        },
      );
    }
    if (mode == 1) {
      if (d == SkillTier.easy) {
        final targetName = names[index % names.length];
        final targetCount = counts[index % names.length];
        return EducationQuestion(
          id: 'math-table-count-$index',
          category: category,
          skill: SkillArea.mathematics,
          difficulty: d,
          instruction: 'Tabloya bak.',
          questionText: '$targetName kaç gün işaretlendi?',
          choices: _choicesAround(targetCount),
          correctAnswer: '$targetCount',
          explanation: '$targetName $targetCount gün işaretlenmiş.',
          metadata: {
            'type': 'table',
            'headers': days,
            'rows': [
              for (var i = 0; i < names.length; i++)
                {'label': names[i], 'cells': matrix[i]},
            ],
          },
        );
      }
      return EducationQuestion(
        id: 'math-table-daily-$index',
        category: category,
        skill: SkillArea.mathematics,
        difficulty: d,
        instruction: 'Tabloya bak.',
        questionText: 'Her gün okuyan kim?',
        choices: names,
        correctAnswer: 'Mehmet',
        explanation: 'Mehmet her gün işaretlenmiş.',
        metadata: {
          'type': 'table',
          'headers': days,
          'rows': [
            for (var i = 0; i < names.length; i++)
              {'label': names[i], 'cells': matrix[i]},
          ],
        },
      );
    }
    return EducationQuestion(
      id: 'math-table-min-$index',
      category: category,
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: 'Tabloya bak.',
      questionText: 'En az işaretlenen kim?',
      choices: names,
      correctAnswer: names[minIdx],
      explanation: '${names[minIdx]} en az işarete sahip.',
      metadata: {
        'type': 'table',
        'headers': days,
        'rows': [
          for (var i = 0; i < names.length; i++)
            {'label': names[i], 'cells': matrix[i]},
        ],
      },
    );
  }

  EducationQuestion _tally(SkillTier d, int index) {
    final n = _resultForTier(d, index);
    final groups = n ~/ 5;
    final rem = n % 5;
    final tally = '${'卌 ' * groups}${'|' * rem}'.trim();
    return EducationQuestion(
      id: 'math-tally-$index-$n',
      category: 'tally',
      skill: SkillArea.mathematics,
      difficulty: d,
      instruction: 'Çeteleyi say.',
      questionText: tally.isEmpty ? '|' : tally,
      choices: _choicesAround(n),
      correctAnswer: '$n',
      explanation: 'Toplam $n.',
      metadata: {'type': 'multipleChoice', 'tallyCount': n},
    );
  }
}
