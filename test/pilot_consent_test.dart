import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/features/consent/pilot_consent.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/engine/data/attempt_meta_store.dart';
import 'package:luluna/features/engine/domain/trial.dart';

void main() {
  test('pilot rızası cihazda saklanır ve sürüm kontrol edilir', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final repo = PilotConsentRepository(prefs, null);
    expect(repo.read('u1'), isNull);

    await repo.save(
      'u1',
      PilotConsent(
        textVersion: PilotConsent.currentVersion,
        behavioralData: true,
        shareWithTeacher: false,
        researchUse: false,
        decidedAt: DateTime(2026, 12, 15),
      ),
    );
    final back = repo.read('u1')!;
    expect(back.isCurrent, isTrue);
    expect(back.behavioralData, isTrue);
    expect(back.shareWithTeacher, isFalse);

    final old = PilotConsent.fromMap({
      'v': 'eski',
      'behavioral': true,
      'share': true,
      'research': true,
      'at': '2026-01-01T00:00:00.000',
    })!;
    expect(old.isCurrent, isFalse);
  });

  test('yerel sürümde rıza gerekmez; kurallar buna göre', () {
    // Testler Supabase olmadan çalışır.
    expect(pilotConsentRequired(), isFalse);
    expect(pilotConsentPending(null), isFalse);
    expect(behavioralDataAllowed(null), isTrue);
    expect(teacherSharingAllowed(null), isTrue);
  });

  test('deneme v2 alanları buluta doğru eşlenir', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AttemptMetaStore(prefs);
    final attempt = ActivityAttempt(
      id: 'a1',
      studentId: 'kid',
      skill: 'mathematics',
      category: 'addition',
      difficulty: 'easy',
      questionId: 'q1',
      givenAnswer: '3',
      correct: true,
      attemptedAt: DateTime(2026, 12, 15),
    );
    var fields = store.cloudFields(attempt);
    expect(fields['prompt_level'], 'independent');
    expect(fields['context'], 'app');
    expect(fields['source'], 'game');
    expect(fields['skill_id'], 'mat.toplama');
    expect(fields['goal_id'], 'mat.toplama.h1');

    await store.put('a1', prompt: PromptLevel.model);
    fields = AttemptMetaStore(prefs).cloudFields(attempt);
    expect(fields['prompt_level'], 'model');
  });
}
