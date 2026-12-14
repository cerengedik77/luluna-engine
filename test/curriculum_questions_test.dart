import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/core/turkish_text.dart';

void main() {
  group('Müfredat soruları (questions.json)', () {
    late List<Map<String, dynamic>> items;

    setUpAll(() {
      final file = File('assets/curriculum/questions.json');
      expect(file.existsSync(), isTrue);
      final raw = jsonDecode(file.readAsStringSync()) as List<dynamic>;
      items = [
        for (final e in raw) Map<String, dynamic>.from(e as Map),
      ];
    });

    test('her soruda metin, cevap ve en az 2 şık var', () {
      expect(items, isNotEmpty);
      for (final m in items) {
        final id = '${m['id']}';
        final text = '${m['questionText'] ?? ''}'.trim();
        final answer = '${m['correctAnswer'] ?? ''}'.trim();
        final choices = [
          for (final c in (m['choices'] as List? ?? const [])) '$c'.trim(),
        ];
        expect(text, isNotEmpty, reason: id);
        expect(answer, isNotEmpty, reason: id);
        expect(choices.length, greaterThanOrEqualTo(2), reason: id);
        expect(
          choices.map((e) => e.toLowerCase()),
          contains(answer.toLowerCase()),
          reason: id,
        );
      }
    });

    test('bölme sorusu “kaç … olur?” ile biter, yarım “kaç?” yok', () {
      for (final m in items) {
        final id = '${m['id']}';
        final text = '${m['questionText'] ?? ''}';
        expect(text, isNot(equals('Her kutuda kaç?')), reason: id);
        // Kolay/orta: kutu paylaşımı. Zor: hikâye problemi (farklı kalıp).
        if (id.contains('division') && !id.contains('_hard_')) {
          expect(
            text.toLowerCase(),
            contains('her kutuda kaç'),
            reason: id,
          );
          expect(text.endsWith('olur?'), isTrue, reason: id);
          expect(text.endsWith('kaç?'), isFalse, reason: id);
        }
      }
    });

    test('zıt kavram metni ek takılmaz', () {
      for (final m in items.where((e) => e['skill'] == 'antonyms')) {
        final text = '${m['questionText']}';
        expect(text, contains('sözcüğünün zıt anlamlısı hangisidir?'), reason: '${m['id']}');
        expect(text, isNot(contains('"in ')), reason: '${m['id']}');
        expect(text, isNot(contains('”in ')), reason: '${m['id']}');
      }
    });

    test('bağlı görsel varsa asset dosyası var', () {
      for (final m in items) {
        final id = '${m['id']}';
        final url = '${m['imageUrl'] ?? ''}'.trim();
        if (url.isEmpty) continue;
        expect(
          url.startsWith('assets/'),
          isTrue,
          reason: id,
        );
        expect(File(url).existsSync(), isTrue, reason: '$id → $url');
      }
    });

    test('matematik MVP aynı zorlukta içerik tekrarı yok', () {
      const cats = {'number_recognition', 'addition', 'subtraction'};
      final seen = <String, String>{};
      for (final m in items.where((e) => cats.contains('${e['category']}'))) {
        final key =
            '${m['category']}|${m['difficulty']}|${'${m['questionText']}'.trim()}|${m['correctAnswer']}';
        final id = '${m['id']}';
        expect(
          seen.containsKey(key),
          isFalse,
          reason: 'duplicate $id vs ${seen[key]}',
        );
        seen[key] = id;
      }
    });

    test('şıklar ve cevaplar büyük harfle başlar', () {
      for (final m in items) {
        final id = '${m['id']}';
        final answer = '${m['correctAnswer'] ?? ''}';
        final choices = [
          for (final c in (m['choices'] as List? ?? const [])) '$c',
        ];
        expect(
          TurkishText.capitalize(answer),
          answer,
          reason: id,
        );
        for (final c in choices) {
          expect(TurkishText.capitalize(c), c, reason: '$id → $c');
        }
      }
    });

    test('kavram sorularında iki seçilebilir şık var', () {
      final concepts = items.where((m) => m['skill'] == 'concepts');
      expect(concepts.length, greaterThanOrEqualTo(10));
      for (final m in concepts) {
        final choices = m['choices'] as List;
        expect(choices.length, greaterThanOrEqualTo(2), reason: '${m['id']}');
      }
    });
  });
}
