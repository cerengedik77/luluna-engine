import '../../../data/models/categorization_question.dart';
import '../../../data/models/skill_level.dart';

/// Sınıflandırma / eşleştirme setleri — kartlar görsel; kova başlığı yazı.
abstract final class CategorizationCatalog {
  static int countFor(SkillTier tier) {
    return switch (tier) {
      SkillTier.easy => _visual.length,
      SkillTier.medium => _mixed.length,
      SkillTier.hard => _conceptual.length,
    };
  }

  static CategorizationQuestion forTier(SkillTier tier, {int index = 0}) {
    return switch (tier) {
      SkillTier.easy => _visual[index % _visual.length],
      SkillTier.medium => _mixed[index % _mixed.length],
      SkillTier.hard => _conceptual[index % _conceptual.length],
    };
  }

  static const _img = 'assets/curriculum/images';

  static CategorizationItem _item({
    required String id,
    required String label,
    required String iconName,
    required String file,
    int? tintArgb,
  }) {
    return CategorizationItem(
      id: id,
      label: label,
      iconName: iconName,
      tintArgb: tintArgb,
      imageAsset: '$_img/$file',
    );
  }

  /// Kolay: renk, şekil, hayvan/taşıt, meyve/sebze.
  static final _visual = <CategorizationQuestion>[
    CategorizationQuestion(
      id: 'cat-color-1',
      instruction: 'Aynı renkte olanları grupla.',
      level: 'easy',
      categories: const ['Kırmızı', 'Mavi'],
      items: [
        _item(
          id: 'r1',
          label: 'Elma',
          iconName: 'apple',
          file: 'cat_elma.webp',
          tintArgb: 0xFFE53935,
        ),
        _item(
          id: 'r2',
          label: 'Çilek',
          iconName: 'favorite',
          file: 'cat_cilek.webp',
          tintArgb: 0xFFE53935,
        ),
        _item(
          id: 'b1',
          label: 'Mavi balon',
          iconName: 'circle',
          file: 'cat_mavi_balon.webp',
          tintArgb: 0xFF1E88E5,
        ),
        _item(
          id: 'b2',
          label: 'Mavi araba',
          iconName: 'directions_car',
          file: 'cat_mavi_araba.webp',
          tintArgb: 0xFF1E88E5,
        ),
      ],
      correctMapping: const {
        'r1': 'Kırmızı',
        'r2': 'Kırmızı',
        'b1': 'Mavi',
        'b2': 'Mavi',
      },
    ),
    CategorizationQuestion(
      id: 'cat-shape-1',
      instruction: 'Şekline göre grupla.',
      level: 'easy',
      categories: const ['Yuvarlak', 'Köşeli'],
      items: [
        _item(id: 'c1', label: 'Top', iconName: 'circle', file: 'cat_top.webp'),
        _item(
          id: 'c2',
          label: 'Portakal',
          iconName: 'circle',
          file: 'cat_portakal.webp',
        ),
        _item(
          id: 's1',
          label: 'Kutu',
          iconName: 'crop_square',
          file: 'cat_kutu.webp',
        ),
        _item(
          id: 's2',
          label: 'Kitap',
          iconName: 'menu_book',
          file: 'cat_kitap.webp',
        ),
      ],
      correctMapping: const {
        'c1': 'Yuvarlak',
        'c2': 'Yuvarlak',
        's1': 'Köşeli',
        's2': 'Köşeli',
      },
    ),
    CategorizationQuestion(
      id: 'cat-animal-vehicle',
      instruction: 'Hayvanları ve taşıtları ayır.',
      level: 'easy',
      categories: const ['Hayvan', 'Taşıt'],
      items: [
        _item(id: 'a1', label: 'Kedi', iconName: 'pets', file: 'cat_kedi.webp'),
        _item(
          id: 'a2',
          label: 'Köpek',
          iconName: 'pets',
          file: 'cat_kopek.webp',
        ),
        _item(
          id: 'v1',
          label: 'Araba',
          iconName: 'directions_car',
          file: 'cat_araba.webp',
        ),
        _item(
          id: 'v2',
          label: 'Otobüs',
          iconName: 'directions_bus',
          file: 'cat_otobus.webp',
        ),
      ],
      correctMapping: const {
        'a1': 'Hayvan',
        'a2': 'Hayvan',
        'v1': 'Taşıt',
        'v2': 'Taşıt',
      },
    ),
    CategorizationQuestion(
      id: 'cat-fruit-veg',
      instruction: 'Meyveleri ve sebzeleri ayır.',
      level: 'easy',
      categories: const ['Meyve', 'Sebze'],
      items: [
        _item(
          id: 'f1',
          label: 'Elma',
          iconName: 'apple',
          file: 'cat_elma.webp',
        ),
        _item(id: 'f2', label: 'Muz', iconName: 'apple', file: 'cat_muz.webp'),
        _item(
          id: 'g1',
          label: 'Havuç',
          iconName: 'eco',
          file: 'cat_havuc.webp',
        ),
        _item(
          id: 'g2',
          label: 'Brokoli',
          iconName: 'eco',
          file: 'cat_brokoli.webp',
        ),
      ],
      correctMapping: const {
        'f1': 'Meyve',
        'f2': 'Meyve',
        'g1': 'Sebze',
        'g2': 'Sebze',
      },
    ),
  ];

