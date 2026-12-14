import '../../education/domain/activity_models.dart';

/// Türkçe / dil alt kategorileri.
abstract final class LanguageCategories {
  /// Öğrenci hub / ödev — MEB özel eğitim: 5N1K, kavram, zıt, cümle.
  static const mvp = <ActivityCategoryDef>[
    ActivityCategoryDef(
      id: 'five_w1h',
      title: '5N1K',
      description: 'Kim, ne, nerede, ne zaman, nasıl, neden',
      iconName: 'quiz',
      tag: '10 soru',
    ),
    ActivityCategoryDef(
      id: 'concepts',
      title: 'Kavramlar',
      description: 'Büyük–küçük, uzun–kısa…',
      iconName: 'category',
      tag: '10 soru',
    ),
    ActivityCategoryDef(
      id: 'antonyms',
      title: 'Zıt Kavramlar',
      description: 'Zıt anlamlıyı bul',
      iconName: 'compare_arrows',
      tag: '10 soru',
    ),
    ActivityCategoryDef(
      id: 'word_ordering',
      title: 'Kelime / Cümle Sıralama',
      description: 'Cümleyi doğru kur',
      iconName: 'reorder',
      tag: '10 cümle',
    ),
  ];

  /// Üretici kapsamı / sonraki fazlar (hub’da gösterilmez).
  static const backlog = <ActivityCategoryDef>[
    ActivityCategoryDef(
      id: 'synonyms',
      title: 'Eş Anlamlılar',
      description: 'Aynı anlamda olanı bul',
      iconName: 'sync_alt',
      tag: 'Aynı Anlam',
    ),
    ActivityCategoryDef(
      id: 'homophones',
      title: 'Eş Sesliler',
      description: 'Aynı ses, farklı anlam',
      iconName: 'record_voice_over',
      tag: 'Aynı Ses',
    ),
    ActivityCategoryDef(
      id: 'alphabetical',
      title: 'Alfabetik Sıralama',
      description: 'Kelimeleri alfabetik sıraya koy',
      iconName: 'sort_by_alpha',
      tag: 'A–Z',
    ),
    ActivityCategoryDef(
      id: 'event_ordering',
      title: 'Olay Sıralama',
      description: 'Olayları doğru sıraya koy',
      iconName: 'view_timeline',
    ),
  ];

  static const all = [...mvp, ...backlog];

  static ActivityCategoryDef? byId(String id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Seviye seçilmeden doğrudan tüm benzersiz sorularla oynanan kategoriler.
  static bool isFlatSession(String categoryId) =>
      categoryId == 'five_w1h' ||
      categoryId == 'word_ordering' ||
      categoryId == 'concepts' ||
      categoryId == 'antonyms';

  static int flatQuestionCount(String categoryId) => switch (categoryId) {
        'five_w1h' || 'word_ordering' || 'antonyms' => 10,
        'concepts' => 10,
        _ => 5,
      };
}
