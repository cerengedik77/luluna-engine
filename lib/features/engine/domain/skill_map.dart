/// LuLuna beceri haritası: alan → beceri → hedef.
///
/// Çekirdeğin sabit sözleşmesidir. Oyunlar, rutinler ve ileride akıllı gözlük
/// denemelerini bu haritadaki beceri ve hedeflere bağlar. Bu dosya saf Dart'tır;
/// uygulamanın başka bir katmanını içe aktarmaz.
library;

/// Çıkış alanları. [other] beta modülleri toplar.
enum SkillDomain {
  math('Matematik'),
  language('Türkçe / Dil'),
  dailyLiving('Günlük Yaşam'),
  social('Sosyal / İletişim'),
  other('Diğer (beta)');

  const SkillDomain(this.label);
  final String label;
}

/// Ölçülebilir bir öğrenme hedefi.
class SkillGoal {
  const SkillGoal({
    required this.id,
    required this.text,
    required this.criterion,
    this.bepCode,
  });

  /// Kalıcı kimlik. Değiştirilmez; kayıtlar buna bağlanır.
  final String id;

  /// Öğretmen ve veli raporunda görünen hedef cümlesi.
  final String text;

  /// Hedefin karşılandığı ölçüt (insan dili).
  final String criterion;

  /// MEB / BEP kazanım kodu. Sobe Vakfı öğretmenleri doldurur
  /// (bkz. `docs/BEP_ESLESTIRME.csv`). Uydurma kod girilmez.
  final String? bepCode;
}

/// Haritadaki bir beceri ve onu besleyen kaynaklar.
class SkillNode {
  const SkillNode({
    required this.id,
    required this.domain,
    required this.label,
    required this.goals,
    this.categories = const [],
    this.scenarioIds = const [],
    this.routineStepIds = const [],
    this.legacyKeys = const [],
    this.beta = false,
  });

  /// Kalıcı kimlik, ör. `mat.toplama`.
  final String id;
  final SkillDomain domain;
  final String label;
  final List<SkillGoal> goals;

  /// Bu beceriyi ölçen etkinlik kategori kimlikleri.
  final List<String> categories;

  /// Günlük yaşam senaryoları (`category: scenario`, `questionId` = senaryo).
  final List<String> scenarioIds;

  /// Rutin adım kimlikleri (ör. `brush`).
  final List<String> routineStepIds;

  /// Eski `skill_key` değerleri (ör. `toplama`). Eski kayıtlar buradan çözülür.
  final List<String> legacyKeys;

  /// Çıkışta "beta" olarak gösterilir.
  final bool beta;

  SkillGoal get primaryGoal => goals.first;
}

/// Beceri haritası ve çözümleyici.
class SkillMap {
  SkillMap(this.skills) {
    for (final s in skills) {
      _byId[s.id] = s;
      for (final g in s.goals) {
        _goals[g.id] = g;
        _goalSkill[g.id] = s;
      }
      for (final c in s.categories) {
        _byCategory[c] = s;
      }
      for (final c in s.scenarioIds) {
        _byScenario[c] = s;
      }
      for (final c in s.routineStepIds) {
        _byStep[c] = s;
      }
      for (final c in s.legacyKeys) {
        _byLegacy[c] = s;
      }
    }
  }

  /// Kategori kimliği, senaryo kaydının işareti.
  static const scenarioCategory = 'scenario';

  final List<SkillNode> skills;
  final _byId = <String, SkillNode>{};
  final _goals = <String, SkillGoal>{};
  final _goalSkill = <String, SkillNode>{};
  final _byCategory = <String, SkillNode>{};
  final _byScenario = <String, SkillNode>{};
  final _byStep = <String, SkillNode>{};
  final _byLegacy = <String, SkillNode>{};

  SkillNode? byId(String id) => _byId[id];

  SkillGoal? goalById(String id) => _goals[id];

  /// Hedefin ait olduğu beceri.
  SkillNode? skillOfGoal(String goalId) => _goalSkill[goalId];

