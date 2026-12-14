import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/core/text_utils.dart';

void main() {
  group('TextUtils.fixTurkish', () {
    test('Bozuk UTF-8 / Replacement character içeren öğretmen ismini onarır', () {
      expect(TextUtils.fixTurkish('gretmen Inceleme'), 'Öğretmen İnceleme');
      expect(TextUtils.fixTurkish('ğretmen Inceleme'), 'Öğretmen İnceleme');
      expect(TextUtils.fixTurkish('\uFFFDgretmen Inceleme'), 'Öğretmen İnceleme');
      expect(TextUtils.fixTurkish('gretmen'), 'Öğretmen');
    });

    test('Bozuk UTF-8 / Replacement character içeren öğrenci ismini onarır', () {
      expect(TextUtils.fixTurkish('grenci'), 'Öğrenci');
      expect(TextUtils.fixTurkish('ğrenci'), 'Öğrenci');
    });

    test('Mojibake UTF-8 karakterlerini onarır', () {
      expect(TextUtils.fixTurkish('Ã–ÄŸretmen'), 'Öğretmen');
    });

    test('Düzgün metinleri bozmaz', () {
      expect(TextUtils.fixTurkish('Öğretmen İnceleme'), 'Öğretmen İnceleme');
      expect(TextUtils.fixTurkish('Ahmet Yılmaz'), 'Ahmet Yılmaz');
    });
  });
}
