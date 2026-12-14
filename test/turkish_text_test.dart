import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/core/turkish_text.dart';

void main() {
  group('TurkishText.capitalize', () {
    test('Türkçe ilk harfi büyütür', () {
      expect(TurkishText.capitalize('büyük'), 'Büyük');
      expect(TurkishText.capitalize('ılık'), 'Ilık');
      expect(TurkishText.capitalize('ışıklı'), 'Işıklı');
      expect(TurkishText.capitalize('içecek'), 'İçecek');
      expect(TurkishText.capitalize('sevinçli'), 'Sevinçli');
    });

    test('zaten büyük veya sayı ise dokunmaz', () {
      expect(TurkishText.capitalize('Büyük'), 'Büyük');
      expect(TurkishText.capitalize('4'), '4');
      expect(TurkishText.capitalize('12'), '12');
      expect(TurkishText.capitalize(''), '');
    });
  });
}
