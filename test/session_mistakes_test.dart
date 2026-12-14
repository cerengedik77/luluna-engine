import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/data/models/education_question.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/education/domain/activity_engine.dart';

EducationQuestion _q(String id, String answer) => EducationQuestion(
      id: id,
      category: 'number_recognition',
      skill: SkillArea.mathematics,
      difficulty: SkillTier.easy,
      instruction: 'Say',
      questionText: 'Soru $id',
      choices: const ['1', '2', '3'],
      correctAnswer: answer,
    );

void main() {
  test('mistakesFor yanlış deneme sayısını soruya göre toplar', () {
    final engine = ActivityEngine(
      studentId: 's1',
      questions: [_q('a', '2'), _q('b', '3')],
    );
    expect(engine.submit('1').correct, isFalse);
    expect(engine.submit('9').correct, isFalse);
    expect(engine.submit('2').correct, isTrue);
    expect(engine.submit('3').correct, isTrue);

    final result = engine.result();
    final mistakes = result.mistakesFor(engine.questions);
    expect(mistakes, hasLength(1));
    expect(mistakes.first.questionId, 'a');
    expect(mistakes.first.wrongCount, 2);
    expect(mistakes.first.wrongAnswers, ['1', '9']);
    expect(mistakes.first.questionNumber, 1);
  });

  test('hiç yanlış yoksa mistakes boş', () {
    final engine = ActivityEngine(
      studentId: 's1',
      questions: [_q('a', '2')],
    );
    engine.submit('2');
    expect(engine.result().mistakesFor(engine.questions), isEmpty);
  });
}
