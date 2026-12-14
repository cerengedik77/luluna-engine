import '../domain/scenario_models.dart';

/// Banknot görselleri (`assets/curriculum/images/money_*.webp`).
abstract final class ScenarioMoney {
  static const _base = 'assets/curriculum/images';
  static String asset(int amount) => '$_base/money_$amount.webp';
}

/// Günlük yaşam senaryoları — kısa, net, kibar iletişim (özel eğitim odaklı).
abstract final class ScenarioCatalog {
  static List<DailyLifeScenario> get all => [
        restaurant,
        market,
        grocery,
        bakery,
      ];

  static DailyLifeScenario? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  static Map<String, Object?> _bill(int amount, {required bool correct}) => {
        'id': '$amount',
        'label': '$amount TL',
        'correct': correct,
        'imageUrl': ScenarioMoney.asset(amount),
      };

  /// Restoran — selamla, sipariş ver, öde, teşekkür et.
  static final restaurant = DailyLifeScenario.fromMap({
    'scenario': 'restaurant',
    'title': 'Restoran',
    'description': 'Sipariş ver, doğru parayı öde, teşekkür et',
    'difficulty': 'easy',
    'npcRole': 'Garson',
    'steps': [
      {
        'id': 'greet',
        'type': 'npcSpeak',
        'speaker': 'Garson',
        'text': 'Merhaba! Hoş geldiniz. Bugün ne yemek istersiniz?',
      },
      {
        'id': 'order',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Garsona ne söylersin?',
        'hint': 'Pizza istediğini nazikçe söyle.',
        'choices': [
          {
            'id': 'pizza',
            'label': 'Merhaba, pizza istiyorum lütfen.',
            'correct': true,
          },
          {
            'id': 'quiet',
            'label': '(Hiçbir şey söyleme)',
            'correct': false,
          },
          {
            'id': 'leave',
            'label': 'Bir şey istemiyorum, gidiyorum.',
            'correct': false,
          },
        ],
      },
      {
        'id': 'price',
        'type': 'npcSpeak',
        'speaker': 'Garson',
        'text':
            'Tabii, hemen hazırlıyoruz. Pizza 50 TL. Ne kadar ödeyeceksiniz?',
      },
      {
        'id': 'pay',
        'type': 'paymentChoice',
        'speaker': 'Sen',
        'text': 'Doğru banknotu seç.',
        'hint': 'Garson 50 TL dedi. 50 TL olanı seç.',
        'choices': [
          _bill(20, correct: false),
          _bill(50, correct: true),
          _bill(100, correct: false),
        ],
      },
      {
        'id': 'thanks_npc',
        'type': 'npcSpeak',
        'speaker': 'Garson',
        'text': 'Teşekkür ederim. Buyurun, afiyet olsun!',
      },
      {
        'id': 'thanks_student',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Garsona nasıl cevap verirsin?',
        'hint': 'Teşekkür ederek vedalaş.',
        'choices': [
          {
            'id': 'thanks',
            'label': 'Teşekkür ederim, iyi günler.',
            'correct': true,
          },
          {
            'id': 'bye_rude',
            'label': 'Hadi bakayım.',
            'correct': false,
          },
          {
            'id': 'silent',
            'label': '(Sessiz kal ve çık)',
            'correct': false,
          },
        ],
      },
      {
        'id': 'done',
        'type': 'complete',
        'speaker': 'Garson',
        'text': 'Afiyet olsun! Yine bekleriz.',
      },
    ],
  });

  /// Market — kasiyerle alışveriş (20 TL süt).
  static final market = DailyLifeScenario.fromMap({
    'scenario': 'market',
    'title': 'Market',
    'description': 'Kasiyerle selamlaş, ürün söyle, öde',
    'difficulty': 'easy',
    'npcRole': 'Kasiyer',
    'steps': [
      {
        'id': 'm1',
        'type': 'npcSpeak',
        'speaker': 'Kasiyer',
        'text': 'Merhaba! İyi günler. Size nasıl yardımcı olabilirim?',
      },
      {
        'id': 'm2',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Kasiyere ne söylersin?',
        'hint': 'Süt istediğini söyle.',
        'choices': [
          {
            'id': 'milk',
            'label': 'Merhaba, bir litre süt istiyorum.',
            'correct': true,
          },
          {
            'id': 'no',
            'label': 'Bir şey istemiyorum.',
            'correct': false,
          },
          {
            'id': 'shout',
            'label': 'Ver şunu!',
            'correct': false,
          },
        ],
      },
      {
        'id': 'm3',
        'type': 'npcSpeak',
        'speaker': 'Kasiyer',
        'text':
            'Tabii, sütümüz var. Bir litre süt 20 TL. Ödemenizi alabilir miyim?',
      },
      {
        'id': 'm4',
        'type': 'paymentChoice',
        'speaker': 'Sen',
        'text': 'Doğru banknotu seç.',
        'hint': 'Süt 20 TL. 20 TL olanı seç.',
        'choices': [
          _bill(10, correct: false),
          _bill(20, correct: true),
          _bill(50, correct: false),
        ],
      },
      {
        'id': 'm5',
        'type': 'npcSpeak',
        'speaker': 'Kasiyer',
        'text': 'Teşekkür ederim. Poşetinizi alabilirsiniz.',
      },
      {
        'id': 'm6',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Nasıl vedalaşırsın?',
        'hint': 'Teşekkür edip iyi günler dile.',
        'choices': [
          {
            'id': 't',
            'label': 'Teşekkür ederim, iyi günler.',
            'correct': true,
          },
          {
            'id': 'x',
            'label': 'Hadi.',
            'correct': false,
          },
          {
            'id': 'ignore',
            'label': '(Hiçbir şey demeden çık)',
            'correct': false,
          },
        ],
      },
      {
        'id': 'm7',
        'type': 'complete',
        'speaker': 'Kasiyer',
        'text': 'İyi günler! Yine bekleriz.',
      },
    ],
  });

