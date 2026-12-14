import '../../../core/turkish_text.dart';
import '../../dialogue/domain/dialogue_models.dart';

/// Telaffuz kelimesi + mevcut curriculum görseli.
class PronunciationItem {
  const PronunciationItem({
    required this.word,
    required this.imageAsset,
    required this.distractors,
    this.keywords = const [],
  });

  final String word;
  final String imageAsset;
  final List<String> distractors;

  /// STT eşleşmesi için alternatif yazımlar (köpek / kopek).
  final List<String> keywords;

  List<String> get expectedKeywords => [
        word.toLowerCase(),
        ...keywords.map((e) => e.toLowerCase()),
      ];
}

/// Konuşma / iletişim / duygu diyalog setleri (Faz 15).
/// Üçü de aynı [DialogueRunnerEngine] ile çalışır.
abstract final class SocialDialogueCatalog {
  static const _img = 'assets/curriculum/images';

  /// Mevcut görsellerle telaffuz havuzu.
  static const pronunciationItems = <PronunciationItem>[
    PronunciationItem(
      word: 'elma',
      imageAsset: '$_img/cog_elma.webp',
      distractors: ['Masa', 'Araba'],
    ),
    PronunciationItem(
      word: 'armut',
      imageAsset: '$_img/cog_armut.webp',
      distractors: ['Kedi', 'Top'],
    ),
    PronunciationItem(
      word: 'muz',
      imageAsset: '$_img/cog_muz.webp',
      distractors: ['Kitap', 'Balık'],
    ),
    PronunciationItem(
      word: 'kedi',
      imageAsset: '$_img/cog_kedi.webp',
      distractors: ['Köpek', 'Kuş'],
    ),
    PronunciationItem(
      word: 'köpek',
      imageAsset: '$_img/cog_kopek.webp',
      distractors: ['Kedi', 'Araba'],
      keywords: ['kopek'],
    ),
    PronunciationItem(
      word: 'kuş',
      imageAsset: '$_img/cog_kus.webp',
      distractors: ['Balık', 'Masa'],
      keywords: ['kus'],
    ),
    PronunciationItem(
      word: 'araba',
      imageAsset: '$_img/cog_araba.webp',
      distractors: ['Masa', 'Elma'],
    ),
    PronunciationItem(
      word: 'masa',
      imageAsset: '$_img/cog_masa.webp',
      distractors: ['Top', 'Kitap'],
    ),
    PronunciationItem(
      word: 'güneş',
      imageAsset: '$_img/cat_gunes.webp',
      distractors: ['Top', 'Süt'],
      keywords: ['gunes'],
    ),
    PronunciationItem(
      word: 'top',
      imageAsset: '$_img/cat_top.webp',
      distractors: ['Elma', 'Okul'],
    ),
    PronunciationItem(
      word: 'kitap',
      imageAsset: '$_img/cat_kitap.webp',
      distractors: ['Balık', 'Bebek'],
    ),
    PronunciationItem(
      word: 'balık',
      imageAsset: '$_img/cat_balik.webp',
      distractors: ['Kuş', 'Muz'],
      keywords: ['balik'],
    ),
    PronunciationItem(
      word: 'süt',
      imageAsset: '$_img/lang_word_card_sut.webp',
      distractors: ['Su', 'Ekmek'],
      keywords: ['sut'],
    ),
    PronunciationItem(
      word: 'bebek',
      imageAsset: '$_img/lang_word_card_bebek.webp',
      distractors: ['Okul', 'Araba'],
    ),
    PronunciationItem(
      word: 'okul',
      imageAsset: '$_img/lang_word_card_okul.webp',
      distractors: ['Masa', 'Top'],
    ),
  ];

  /// Tek kelime (geriye uyum / test).
  static Dialogue pronunciation({String word = 'elma'}) {
    final needle = word.trim().isEmpty ? 'elma' : word.trim().toLowerCase();
    final item = pronunciationItems.firstWhere(
      (e) => e.word == needle,
      orElse: () => PronunciationItem(
        word: needle,
        imageAsset: '$_img/cog_elma.webp',
        distractors: const ['Masa', 'Araba'],
      ),
    );
    return _pronunciationDialogue([item]);
  }

  /// Tüm havuz — daha fazla soru (varsayılan Telaffuz oturumu).
  static Dialogue pronunciationSession({int? take}) {
    final items = take == null
        ? pronunciationItems
        : pronunciationItems.take(take).toList();
    return _pronunciationDialogue(items);
  }

