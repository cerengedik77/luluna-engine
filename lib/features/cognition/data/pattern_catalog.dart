import 'dart:math';

import '../../../data/models/pattern_question.dart';
import '../../../data/models/sequence_question.dart';
import '../../../data/models/skill_level.dart';

/// Örüntü / mantık / olay sıralama örnekleri.
abstract final class PatternCatalog {
  static int patternCountFor(SkillTier tier) {
    return switch (tier) {
      SkillTier.easy => _easyComplete.length,
      SkillTier.medium => _mediumComplete.length,
      SkillTier.hard => _hardComplete.length,
    };
  }

  static PatternQuestion patternFor(SkillTier tier, {int index = 0}) {
    final pool = switch (tier) {
      SkillTier.easy => _easyComplete,
      SkillTier.medium => _mediumComplete,
      SkillTier.hard => _hardComplete,
    };
    return pool[index % pool.length];
  }

  static int get oddOneCount => _oddOnes.length;

  static PatternQuestion oddOneOut({int index = 0, Random? random}) {
    final base = _oddOnes[index % _oddOnes.length];
    final shuffled = List<String>.from(base.choices)
      ..shuffle(random ?? Random());
    return PatternQuestion(
      id: base.id,
      instruction: base.instruction,
      pattern: base.pattern,
      missingIndex: base.missingIndex,
      choices: shuffled,
      kind: base.kind,
    );
  }

  static int eventCountFor(int steps) {
    final pool = _eventsFor(steps);
    return pool.length;
  }

  static SequenceQuestion eventOrder({
    int steps = 3,
    Random? random,
    int index = 0,
  }) {
    final pool = _eventsFor(steps);
    final events = pool[index % pool.length];
    return SequenceQuestion.shuffled(events, random: random ?? Random());
  }

  static List<List<String>> _eventsFor(int steps) => switch (steps) {
        4 => _events4,
        _ => _events3,
      };

  static const _easyComplete = <PatternQuestion>[
    PatternQuestion(
      id: 'pat-ab-1',
      instruction: 'Sıradaki nedir?',
      pattern: ['Kırmızı', 'Mavi', 'Kırmızı', 'Mavi', 'Kırmızı', 'Mavi'],
      missingIndex: 5,
      choices: ['Kırmızı', 'Mavi', 'Yeşil', 'Sarı'],
    ),
    PatternQuestion(
      id: 'pat-shape-1',
      instruction: 'Sıradaki şekil?',
      pattern: ['●', '■', '●', '■', '●', '■'],
      missingIndex: 5,
      choices: ['●', '■', '▲', '◆'],
    ),
    PatternQuestion(
      id: 'pat-ab-2',
      instruction: 'Sıradaki nedir?',
      pattern: ['Sarı', 'Yeşil', 'Sarı', 'Yeşil', 'Sarı', 'Yeşil'],
      missingIndex: 5,
      choices: ['Kırmızı', 'Mavi', 'Yeşil', 'Sarı'],
    ),
    PatternQuestion(
      id: 'pat-shape-2',
      instruction: 'Sıradaki şekil?',
      pattern: ['▲', '●', '▲', '●', '▲', '●'],
      missingIndex: 5,
      choices: ['●', '■', '▲', '◆'],
    ),
  ];

  static const _mediumComplete = <PatternQuestion>[
    PatternQuestion(
      id: 'pat-abc-1',
      instruction: 'Eksik olanı bul.',
      pattern: ['A', 'B', 'C', 'A', 'B', 'C'],
      missingIndex: 4,
      choices: ['A', 'B', 'C', 'D'],
    ),
    PatternQuestion(
      id: 'pat-num-1',
      instruction: 'Eksik sayı?',
      pattern: ['2', '4', '6', '8', '10', '12'],
      missingIndex: 3,
      choices: ['7', '8', '9', '10'],
    ),
    PatternQuestion(
      id: 'pat-abb-1',
      instruction: 'Sıradaki şekil?',
      pattern: ['●', '■', '■', '●', '■', '■'],
      missingIndex: 5,
      choices: ['●', '■', '▲', '◆'],
    ),
    PatternQuestion(
      id: 'pat-color-3',
      instruction: 'Eksik olanı bul.',
      pattern: ['Kırmızı', 'Kırmızı', 'Mavi', 'Kırmızı', 'Kırmızı', 'Mavi'],
      missingIndex: 5,
      choices: ['Kırmızı', 'Mavi', 'Yeşil', 'Sarı'],
    ),
  ];

