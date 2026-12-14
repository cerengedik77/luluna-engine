/// Türkçe karakter ve UTF-8 / Mojibake onarım yardımcıları.
class TextUtils {
  const TextUtils._();

  /// Bozuk UTF-8 / Replacement Character (\uFFFD / ) içeren Türkçe kelimeleri onarır.
  static String fixTurkish(String? input) {
    if (input == null || input.isEmpty) return '';
    var text = input.trim();

    // 1. Mojibake çözümü (örn. Ã– -> Ö)
    const mojibake = {
      'Ã–': 'Ö',
      'Ãœ': 'Ü',
      'Ã‡': 'Ç',
      'Åž': 'Ş',
      'Äž': 'Ğ',
      'Ä°': 'İ',
      'Ã¶': 'ö',
      'Ã¼': 'ü',
      'Ã§': 'ç',
      'ÅŸ': 'ş',
      'ÄŸ': 'ğ',
      'Ä±': 'ı',
    };
    for (final entry in mojibake.entries) {
      if (text.contains(entry.key)) {
        text = text.replaceAll(entry.key, entry.value);
      }
    }

    // 2. Replacement character (\uFFFD veya ) içeren kelimeleri onar
    text = text
        .replaceAll(RegExp(r'[\uFFFD]gretmen', caseSensitive: false), 'Öğretmen')
        .replaceAll(RegExp(r'[\uFFFD]ğretmen', caseSensitive: false), 'Öğretmen')
        .replaceAll(RegExp(r'[\uFFFD]grenci', caseSensitive: false), 'Öğrenci')
        .replaceAll(RegExp(r'[\uFFFD]ğrenci', caseSensitive: false), 'Öğrenci')
        .replaceAll(RegExp(r'[\uFFFD]nceleme', caseSensitive: false), 'İnceleme');

    // Kalan tekil replacement karakterlerini temizle
    text = text.replaceAll('\uFFFD', '').replaceAll('', '');

    // 3. Kelimenin tam kendisi 'gretmen' veya 'ğretmen' veya 'grenci' veya 'ğrenci' ise
    text = text
        .replaceAllMapped(RegExp(r'(^|\s)gretmen(?=$|\s)', caseSensitive: false), (m) => '${m[1]}Öğretmen')
        .replaceAllMapped(RegExp(r'(^|\s)ğretmen(?=$|\s)', caseSensitive: false), (m) => '${m[1]}Öğretmen')
        .replaceAllMapped(RegExp(r'(^|\s)grenci(?=$|\s)', caseSensitive: false), (m) => '${m[1]}Öğrenci')
        .replaceAllMapped(RegExp(r'(^|\s)ğrenci(?=$|\s)', caseSensitive: false), (m) => '${m[1]}Öğrenci');

    // 4. Inceleme -> İnceleme
    text = text.replaceAll(RegExp(r'\bInceleme\b'), 'İnceleme');

    return text.trim();
  }
}