  /// Bakkal — ekmek 10 TL.
  static final grocery = DailyLifeScenario.fromMap({
    'scenario': 'grocery',
    'title': 'Bakkal',
    'description': 'Ekmek al ve teşekkür et',
    'difficulty': 'easy',
    'npcRole': 'Bakkal',
    'steps': [
      {
        'id': 'g1',
        'type': 'npcSpeak',
        'speaker': 'Bakkal',
        'text': 'Hoş geldin! Ne lazım bugün?',
      },
      {
        'id': 'g2',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Bakkala ne söylersin?',
        'hint': 'Ekmek istediğini söyle.',
        'choices': [
          {
            'id': 'bread',
            'label': 'Merhaba, bir ekmek istiyorum lütfen.',
            'correct': true,
          },
          {
            'id': 'nothing',
            'label': 'Bir şey yok, sadece bakıyorum.',
            'correct': false,
          },
          {
            'id': 'rude',
            'label': 'Ekmek ver.',
            'correct': false,
          },
        ],
      },
      {
        'id': 'g3',
        'type': 'npcSpeak',
        'speaker': 'Bakkal',
        'text': 'Buyur, taze ekmek. 10 TL lütfen.',
      },
      {
        'id': 'g4',
        'type': 'paymentChoice',
        'speaker': 'Sen',
        'text': 'Doğru banknotu seç.',
        'hint': 'Ekmek 10 TL. 10 TL olanı seç.',
        'choices': [
          _bill(5, correct: false),
          _bill(10, correct: true),
          _bill(20, correct: false),
        ],
      },
      {
        'id': 'g5',
        'type': 'npcSpeak',
        'speaker': 'Bakkal',
        'text': 'Teşekkürler. Güle güle kullan.',
      },
      {
        'id': 'g6',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Ne dersin?',
        'hint': 'Teşekkür ederek çık.',
        'choices': [
          {
            'id': 'thanks',
            'label': 'Teşekkür ederim, iyi günler.',
            'correct': true,
          },
          {
            'id': 'no',
            'label': 'Tamam.',
            'correct': false,
          },
          {
            'id': 'run',
            'label': '(Parayı bırakıp hemen çık)',
            'correct': false,
          },
        ],
      },
      {
        'id': 'g7',
        'type': 'complete',
        'speaker': 'Bakkal',
        'text': 'Güle güle! Yine gel.',
      },
    ],
  });

  /// Fırın — poğaça 20 TL.
  static final bakery = DailyLifeScenario.fromMap({
    'scenario': 'bakery',
    'title': 'Fırın',
    'description': 'Poğaça sipariş et',
    'difficulty': 'easy',
    'npcRole': 'Fırıncı',
    'steps': [
      {
        'id': 'b1',
        'type': 'npcSpeak',
        'speaker': 'Fırıncı',
        'text': 'Merhaba! Hoş geldiniz. Ne arzu edersiniz?',
      },
      {
        'id': 'b2',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Fırıncıya ne söylersin?',
        'hint': 'Poğaça istediğini söyle.',
        'choices': [
          {
            'id': 'pogaca',
            'label': 'Merhaba, bir poğaça istiyorum lütfen.',
            'correct': true,
          },
          {
            'id': 'water',
            'label': 'Sadece su istiyorum.',
            'correct': false,
          },
          {
            'id': 'point',
            'label': '(Parmakla gösterip hiçbir şey söyleme)',
            'correct': false,
          },
        ],
      },
      {
        'id': 'b3',
        'type': 'npcSpeak',
        'speaker': 'Fırıncı',
        'text':
            'Sıcak poğaçalarımız var. Bir poğaça 20 TL. Ödemenizi alayım.',
      },
      {
        'id': 'b4',
        'type': 'paymentChoice',
        'speaker': 'Sen',
        'text': 'Doğru banknotu seç.',
        'hint': 'Poğaça 20 TL. 20 TL olanı seç.',
        'choices': [
          _bill(10, correct: false),
          _bill(20, correct: true),
          _bill(50, correct: false),
        ],
      },
      {
        'id': 'b5',
        'type': 'npcSpeak',
        'speaker': 'Fırıncı',
        'text': 'Buyurun, poğaçanız hazır. Afiyet olsun!',
      },
      {
        'id': 'b6',
        'type': 'studentChoice',
        'speaker': 'Sen',
        'text': 'Nasıl teşekkür edersin?',
        'hint': 'Teşekkür edip iyi günler dile.',
        'choices': [
          {
            'id': 'thanks',
            'label': 'Teşekkür ederim, iyi günler.',
            'correct': true,
          },
          {
            'id': 'no',
            'label': 'Hayır.',
            'correct': false,
          },
          {
            'id': 'grab',
            'label': '(Poğaçayı alıp konuşmadan çık)',
            'correct': false,
          },
        ],
      },
      {
        'id': 'b7',
        'type': 'complete',
        'speaker': 'Fırıncı',
        'text': 'Rica ederim! Yine bekleriz.',
      },
    ],
  });
}