  static const _hardComplete = <PatternQuestion>[
    PatternQuestion(
      id: 'pat-grow-1',
      instruction: 'Örüntüyü tamamla.',
      pattern: ['1', '2', '4', '8', '16', '32'],
      missingIndex: 4,
      choices: ['12', '14', '16', '18'],
    ),
    PatternQuestion(
      id: 'pat-mix-1',
      instruction: 'Eksik parça?',
      pattern: ['●', '●', '■', '●', '●', '■'],
      missingIndex: 5,
      choices: ['●', '■', '▲', '◆'],
    ),
    PatternQuestion(
      id: 'pat-grow-2',
      instruction: 'Örüntüyü tamamla.',
      pattern: ['3', '6', '12', '24', '48', '96'],
      missingIndex: 3,
      choices: ['18', '20', '24', '30'],
    ),
    PatternQuestion(
      id: 'pat-aabb-1',
      instruction: 'Eksik parça?',
      pattern: ['●', '●', '▲', '▲', '●', '●'],
      missingIndex: 5,
      choices: ['●', '■', '▲', '◆'],
    ),
  ];

  static const _oddOnes = <PatternQuestion>[
    PatternQuestion(
      id: 'odd-fruit-car',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Elma', 'Armut', 'Muz', 'Araba'],
      missingIndex: 3,
      choices: ['Elma', 'Armut', 'Muz', 'Araba'],
    ),
    PatternQuestion(
      id: 'odd-animal-table',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Kedi', 'Köpek', 'Kuş', 'Masa'],
      missingIndex: 3,
      choices: ['Kedi', 'Köpek', 'Kuş', 'Masa'],
    ),
    PatternQuestion(
      id: 'odd-animal-car',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Kedi', 'Köpek', 'Kuş', 'Araba'],
      missingIndex: 3,
      choices: ['Kedi', 'Köpek', 'Kuş', 'Araba'],
    ),
    PatternQuestion(
      id: 'odd-fruit-table',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Elma', 'Armut', 'Muz', 'Masa'],
      missingIndex: 3,
      choices: ['Elma', 'Armut', 'Muz', 'Masa'],
    ),
    PatternQuestion(
      id: 'odd-plant-car',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Tohum', 'Filiz', 'Ağaç', 'Araba'],
      missingIndex: 3,
      choices: ['Tohum', 'Filiz', 'Ağaç', 'Araba'],
    ),
    PatternQuestion(
      id: 'odd-chick-table',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Yumurta', 'Civciv', 'Tavuk', 'Masa'],
      missingIndex: 3,
      choices: ['Yumurta', 'Civciv', 'Tavuk', 'Masa'],
    ),
    PatternQuestion(
      id: 'odd-day-cat',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Sabah', 'Öğle', 'Akşam', 'Kedi'],
      missingIndex: 3,
      choices: ['Sabah', 'Öğle', 'Akşam', 'Kedi'],
    ),
    PatternQuestion(
      id: 'odd-fruit-bird',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Elma', 'Armut', 'Muz', 'Kuş'],
      missingIndex: 3,
      choices: ['Elma', 'Armut', 'Muz', 'Kuş'],
    ),
    PatternQuestion(
      id: 'odd-animal-banana',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Kedi', 'Köpek', 'Kuş', 'Muz'],
      missingIndex: 3,
      choices: ['Kedi', 'Köpek', 'Kuş', 'Muz'],
    ),
    PatternQuestion(
      id: 'odd-plant-dog',
      instruction: 'Farklı olanı seç.',
      kind: PatternKind.oddOneOut,
      pattern: ['Tohum', 'Filiz', 'Ağaç', 'Köpek'],
      missingIndex: 3,
      choices: ['Tohum', 'Filiz', 'Ağaç', 'Köpek'],
    ),
  ];

  static const _events3 = <List<String>>[
    ['Tohum', 'Filiz', 'Ağaç'],
    ['Yumurta', 'Civciv', 'Tavuk'],
    ['Kar', 'Kardan adam', 'Erime'],
    ['Bebek', 'Çocuk', 'Yetişkin'],
    ['Hamur', 'Fırın', 'Ekmek'],
  ];

  static const _events4 = <List<String>>[
    ['Uyanmak', 'Yüz yıkamak', 'Kahvaltı', 'Okula gitmek'],
    ['Kirli çamaşır', 'Yıkama', 'Asma', 'Temiz kıyafet'],
    ['Alışveriş', 'Sebze yıkama', 'Doğrama', 'Pişirme'],
    ['Tohum ekmek', 'Sulamak', 'Büyümek', 'Çiçek açmak'],
    ['Otobüse binmek', 'Yolculuk', 'İnmek', 'Eve varmak'],
  ];
}