  static Dialogue _pronunciationDialogue(List<PronunciationItem> items) {
    assert(items.isNotEmpty);
    final turns = <DialogueTurn>[];
    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final w = item.word;
      final label = TurkishText.capitalize(w);
      turns.add(
        DialogueTurn(
          id: 'p${i + 1}a',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Benimle tekrar et: “$w”.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: item.expectedKeywords,
          imageUrl: item.imageAsset,
          onCorrectFeedback: 'Harika söyledin!',
          onIncorrectFeedback: 'Bir daha “$w” demeyi dene.',
        ),
      );
      turns.add(
        DialogueTurn(
          id: 'p${i + 1}b',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Hangisi “$w”?',
          responseType: DialogueResponseType.choice,
          choices: [label, ...item.distractors],
          imageUrl: item.imageAsset,
          onCorrectFeedback: 'Doğru!',
          onIncorrectFeedback: 'Tekrar bak, hangisi “$w”?',
        ),
      );
    }
    turns.add(
      DialogueTurn(
        id: 'p-end',
        speaker: DialogueSpeaker.aiCharacter,
        text: 'Aferin! Telaffuz bitti.',
        responseType: DialogueResponseType.none,
      ),
    );
    return Dialogue(
      id: 'speech-pronounce-session-${items.length}',
      topic: 'Telaffuz',
      level: 'easy',
      turns: turns,
    );
  }

  static Dialogue communication() {
    return Dialogue(
      id: 'speech-comm-1',
      topic: 'İletişim',
      level: 'easy',
      turns: [
        DialogueTurn(
          id: 'c1',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Sabah okula geldiğinde ne dersin?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Günaydın!',
            'Uykum var',
            'Konuşmam',
          ],
          onCorrectFeedback: 'Harika bir başlangıç!',
          onIncorrectFeedback: 'Sabahları neşeyle “Günaydın” deriz.',
          imageUrl: '$_img/social_comm_greeting.webp',
        ),
        DialogueTurn(
          id: 'c2',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Şimdi söyle: “Günaydın!”.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: ['günaydın', 'gunaydin', 'merhaba', 'selam'],
          onCorrectFeedback: 'Çok güzel selam verdin!',
          onIncorrectFeedback: '“Günaydın” demeyi dene.',
          imageUrl: '$_img/social_comm_greeting.webp',
        ),
        DialogueTurn(
          id: 'c3',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Arkadaşlarınla oynamak için ne dersin?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Birlikte oynayalım mı?',
            'Topu bana ver',
            'Oynamayın',
          ],
          onCorrectFeedback: 'Çok nazikçe oyuna katılmak istedin!',
          onIncorrectFeedback: 'Birlikte oynamak için izin istemeyi dene.',
          imageUrl: '$_img/social_comm_play.webp',
        ),
        DialogueTurn(
          id: 'c4',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Şimdi söyle: “Birlikte oynayalım mı?”.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: [
            'birlikte',
            'oynayalım',
            'oynayalim',
            'oyun',
            'oynayalım mı',
            'oynayalim mi',
          ],
          onCorrectFeedback: 'Harika bir davet!',
          onIncorrectFeedback: '“Birlikte oynayalım mı” demeyi dene.',
          imageUrl: '$_img/social_comm_play.webp',
        ),
        DialogueTurn(
          id: 'c5',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Kitaba boyun yetişmeyince ne dersin?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Yardım eder misin?',
            'Hemen al',
            'Kalsın',
          ],
          onCorrectFeedback: 'Evet, kibarca yardım istedin.',
          onIncorrectFeedback: 'Kibarca yardım istemeyi dene.',
          imageUrl: '$_img/social_comm_help.webp',
        ),
        DialogueTurn(
          id: 'c6',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Şimdi söyle: “Yardım eder misin?”.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: [
            'yardım',
            'yardim',
            'eder',
            'misin',
            'lütfen',
            'lutfen',
          ],
          onCorrectFeedback: 'Çok nazik ve doğru istedin!',
          onIncorrectFeedback: '“Yardım eder misin” demeyi dene.',
          imageUrl: '$_img/social_comm_help.webp',
        ),
        DialogueTurn(
          id: 'c7',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Arkadaşın kalemi verince ne dersin?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Teşekkür ederim!',
            'Zaten benimdi',
            'Gerek yok',
          ],
          onCorrectFeedback: 'Evet, paylaşan arkadaşa teşekkür edilir.',
          onIncorrectFeedback: 'Paylaşım için teşekkür etmeyi dene.',
          imageUrl: '$_img/social_comm_thanks.webp',
        ),
        DialogueTurn(
          id: 'c8',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Şimdi söyle: “Teşekkür ederim!”.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: [
            'teşekkür',
            'tesekkur',
            'sağol',
            'sagol',
            'ederim',
          ],
          onCorrectFeedback: 'Çok kibarsın!',
          onIncorrectFeedback: '“Teşekkür ederim” demeyi dene.',
          imageUrl: '$_img/social_comm_thanks.webp',
        ),
        DialogueTurn(
          id: 'c9',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Okuldan ayrılırken ne dersin?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Hoşça kal!',
            'Bir şey demem',
            'Gidiyorum',
          ],
          onCorrectFeedback: 'Aferin, güzelce vedalaştın.',
          onIncorrectFeedback: 'Ayrılırken “Hoşça kal” deriz.',
          imageUrl: '$_img/social_comm_goodbye.webp',
        ),
        DialogueTurn(
          id: 'c10',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Şimdi söyle: “Hoşça kal!”.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: [
            'hoşça',
            'hosca',
            'kal',
            'görüşürüz',
            'gorusuruz',
            'bay',
          ],
          onCorrectFeedback: 'Harikasın, güzelce vedalaştın!',
          onIncorrectFeedback: '“Hoşça kal” demeyi dene.',
          imageUrl: '$_img/social_comm_goodbye.webp',
        ),
        DialogueTurn(
          id: 'c-end',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Aferin! İletişim turu bitti.',
          responseType: DialogueResponseType.none,
        ),
      ],
    );
  }

  static Dialogue emotionSocial() {
    return Dialogue(
      id: 'speech-emotion-1',
      topic: 'Duygu / Sosyal',
      level: 'medium',
      turns: [
        DialogueTurn(
          id: 'e1',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Bu bebek gülüyor. Nasıl hissediyor?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Mutlu',
            'Üzgün',
            'Kızgın',
          ],
          imageUrl: '$_img/lang_word_card_guluyor.webp',
          onCorrectFeedback: 'Evet, gülünce mutlu oluruz.',
          onIncorrectFeedback: 'Gülümseyen yüze tekrar bak.',
        ),
        DialogueTurn(
          id: 'e2',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Arkadaşın üzgün. Ona ne diyebiliriz?',
          responseType: DialogueResponseType.choice,
          choices: [
            'Yanındayım, yardım edebilirim',
            'Git buradan',
            'Gülmek zorundasın',
          ],
          imageUrl: '$_img/lang_word_card_cocuk.webp',
          onCorrectFeedback: 'Güzel bir destek cümlesi!',
          onIncorrectFeedback: 'Nazik bir destek seç.',
        ),
        DialogueTurn(
          id: 'e3',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Şimdi “mutlu” de.',
          responseType: DialogueResponseType.freeSpeech,
          expectedKeywords: ['mutlu'],
          onCorrectFeedback: 'Duyguyu adlandırdın.',
          onIncorrectFeedback: '“Mutlu” demeyi dene.',
          imageUrl: '$_img/lang_word_card_guluyor.webp',
        ),
        DialogueTurn(
          id: 'e4',
          speaker: DialogueSpeaker.aiCharacter,
          text: 'Aferin! Duygu konuşması bitti.',
          responseType: DialogueResponseType.none,
        ),
      ],
    );
  }
}

enum SocialSpeechModule {
  pronunciation('Telaffuz', 'Kelimeyi söyle, dinle'),
  communication('İletişim', 'İstek ve nazik konuşma'),
  emotion('Duygu / Sosyal', 'Yüz ifadesi ve destek');

  const SocialSpeechModule(this.label, this.subtitle);
  final String label;
  final String subtitle;

  Dialogue dialogue() => switch (this) {
        SocialSpeechModule.pronunciation =>
          SocialDialogueCatalog.pronunciationSession(),
        SocialSpeechModule.communication =>
          SocialDialogueCatalog.communication(),
        SocialSpeechModule.emotion => SocialDialogueCatalog.emotionSocial(),
      };
}
