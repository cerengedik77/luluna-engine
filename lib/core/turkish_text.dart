/// Türkçe şık / etiket: yalnızca ilk harfi büyütür (`i`→`İ`, `ı`→`I`).
/// Sayıyla veya harf olmayan karakterle başlayan metin değişmez.
abstract final class TurkishText {
  static String capitalize(String input) {
    if (input.isEmpty) return input;
    final first = input[0];
    if (!_isLetter(first)) return input;
    final upper = _upperTr(first);
    if (upper == first) return input;
    return '$upper${input.substring(1)}';
  }

  static List<String> capitalizeAll(Iterable<String> items) => [
        for (final e in items) capitalize(e),
      ];

  static String _upperTr(String ch) => switch (ch) {
        'i' => 'İ',
        'ı' => 'I',
        'ş' => 'Ş',
        'ğ' => 'Ğ',
        'ü' => 'Ü',
        'ö' => 'Ö',
        'ç' => 'Ç',
        _ => ch.toUpperCase(),
      };

  static bool _isLetter(String ch) {
    final c = ch.codeUnitAt(0);
    if (c >= 65 && c <= 90) return true;
    if (c >= 97 && c <= 122) return true;
    return 'çğıöşüÇĞİÖŞÜ'.contains(ch);
  }
}