  /// Orta: boyut, habitat, sıcaklık, giysi/yiyecek.
  static final _mixed = <CategorizationQuestion>[
    CategorizationQuestion(
      id: 'cat-size-1',
      instruction: 'Büyüklüğüne göre ayır.',
      level: 'medium',
      categories: const ['Büyük', 'Küçük'],
      items: [
        _item(id: 'b1', label: 'Fil', iconName: 'pets', file: 'cat_fil.webp'),
        _item(id: 'b2', label: 'Ağaç', iconName: 'park', file: 'cat_agac.webp'),
        _item(
          id: 'k1',
          label: 'Karınca',
          iconName: 'bug_report',
          file: 'cat_karinca.webp',
        ),
        _item(
          id: 'k2',
          label: 'Uğur böceği',
          iconName: 'bug_report',
          file: 'cat_ugur_bocegi.webp',
        ),
      ],
      correctMapping: const {
        'b1': 'Büyük',
        'b2': 'Büyük',
        'k1': 'Küçük',
        'k2': 'Küçük',
      },
    ),
    CategorizationQuestion(
      id: 'cat-habitat-1',
      instruction: 'Yüzenleri ve yürüyenleri ayır.',
      level: 'medium',
      categories: const ['Yüzer', 'Yürür'],
      items: [
        _item(
          id: 'l1',
          label: 'Köpek',
          iconName: 'pets',
          file: 'cat_kopek.webp',
        ),
        _item(id: 'l2', label: 'Kedi', iconName: 'pets', file: 'cat_kedi.webp'),
        _item(
          id: 'w1',
          label: 'Balık',
          iconName: 'water',
          file: 'cat_balik.webp',
        ),
        _item(
          id: 'w2',
          label: 'Ördek',
          iconName: 'water',
          file: 'cat_ordek.webp',
        ),
      ],
      correctMapping: const {
        'l1': 'Yürür',
        'l2': 'Yürür',
        'w1': 'Yüzer',
        'w2': 'Yüzer',
      },
    ),
    CategorizationQuestion(
      id: 'cat-temp-1',
      instruction: 'Sıcak ve soğuk olanları ayır.',
      level: 'medium',
      categories: const ['Sıcak', 'Soğuk'],
      items: [
        _item(
          id: 'h1',
          label: 'Güneş',
          iconName: 'wb_sunny',
          file: 'cat_gunes.webp',
        ),
        _item(
          id: 'h2',
          label: 'Çorba',
          iconName: 'soup_kitchen',
          file: 'cat_corba.webp',
        ),
        _item(
          id: 'c1',
          label: 'Kar',
          iconName: 'ac_unit',
          file: 'cat_kar.webp',
        ),
        _item(
          id: 'c2',
          label: 'Dondurma',
          iconName: 'icecream',
          file: 'cat_dondurma.webp',
        ),
      ],
      correctMapping: const {
        'h1': 'Sıcak',
        'h2': 'Sıcak',
        'c1': 'Soğuk',
        'c2': 'Soğuk',
      },
    ),
    CategorizationQuestion(
      id: 'cat-clothes-food',
      instruction: 'Giyilecekleri ve yenilecekleri ayır.',
      level: 'medium',
      categories: const ['Giyilecek', 'Yenilecek'],
      items: [
        _item(
          id: 'cl1',
          label: 'Tişört',
          iconName: 'checkroom',
          file: 'cat_tisort.webp',
        ),
        _item(
          id: 'cl2',
          label: 'Ayakkabı',
          iconName: 'checkroom',
          file: 'cat_ayakkabi.webp',
        ),
        _item(
          id: 'fd1',
          label: 'Ekmek',
          iconName: 'bakery_dining',
          file: 'cat_ekmek.webp',
        ),
        _item(
          id: 'fd2',
          label: 'Elma',
          iconName: 'apple',
          file: 'cat_elma.webp',
        ),
      ],
      correctMapping: const {
        'cl1': 'Giyilecek',
        'cl2': 'Giyilecek',
        'fd1': 'Yenilecek',
        'fd2': 'Yenilecek',
      },
    ),
  ];