  /// Eski `skill_key` → beceri.
  SkillNode? byLegacyKey(String key) => _byLegacy[key];

  Iterable<SkillNode> inDomain(SkillDomain domain) =>
      skills.where((s) => s.domain == domain);

  /// Çıkışta öne çıkan (beta olmayan) beceriler.
  Iterable<SkillNode> get launch => skills.where((s) => !s.beta);

  /// Bir denemenin becerisini bulur. Sıra: rutin adımı, senaryo, kategori.
  SkillNode? resolve({
    required String category,
    String questionId = '',
    String? stepId,
  }) {
    if (stepId != null && stepId.isNotEmpty) {
      final s = _byStep[stepId];
      if (s != null) return s;
    }
    if (category == scenarioCategory) return _byScenario[questionId];
    return _byCategory[category] ?? _byLegacy[category];
  }

  /// Haritanın tutarlılık denetimi. Boş liste = sorun yok.
  List<String> validate() {
    final problems = <String>[];
    final ids = <String>{};
    final goalIds = <String>{};
    final sources = <String, String>{};
    void source(String kind, String key, String skill) {
      final k = '$kind:$key';
      final prev = sources[k];
      if (prev != null && prev != skill) {
        problems.add('$k iki beceriye bağlı: $prev, $skill');
      }
      sources[k] = skill;
    }

    for (final s in skills) {
      if (!ids.add(s.id)) problems.add('Yinelenen beceri: ${s.id}');
      if (s.goals.isEmpty) problems.add('Hedefsiz beceri: ${s.id}');
      for (final g in s.goals) {
        if (!goalIds.add(g.id)) problems.add('Yinelenen hedef: ${g.id}');
        if (!g.id.startsWith('${s.id}.')) {
          problems.add('Hedef kimliği beceriyle başlamalı: ${g.id}');
        }
      }
      for (final c in s.categories) {
        source('kategori', c, s.id);
      }
      for (final c in s.scenarioIds) {
        source('senaryo', c, s.id);
      }
      for (final c in s.routineStepIds) {
        source('adım', c, s.id);
      }
      for (final c in s.legacyKeys) {
        source('eski', c, s.id);
      }
    }
    return problems;
  }

  /// Sürüm 1.
  static final v1 = SkillMap(skillMapV1);
}

const _acquisition = 'Art arda 3 oturumda, ilk denemede ipucusuz %80 doğru';
const _routine = 'Art arda 3 oturumda tüm adımları ipucusuz tamamlar';

