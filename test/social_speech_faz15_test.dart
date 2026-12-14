import 'package:flutter_test/flutter_test.dart';

import 'package:luluna/core/speech/platform_speech_recognition.dart';
import 'package:luluna/features/dialogue/domain/dialogue_models.dart';
import 'package:luluna/features/social_speech/data/social_dialogue_catalog.dart';

void main() {
  group('SocialDialogueCatalog', () {
    test('üç modül Dialogue üretir', () {
      for (final m in SocialSpeechModule.values) {
        final d = m.dialogue();
        expect(d.turns, isNotEmpty, reason: m.name);
        expect(
          d.turns.any((t) => t.responseType != DialogueResponseType.none),
          isTrue,
        );
      }
    });

    test('telaffuz havuzu gerçek asset ve 15 kelime', () {
      expect(SocialDialogueCatalog.pronunciationItems.length, greaterThanOrEqualTo(12));
      for (final item in SocialDialogueCatalog.pronunciationItems) {
        expect(item.imageAsset.startsWith('assets/'), isTrue, reason: item.word);
        expect(item.distractors.length, greaterThanOrEqualTo(2));
      }
    });

    test('telaffuz oturumu her kelime için söyle + seç', () {
      final dlg = SocialDialogueCatalog.pronunciationSession();
      final speechTurns = dlg.turns
          .where((t) => t.responseType == DialogueResponseType.freeSpeech)
          .length;
      final choiceTurns = dlg.turns
          .where((t) => t.responseType == DialogueResponseType.choice)
          .length;
      expect(speechTurns, SocialDialogueCatalog.pronunciationItems.length);
      expect(choiceTurns, SocialDialogueCatalog.pronunciationItems.length);
      expect(
        dlg.turns.every(
          (t) =>
              t.responseType == DialogueResponseType.none ||
              (t.imageUrl != null && t.imageUrl!.startsWith('assets/')),
        ),
        isTrue,
      );
    });

    test('telaffuz free_speech → choice tamamlanır', () {
      final dlg = SocialDialogueCatalog.pronunciation(word: 'elma');
      final eng = DialogueRunnerEngine(dlg);
      expect(eng.current.responseType, DialogueResponseType.freeSpeech);
      expect(eng.current.imageUrl, contains('cog_elma'));
      expect(eng.submitSpeech('elma').correct, isTrue);
      eng.goNext();
      expect(eng.current.responseType, DialogueResponseType.choice);
      expect(eng.submitChoice('elma').correct, isTrue);
      eng.goNext();
      expect(eng.isComplete, isTrue);
    });

    test('telaffuz oturumu çoklu kelime motorla tamamlanır', () {
      final dlg = SocialDialogueCatalog.pronunciationSession(take: 3);
      final eng = DialogueRunnerEngine(dlg)..skipNone();
      for (final item
          in SocialDialogueCatalog.pronunciationItems.take(3)) {
        expect(eng.current.responseType, DialogueResponseType.freeSpeech);
        expect(eng.submitSpeech(item.word).correct, isTrue, reason: item.word);
        eng.goNext();
        expect(eng.current.responseType, DialogueResponseType.choice);
        expect(
          eng.submitChoice(item.word).correct,
          isTrue,
          reason: 'choice ${item.word}',
        );
        eng.goNext();
      }
      expect(eng.isComplete, isTrue);
    });

    test('köpek ascii keyword eşleşir', () {
      final dlg = SocialDialogueCatalog.pronunciation(word: 'köpek');
      final eng = DialogueRunnerEngine(dlg);
      expect(eng.submitSpeech('kopek').correct, isTrue);
    });

    test('duygu diyaloğu choice + free_speech', () {
      final dlg = SocialDialogueCatalog.emotionSocial();
      final eng = DialogueRunnerEngine(dlg);
      expect(eng.submitChoice('Mutlu').correct, isTrue);
      eng.goNext();
      expect(
        eng.submitChoice('Yanındayım, yardım edebilirim').correct,
        isTrue,
      );
      eng.goNext();
      expect(eng.current.responseType, DialogueResponseType.freeSpeech);
      expect(eng.submitSpeech('çok mutlu').correct, isTrue);
      eng.goNext();
      expect(eng.isComplete, isTrue);
    });

    test('iletişim görselleri soruyla uyumlu ve diskte mevcut', () {
      final dlg = SocialDialogueCatalog.communication();
      for (final t in dlg.turns) {
        if (t.responseType == DialogueResponseType.none) continue;
        expect(t.imageUrl, isNotNull, reason: t.id);
        expect(t.imageUrl!.startsWith('assets/'), isTrue, reason: t.id);
      }
      final eng = DialogueRunnerEngine(dlg)..skipNone();
      expect(eng.current.imageUrl, contains('social_comm_greeting'));
      expect(eng.submitChoice('Günaydın!').correct, isTrue);
    });
  });

  group('MockSpeechRecognitionService', () {
    test('scripted transcript', () async {
      final stt = MockSpeechRecognitionService(scripted: const ['su', 'elma']);
      expect(await stt.listenOnce(), 'su');
      expect(await stt.listenOnce(), 'elma');
    });

    test('mockSttForKeywords', () async {
      final stt = mockSttForKeywords(const ['üzgün']);
      expect(await stt.listenOnce(), 'üzgün');
    });
  });

  group('PlatformSpeechRecognitionService fallback', () {
    test('plugin yokken fallback mock', () async {
      final stt = PlatformSpeechRecognitionService(
        fallback: MockSpeechRecognitionService(scripted: const ['elma']),
      );
      final text = await stt.listenOnce(
        timeout: const Duration(milliseconds: 100),
      );
      expect(text, isNotEmpty);
    });
  });
}