  /// Zor: yenir/yenmez, canlı/cansız, gündüz/gece, doğal/yapay.
  static final _conceptual = <CategorizationQuestion>[
    CategorizationQuestion(
      id: 'cat-edible-1',
      instruction: 'Yenebilenleri ve yenmeyenleri ayır.',
      level: 'hard',
      categories: const ['Yenebilir', 'Yenmez'],
      items: [
        _item(
          id: 'e1',
          label: 'Elma',
          iconName: 'apple',
          file: 'cat_elma.webp',
        ),
        _item(
          id: 'e2',
          label: 'Ekmek',
          iconName: 'bakery_dining',
          file: 'cat_ekmek.webp',
        ),
        _item(
          id: 'n1',
          label: 'Taş',
          iconName: 'landscape',
          file: 'cat_tas.webp',
        ),
        _item(
          id: 'n2',
          label: 'Anahtar',
          iconName: 'vpn_key',
          file: 'cat_anahtar.webp',
        ),
      ],
      correctMapping: const {
        'e1': 'Yenebilir',
        'e2': 'Yenebilir',
        'n1': 'Yenmez',
        'n2': 'Yenmez',
      },
    ),
    CategorizationQuestion(
      id: 'cat-alive-1',
      instruction: 'Canlıları ve cansız varlıkları ayır.',
      level: 'hard',
      categories: const ['Canlı', 'Cansız'],
      items: [
        _item(
          id: 'lv1',
          label: 'Kuş',
          iconName: 'flutter_dash',
          file: 'cat_kus.webp',
        ),
        _item(
          id: 'lv2',
          label: 'Çiçek',
          iconName: 'local_florist',
          file: 'cat_cicek.webp',
        ),
        _item(
          id: 'nl1',
          label: 'Araba',
          iconName: 'directions_car',
          file: 'cat_araba.webp',
        ),
        _item(
          id: 'nl2',
          label: 'Taş',
          iconName: 'landscape',
          file: 'cat_tas.webp',
        ),
      ],
      correctMapping: const {
        'lv1': 'Canlı',
        'lv2': 'Canlı',
        'nl1': 'Cansız',
        'nl2': 'Cansız',
      },
    ),
    CategorizationQuestion(
      id: 'cat-day-night',
      instruction: 'Gündüz ve gece ile ilgili olanları ayır.',
      level: 'hard',
      categories: const ['Gündüz', 'Gece'],
      items: [
        _item(
          id: 'd1',
          label: 'Güneş',
          iconName: 'wb_sunny',
          file: 'cat_gunes.webp',
        ),
        _item(
          id: 'd2',
          label: 'Kahvaltı',
          iconName: 'bakery_dining',
          file: 'cat_ekmek.webp',
        ),
        _item(
          id: 'n1',
          label: 'Ay',
          iconName: 'nightlight',
          file: 'cat_ay.webp',
        ),
        _item(
          id: 'n2',
          label: 'Yıldızlar',
          iconName: 'star',
          file: 'cat_yildizlar.webp',
        ),
      ],
      correctMapping: const {
        'd1': 'Gündüz',
        'd2': 'Gündüz',
        'n1': 'Gece',
        'n2': 'Gece',
      },
    ),
    CategorizationQuestion(
      id: 'cat-nature-made',
      instruction: 'Doğada olanlar ile insan yapımı olanları ayır.',
      level: 'hard',
      categories: const ['Doğal', 'İnsan Yapımı'],
      items: [
        _item(
          id: 'na1',
          label: 'Güneş',
          iconName: 'wb_sunny',
          file: 'cat_gunes.webp',
        ),
        _item(
          id: 'na2',
          label: 'Ağaç',
          iconName: 'park',
          file: 'cat_agac.webp',
        ),
        _item(
          id: 'm1',
          label: 'Bardak',
          iconName: 'local_cafe',
          file: 'cat_bardak.webp',
        ),
        _item(
          id: 'm2',
          label: 'Telefon',
          iconName: 'smartphone',
          file: 'cat_telefon.webp',
        ),
      ],
      correctMapping: const {
        'na1': 'Doğal',
        'na2': 'Doğal',
        'm1': 'İnsan Yapımı',
        'm2': 'İnsan Yapımı',
      },
    ),
  ];
}
