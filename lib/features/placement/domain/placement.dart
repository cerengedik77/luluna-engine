import '../../../data/models/skill_keys.dart';
import '../../../data/models/skill_level.dart';
import '../../education/domain/activity_models.dart';
import '../../engine/domain/skill_map.dart';
import '../../meb_form/domain/meb_form_engine.dart';

/// Giriş değerlendirmesi (yerleştirme yoklaması).
///
/// Yaş yerine her beceride ayrı başlangıç düzeyi belirlenir. Her alanda
/// kolaydan başlanır, ipucu ve geri bildirim verilmez; MEB programındaki
/// "öğretim öncesi (ön) değerlendirme" ve BEP'teki "eğitsel performans"
/// alanına karşılık gelir.
class PlacementSkill {
  const PlacementSkill({
    required this.category,
    required this.area,
    required this.title,
  });

  final String category;
  final SkillArea area;
  final String title;

  String? get skillKey => SkillKeys.fromCategory(category);
  MebRef? get meb => mebForCategory(category);
}

/// Pilotta yoklanan alanlar (soru bankasında görselli hazır sorusu olanlar).
const placementSkills = <PlacementSkill>[
  PlacementSkill(
    category: 'concepts',
    area: SkillArea.language,
    title: 'Kavramlar (büyük-küçük vb.)',
  ),
  PlacementSkill(
    category: 'number_recognition',
    area: SkillArea.mathematics,
    title: 'Sayı tanıma',
  ),
  PlacementSkill(
    category: 'alphabetical',
    area: SkillArea.language,
    title: 'Harf tanıma',
  ),
  PlacementSkill(
    category: 'antonyms',
    area: SkillArea.language,
    title: 'Zıt kavramlar',
  ),
  PlacementSkill(
    category: 'addition',
    area: SkillArea.mathematics,
    title: 'Toplama',
  ),
  PlacementSkill(
    category: 'synonyms',
    area: SkillArea.language,
    title: 'Eş anlamlı kelimeler',
  ),
  PlacementSkill(
    category: 'subtraction',
    area: SkillArea.mathematics,
    title: 'Çıkarma',
  ),
  PlacementSkill(
    category: 'five_w1h',
    area: SkillArea.language,
    title: '5N1K (resimdeki olayı anlama)',
  ),
];

/// Her düzeyde sorulan soru sayısı.
const placementPerTier = 2;

/// Yerleştirme kayıtlarının işareti (oyun aşamalarına karışmasın diye).
const placementQuestionPrefix = 'plc:';

bool isPlacementAttempt(ActivityAttempt a) =>
    a.questionId.startsWith(placementQuestionPrefix);

/// Başlangıç düzeyi.
enum PlacementLevel {
  /// Kolay düzeyde hiç doğru yok: öncül beceriler önce çalışılmalı.
  foundation('Temel', 'Kolay sorularda zorlandı; önce temel beceriler'),
  easy('Kolay', 'Kolay seviyeden başlıyor'),
  medium('Orta', 'Orta seviyeden başlıyor'),
  hard('Zor', 'Tüm seviyeler açık');

  const PlacementLevel(this.label, this.description);
  final String label;
  final String description;

  SkillTier get tier => switch (this) {
        PlacementLevel.foundation || PlacementLevel.easy => SkillTier.easy,
        PlacementLevel.medium => SkillTier.medium,
        PlacementLevel.hard => SkillTier.hard,
      };
}

/// Bir alandaki yoklama sonucu.
class PlacementSkillResult {
  const PlacementSkillResult({
    required this.category,
    required this.correctByTier,
    required this.askedByTier,
    required this.level,
  });

  final String category;
  final Map<SkillTier, int> correctByTier;
  final Map<SkillTier, int> askedByTier;
  final PlacementLevel level;

  int get asked => askedByTier.values.fold(0, (a, b) => a + b);
  int get correct => correctByTier.values.fold(0, (a, b) => a + b);

  /// "Kolay sorularda 2'de 2 doğru · Orta sorularda 2'de 1 doğru" gibi.
  String get detail => [
        for (final t in SkillTier.values)
          if ((askedByTier[t] ?? 0) > 0)
            '${t.label} sorularda ${askedByTier[t]}\'de '
                '${correctByTier[t] ?? 0} doğru',
      ].join(' · ');
}

abstract final class PlacementRules {
  /// Uyarlamalı sıra: kolay 2 soru; ikisi de doğruysa orta 2 soru;
  /// ikisi de doğruysa zor 2 soru. [available] o alanda soru bulunan düzeyler.
  ///
  /// Sonraki sorulacak düzey; bitti ise null.
  static SkillTier? nextTier({
    required Map<SkillTier, int> asked,
    required Map<SkillTier, int> correct,
    required Set<SkillTier> available,
  }) {
    for (final t in SkillTier.values) {
      if (!available.contains(t)) return null;
      final a = asked[t] ?? 0;
      if (a < placementPerTier) return t;
      if ((correct[t] ?? 0) < placementPerTier) return null;
    }
    return null;
  }

  /// Başlangıç düzeyi: çocuğun bir kısmını yapabildiği (öğretim düzeyi)
  /// en yüksek basamak.
  static PlacementLevel level({
    required Map<SkillTier, int> asked,
    required Map<SkillTier, int> correct,
  }) {
    final e = correct[SkillTier.easy] ?? 0;
    final m = correct[SkillTier.medium] ?? 0;
    final h = correct[SkillTier.hard] ?? 0;
    final askedM = asked[SkillTier.medium] ?? 0;
    final askedH = asked[SkillTier.hard] ?? 0;
    if (e == 0) return PlacementLevel.foundation;
    if (e < placementPerTier || askedM == 0 || m == 0) {
      return PlacementLevel.easy;
    }
    if (m < placementPerTier || askedH == 0 || h == 0) {
      return PlacementLevel.medium;
    }
    return PlacementLevel.hard;
  }