/// Beceri haritası v1. Kimlikler kalıcıdır; yalnızca ekleme yapılır.
const skillMapV1 = <SkillNode>[
  // ── Matematik ──────────────────────────────────────────────
  SkillNode(
    id: 'mat.sayi_tanima',
    domain: SkillDomain.math,
    label: 'Sayı tanıma',
    categories: ['number_recognition', 'learn_numbers', 'learn_digits'],
    legacyKeys: ['sayi_tanima'],
    goals: [
      SkillGoal(
        id: 'mat.sayi_tanima.h1',
        text: 'Seviyesine uygun aralıktaki sayıları görünce tanır.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.sayi_sirasi',
    domain: SkillDomain.math,
    label: 'Sayı sıralama ve ritmik sayma',
    categories: ['number_ordering', 'rhythmic_counting', 'fill_blank'],
    goals: [
      SkillGoal(
        id: 'mat.sayi_sirasi.h1',
        text: 'Sayıları sıralar, eksik sayıyı bulur ve ritmik sayar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.toplama',
    domain: SkillDomain.math,
    label: 'Toplama',
    categories: ['addition'],
    legacyKeys: ['toplama'],
    goals: [
      SkillGoal(
        id: 'mat.toplama.h1',
        text: 'Seviyesine uygun toplama işlemlerini yapar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.cikarma',
    domain: SkillDomain.math,
    label: 'Çıkarma',
    categories: ['subtraction'],
    legacyKeys: ['cikarma'],
    goals: [
      SkillGoal(
        id: 'mat.cikarma.h1',
        text: 'Seviyesine uygun çıkarma işlemlerini yapar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.problem',
    domain: SkillDomain.math,
    label: 'Problem çözme',
    categories: ['word_problems'],
    goals: [
      SkillGoal(
        id: 'mat.problem.h1',
        text: 'Günlük hayattan basit sözel problemleri çözer.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.carpma',
    domain: SkillDomain.math,
    label: 'Çarpma',
    categories: ['multiplication'],
    legacyKeys: ['carpma'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'mat.carpma.h1',
        text: 'Seviyesine uygun çarpma işlemlerini yapar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.bolme',
    domain: SkillDomain.math,
    label: 'Bölme',
    categories: ['division'],
    legacyKeys: ['bolme'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'mat.bolme.h1',
        text: 'Seviyesine uygun bölme işlemlerini yapar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'mat.kesir',
    domain: SkillDomain.math,
    label: 'Kesirler',
    categories: ['fractions'],
    legacyKeys: ['kesir'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'mat.kesir.h1',
        text: 'Basit kesirleri tanır ve karşılaştırır.',
        criterion: _acquisition,
      ),
    ],
  ),

  // ── Türkçe / Dil ───────────────────────────────────────────
  SkillNode(
    id: 'dil.5n1k',
    domain: SkillDomain.language,
    label: '5N1K',
    categories: ['five_w1h'],
    legacyKeys: ['5n1k'],
    goals: [
      SkillGoal(
        id: 'dil.5n1k.h1',
        text: 'Kısa bir olayla ilgili kim, ne, nerede, ne zaman, neden ve '
            'nasıl sorularını yanıtlar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'dil.zit',
    domain: SkillDomain.language,
    label: 'Zıt kavramlar',
    categories: ['antonyms'],
    legacyKeys: ['zit_kavramlar'],
    goals: [
      SkillGoal(
        id: 'dil.zit.h1',
        text: 'Temel zıt kavram çiftlerini eşleştirir.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'dil.es_anlam',
    domain: SkillDomain.language,
    label: 'Eş anlam ve sesteş',
    categories: ['synonyms', 'homophones'],
    goals: [
      SkillGoal(
        id: 'dil.es_anlam.h1',
        text: 'Eş anlamlı ve sesteş kelimeleri ayırt eder.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'dil.kavram',
    domain: SkillDomain.language,
    label: 'Kavramlar',
    categories: ['concepts'],
    goals: [
      SkillGoal(
        id: 'dil.kavram.h1',
        text: 'Temel kavramları (renk, büyüklük, konum vb.) tanır.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'dil.siralama',
    domain: SkillDomain.language,
    label: 'Olay ve cümle sıralama',
    categories: ['event_ordering', 'word_ordering'],
    goals: [
      SkillGoal(
        id: 'dil.siralama.h1',
        text: 'Olayları ve kelimeleri anlamlı bir sıraya koyar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'dil.alfabe',
    domain: SkillDomain.language,
    label: 'Alfabe',
    categories: ['alphabetical'],
    goals: [
      SkillGoal(
        id: 'dil.alfabe.h1',
        text: 'Harfleri ve kelimeleri alfabetik sıraya koyar.',
        criterion: _acquisition,
      ),
    ],
  ),

  // ── Günlük Yaşam ───────────────────────────────────────────
  SkillNode(
    id: 'gy.dis_fircalama',
    domain: SkillDomain.dailyLiving,
    label: 'Diş fırçalama',
    routineStepIds: ['brush'],
    goals: [
      SkillGoal(
        id: 'gy.dis_fircalama.h1',
        text: 'Diş fırçalama adımlarını sırasıyla tamamlar.',
        criterion: _routine,
      ),
    ],
  ),
  SkillNode(
    id: 'gy.giyinme',
    domain: SkillDomain.dailyLiving,
    label: 'Giyinme',
    routineStepIds: ['dress', 'pyjamas', 'shoes', 'coat'],
    goals: [
      SkillGoal(
        id: 'gy.giyinme.h1',
        text: 'Giyinme adımlarını (kıyafet, ayakkabı, mont) sırasıyla '
            'tamamlar.',
        criterion: _routine,
      ),
    ],
  ),
  SkillNode(
    id: 'gy.canta',
    domain: SkillDomain.dailyLiving,
    label: 'Çanta hazırlama',
    routineStepIds: ['bag'],
    goals: [
      SkillGoal(
        id: 'gy.canta.h1',
        text: 'Okul çantasını hazırlar ve yanına alır.',
        criterion: _routine,
      ),
    ],
  ),
  SkillNode(
    id: 'gy.alisveris',
    domain: SkillDomain.dailyLiving,
    label: 'Alışveriş ve para',
    scenarioIds: ['market', 'grocery', 'bakery'],
    goals: [
      SkillGoal(
        id: 'gy.alisveris.h1',
        text: 'Alışverişte ürünü ister, doğru parayı verir ve teşekkür eder.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'gy.restoran',
    domain: SkillDomain.dailyLiving,
    label: 'Restoranda sipariş',
    scenarioIds: ['restaurant'],
    goals: [
      SkillGoal(
        id: 'gy.restoran.h1',
        text: 'Restoranda selamlaşır, sipariş verir ve öder.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'gy.ihtiyac_bildirme',
    domain: SkillDomain.dailyLiving,
    label: 'İhtiyacını bildirme (AAC)',
    categories: ['aac'],
    legacyKeys: ['aac'],
    goals: [
      SkillGoal(
        id: 'gy.ihtiyac_bildirme.h1',
        text: 'İhtiyaç ve isteklerini AAC panosuyla bildirir.',
        criterion: _acquisition,
      ),
    ],
  ),

  // ── Sosyal / İletişim ──────────────────────────────────────
  SkillNode(
    id: 'sos.diyalog',
    domain: SkillDomain.social,
    label: 'Selamlaşma ve diyalog',
    categories: ['communication'],
    goals: [
      SkillGoal(
        id: 'sos.diyalog.h1',
        text: 'Kısa bir diyalogda selamlaşır, istekte bulunur ve nazik '
            'ifadeler kullanır.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'sos.telaffuz',
    domain: SkillDomain.social,
    label: 'Doğru telaffuz',
    categories: ['pronunciation'],
    legacyKeys: ['konusma'],
    goals: [
      SkillGoal(
        id: 'sos.telaffuz.h1',
        text: 'Hedef kelimeleri anlaşılır biçimde söyler.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    // Öğrenme içeriği: çocuk resimdeki duyguyu tanır. Çocuğun duygusu
    // ölçülmez (bkz. MOTOR_FAZ1.md, gizlilik).
    id: 'sos.duygu_tanima',
    domain: SkillDomain.social,
    label: 'Resimdeki duyguyu tanıma',
    categories: ['emotion'],
    goals: [
      SkillGoal(
        id: 'sos.duygu_tanima.h1',
        text: 'Resimlerdeki temel duygu ifadelerini tanır.',
        criterion: _acquisition,
      ),
    ],
  ),

  // ── Diğer (beta) ───────────────────────────────────────────
  SkillNode(
    id: 'diger.cizgi',
    domain: SkillDomain.other,
    label: 'Çizgi / ince motor',
    categories: [
      'straightLine',
      'wavyLine',
      'shape',
      'digit',
      'uppercaseLetter',
      'lowercaseLetter',
      'word',
      'freeDraw',
      'connectDots',
      'lineFollow',
      'letter',
      'pattern',
    ],
    legacyKeys: ['cizgi'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.cizgi.h1',
        text: 'Verilen yolu ve şekli çizgiden fazla sapmadan takip eder.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'diger.boyama',
    domain: SkillDomain.other,
    label: 'Boyama',
    categories: ['coloring'],
    legacyKeys: ['boyama'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.boyama.h1',
        text: 'Yönergeye uygun boyama yapar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'diger.eslestirme',
    domain: SkillDomain.other,
    label: 'Eşleştirme ve sınıflama',
    categories: ['categorization'],
    legacyKeys: ['eslestirme'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.eslestirme.h1',
        text: 'Nesneleri ortak özelliklerine göre eşleştirir ve gruplar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'diger.oruntu',
    domain: SkillDomain.other,
    label: 'Örüntü ve mantık',
    categories: ['patternComplete', 'oddOne', 'eventOrder'],
    legacyKeys: ['oruntu'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.oruntu.h1',
        text: 'Örüntüyü tamamlar ve farklı olanı bulur.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'diger.veri',
    domain: SkillDomain.other,
    label: 'Grafik ve veri okuma',
    categories: ['chart_reading', 'table_reading', 'tally', 'dataRead'],
    legacyKeys: ['veri_okuma'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.veri.h1',
        text: 'Basit grafik ve tablolardan bilgi okur.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'diger.hafiza',
    domain: SkillDomain.other,
    label: 'Hafıza ve dikkat',
    categories: ['match', 'flash'],
    legacyKeys: ['hafiza'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.hafiza.h1',
        text: 'Gördüğü kartları ve dizileri hatırlar.',
        criterion: _acquisition,
      ),
    ],
  ),
  SkillNode(
    id: 'diger.yapboz',
    domain: SkillDomain.other,
    label: 'Yapboz',
    categories: ['puzzle'],
    legacyKeys: ['puzzle'],
    beta: true,
    goals: [
      SkillGoal(
        id: 'diger.yapboz.h1',
        text: 'Seviyesine uygun yapbozu tamamlar.',
        criterion: _acquisition,
      ),
    ],
  ),
];

/// MEB Otizm Spektrum Bozukluğu Olan Bireyler İçin Destek Eğitim Programı'nda
/// bir becerinin karşılığı: modül › bölüm (› hedef).
///
/// Modül ve bölüm adları programın kendi metninden alınmıştır
/// (orgm.meb.gov.tr, 2026). Hangi oyunun hangi bölüme düştüğü bir
/// **öneridir**; BEP ekibi onaylar. Hedef numarası yalnızca metinde
/// doğrulandıysa yazılır.
class MebRef {
  const MebRef(this.modul, this.bolum, {this.hedef});

  final String modul;
  final String bolum;

  /// Doğrulanmış hedef numarası ve cümlesi, ör. `3.2.1 Duyguları tanır.`
  final String? hedef;

  String get label => hedef == null ? '$modul › $bolum' : '$modul › $bolum › $hedef';
}

/// Beceri kimliği → MEB programı karşılığı.
const mebBySkill = <String, MebRef>{
  'mat.sayi_tanima': MebRef('Erken Matematik', 'Sayılar'),
  'mat.sayi_sirasi': MebRef('Erken Matematik', 'Sayılar'),
  'mat.toplama': MebRef('Erken Matematik', 'Erken Toplama ve Çıkarma'),
  'mat.cikarma': MebRef('Erken Matematik', 'Erken Toplama ve Çıkarma'),
  'mat.problem': MebRef('Matematik', 'Sayılar ve İşlemler'),
  'mat.carpma': MebRef('Matematik', 'Sayılar ve İşlemler'),
  'mat.bolme': MebRef('Matematik', 'Sayılar ve İşlemler'),
  'mat.kesir': MebRef('Erken Matematik', 'Parça-Bütün İlişkisi'),
  'dil.5n1k': MebRef('Okuma ve Yazma', 'Dinlediğini Anlama'),
  'dil.zit': MebRef('Okuma ve Yazma', 'Dil Bilgisi'),
  'dil.es_anlam': MebRef('Okuma ve Yazma', 'Dil Bilgisi'),
  'dil.kavram':
      MebRef('Erken Matematik', 'Nesne Nitelikleri ve Ölçmeye Hazırlık'),
  'dil.siralama': MebRef('Okuma ve Yazma', 'Okuduğunu Anlama'),
  'dil.alfabe': MebRef('Okuma ve Yazma', 'İlk Okuma ve Yazma'),
  'gy.dis_fircalama': MebRef('Öz Bakım Becerileri', 'Kişisel Bakım ve Temizlik'),
  'gy.giyinme': MebRef('Öz Bakım Becerileri', 'Giyinme ve Soyunma'),
  'gy.canta': MebRef('Toplumsal Yaşam Becerileri', 'Günlük Yaşamı Planlama'),
  'gy.alisveris': MebRef('Toplumsal Yaşam Becerileri', 'Alışveriş'),
  'gy.restoran': MebRef('Toplumsal Yaşam Becerileri', 'Sosyal Mekânlar'),
  'gy.ihtiyac_bildirme': MebRef('Dil, İletişim ve Oyun', 'Alternatif İletişim'),
  'sos.diyalog': MebRef('Sosyal Beceriler', 'İletişim ve Etkileşim'),
  'sos.telaffuz': MebRef('Dil, İletişim ve Oyun', 'Söz Dönemi İfade Edici Dil'),
  'sos.duygu_tanima': MebRef(
    'Sosyal Beceriler',
    'Duyguları Tanıma, Anlama ve İfade Etme',
    hedef: '3.2.1 Duyguları tanır.',
  ),
  'diger.cizgi': MebRef('Öğrenmeye Destek', 'Motor Beceriler'),
  'diger.boyama': MebRef('Öğrenmeye Destek', 'Motor Beceriler'),
  'diger.eslestirme': MebRef('Öğrenmeye Destek', 'Görsel Algı ve Bellek'),
  'diger.oruntu': MebRef('Öğrenmeye Destek', 'Görsel Algı ve Bellek'),
  'diger.veri': MebRef('Matematik', 'Veri İşleme'),
  'diger.hafiza': MebRef('Öğrenmeye Destek', 'Görsel Algı ve Bellek'),
  'diger.yapboz': MebRef('Öğrenmeye Destek', 'Görsel Algı ve Bellek'),
};

/// Kategori kimliğinden MEB karşılığı (bulunamazsa null).
MebRef? mebForCategory(String category) {
  final node = SkillMap.v1.resolve(category: category);
  return node == null ? null : mebBySkill[node.id];
}

/// MEB programının hedef davranış yazımındaki tepki türleri.
/// Programda eşleme, ayırt etmeden (gösterme) önce gelir.
enum ResponseType {
  matching('Eşleme'),
  selecting('Ayırt etme / gösterme'),
  ordering('Sıralama'),
  naming('Söyleme / adlandırma'),
  drawing('Çizim'),
  routineStep('Rutin adımı');

  const ResponseType(this.label);
  final String label;

  static ResponseType forCategory(String category) {
    const matching = {
      'categorization', 'match', 'flash', 'puzzle', 'patternComplete',
      'oddOne', 'antonyms', 'synonyms', 'homophones',
    };
    const ordering = {
      'number_ordering', 'rhythmic_counting', 'event_ordering', 'eventOrder',
      'word_ordering', 'alphabetical', 'fill_blank',
    };
    const naming = {'pronunciation', 'communication', 'dialogue'};
    const drawing = {
      'straightLine', 'wavyLine', 'shape', 'digit', 'uppercaseLetter',
      'lowercaseLetter', 'word', 'freeDraw', 'connectDots', 'lineFollow',
      'letter', 'pattern', 'coloring',
    };
    if (category == SkillMap.scenarioCategory) return ResponseType.selecting;
    if (matching.contains(category)) return ResponseType.matching;
    if (ordering.contains(category)) return ResponseType.ordering;
    if (naming.contains(category)) return ResponseType.naming;
    if (drawing.contains(category)) return ResponseType.drawing;
    if (category.startsWith('routine')) return ResponseType.routineStep;
    return ResponseType.selecting;
  }
}