  /// Kayıtlı denemelerden sonuçları üretir (son yoklama oturumu esas).
  static List<PlacementSkillResult> fromAttempts(List<ActivityAttempt> all) {
    final plc = all.where(isPlacementAttempt).toList()
      ..sort((a, b) => a.attemptedAt.compareTo(b.attemptedAt));
    if (plc.isEmpty) return const [];
    // Son yoklama: son kayıttan geriye 2 saat içinde olanlar.
    final last = plc.last.attemptedAt;
    final recent = plc
        .where((a) => last.difference(a.attemptedAt) < const Duration(hours: 2))
        .toList();
    final byCat = <String, List<ActivityAttempt>>{};
    for (final a in recent) {
      byCat.putIfAbsent(a.category, () => []).add(a);
    }
    final out = <PlacementSkillResult>[];
    for (final s in placementSkills) {
      final list = byCat[s.category];
      if (list == null || list.isEmpty) continue;
      final asked = <SkillTier, int>{};
      final correct = <SkillTier, int>{};
      for (final a in list) {
        final t = SkillTier.values.asNameMap()[a.difficulty] ?? SkillTier.easy;
        asked[t] = (asked[t] ?? 0) + 1;
        if (a.correct) correct[t] = (correct[t] ?? 0) + 1;
      }
      out.add(PlacementSkillResult(
        category: s.category,
        askedByTier: asked,
        correctByTier: correct,
        level: level(asked: asked, correct: correct),
      ));
    }
    return out;
  }

  static DateTime? lastDate(List<ActivityAttempt> all) {
    DateTime? d;
    for (final a in all) {
      if (!isPlacementAttempt(a)) continue;
      if (d == null || a.attemptedAt.isAfter(d)) d = a.attemptedAt;
    }
    return d;
  }
}

/// Uygulamaya başlamadan yetişkinin işaretlediği ön koşullar.
/// Ürün önerisidir; akademik ortakla gözden geçirilecek.
const placementPrerequisites = <String>[
  'Ekrandaki bir resme parmağıyla dokunarak seçim yapabiliyor.',
  '2–4 resim arasından aynı olanı eşleyebiliyor.',
  'Sesli ya da yetişkinin okuduğu bir yönergeye tepki veriyor.',
  'Bir yetişkin yanındayken 3–5 dakika etkinliğe katılabiliyor.',
];


/// Yetişkin gözlemi: MEB programının "ihtiyaç belirleme" adımındaki
/// görüşme ve kontrol listesi. Tabletle ölçülemeyen hedefler içindir.
class ObservationItem {
  const ObservationItem(this.id, this.text, this.meb);
  final String id;
  final String text;
  final MebRef meb;
}

enum ObservationAnswer {
  does('Yapıyor'),
  withHelp('Yardımla yapıyor'),
  notYet('Henüz yapmıyor');

  const ObservationAnswer(this.label);
  final String label;
}

/// Gözlem maddeleri: MEB OSB Eğitsel Değerlendirme Formu'nun tabletle
/// ölçülemeyen hedefleri (formdaki cümleler ve kodlar).
const observationGoalCodes = <String>[
  '2.2.1', // Çeşitli yönergeleri yerine getirir.
  '2.1.4', // Basit yönergelere tepki verir.
  '2.1.7', // Ortak dikkat başlatır.
  '2.3.1', // İlk sözcükleri üretir.
  '3.1.1', // Selamlaşır, vedalaşır.
  '3.2.2', // Duygularına uygun tepki verir.
  '3.3.2', // Tercihlerini uygun şekilde ifade eder.
  '3.3.3', // Olumsuz durumlara uygun tepki verir.
  '1.4.1', // El-göz koordinasyonu.
  '8.1.1', // Kişisel bakım ve temizlik.
  '8.2.1', // Tuvalet.
  '8.3.1', // Giyinme.
  '8.4.1', // Yeme.
  '10.1.1', // Alışveriş.
];

final List<ObservationItem> observationItems = [
  for (final code in observationGoalCodes)
    ObservationItem(
      code,
      mebGoalByCode[code]!.text,
      MebRef(
        mebModuleOf(code).name,
        mebSectionOf(code).name,
        hedef: code,
      ),
    ),
];

/// Gözlem kayıtlarının soru kimliği öneki.
const observationQuestionPrefix = '${placementQuestionPrefix}obs:';
const observationCategory = 'observation';

/// Son kaydedilen gözlem cevapları (madde kimliği → cevap).
Map<String, ObservationAnswer> observationsFromAttempts(
  List<ActivityAttempt> all,
) {
  final sorted = all
      .where((a) => a.questionId.startsWith(observationQuestionPrefix))
      .toList()
    ..sort((a, b) => a.attemptedAt.compareTo(b.attemptedAt));
  return {
    for (final a in sorted)
      a.questionId.substring(observationQuestionPrefix.length):
          ObservationAnswer.values.asNameMap()[a.givenAnswer] ??
              ObservationAnswer.notYet,
  };
}

/// Gözlemden çalışma önerileri: henüz yapmadığı ya da yardımla yaptığı
/// maddelerin MEB bölümleri.
List<ObservationItem> observationPriorities(
  Map<String, ObservationAnswer> answers,
) =>
    [
      for (final item in observationItems)
        if (answers[item.id] == ObservationAnswer.notYet) item,
      for (final item in observationItems)
        if (answers[item.id] == ObservationAnswer.withHelp) item,
    ];
