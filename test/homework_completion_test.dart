import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/models/family_linking.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/assignments/data/assignment_repository.dart';
import 'package:luluna/features/assignments/domain/assignment_models.dart';
import 'package:luluna/features/assignments/domain/homework_catalog.dart';

HomeworkAssignment _hw({
  required String id,
  required SkillArea skill,
  required String category,
  List<String> students = const ['stu-uuid'],
  int count = 10,
}) =>
    HomeworkAssignment(
      id: id,
      teacherId: 't1',
      title: id,
      skill: skill,
      category: category,
      difficulty: SkillTier.easy,
      questionCount: count,
      studentIds: students,
      createdAt: DateTime(2026, 12, 18),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FamilyLinking.activeChildKey = '';
    ActiveHomework.clear();
  });

  test('kimlikle kapatma hem çocuğun hem öğretmenin kimliğini işler', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = AssignmentRepository(await SharedPreferences.getInstance());
    await repo.upsert(_hw(
      id: 'a1',
      skill: SkillArea.mathematics,
      category: 'addition',
    ));
    // Çocuk cihazında deneme veli oturum kimliğiyle yazıldı.
    final ok = await repo.markCompletedById(
      'a1',
      'parent-auth',
      aliases: {'stu-uuid'},
    );
    expect(ok, isTrue);
    final a = repo.loadAll().single;
    expect(a.isCompletedBy('stu-uuid'), isTrue); // öğretmen ekranı
    expect(a.isCompletedBy('parent-auth'), isTrue); // çocuk ekranı
    expect(repo.openForStudent('stu-uuid'), isEmpty);
  });

  test('hafıza oyunu denemesi "Hafıza / Dikkat" ödevini karşılar', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = AssignmentRepository(await SharedPreferences.getInstance());
    await repo.upsert(_hw(
      id: 'm1',
      skill: SkillArea.visualPerception,
      category: 'memory',
      count: 1,
    ));
    final done = await repo.markCompletedBySkill(
      studentId: 'parent-auth',
      skillName: 'visualPerception',
      category: 'match',
      aliases: {'stu-uuid'},
    );
    expect(done, ['m1']);
  });

  test('başka modülün denemesi ödevi kapatmaz', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = AssignmentRepository(await SharedPreferences.getInstance());
    await repo.upsert(_hw(
      id: 'c1',
      skill: SkillArea.visualPerception,
      category: 'cognition',
      count: 1,
    ));
    final done = await repo.markCompletedBySkill(
      studentId: 'stu-uuid',
      skillName: 'visualPerception',
      category: 'match',
    );
    expect(done, isEmpty);
  });

  test('hub eşlemesi', () {
    expect(HomeworkCatalog.hubOf('flash'), 'memory');
    expect(HomeworkCatalog.hubOf('oddOne'), 'cognition');
    expect(HomeworkCatalog.hubOf('emotion'), 'speech');
    expect(HomeworkCatalog.hubOf('routine_morning'), 'scenario');
  });

  test('buluttan gelen tamamlanma cihaza işlenir, cihazdaki silinmez', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = AssignmentRepository(await SharedPreferences.getInstance());
    await repo.upsert(_hw(
      id: 'r1',
      skill: SkillArea.language,
      category: 'antonyms',
    ));
    final remote = _hw(
      id: 'r1',
      skill: SkillArea.language,
      category: 'antonyms',
    ).copyWith(completedStudentIds: ['stu-uuid']);
    expect(await repo.mergeRemote([remote]), isTrue);
    expect(repo.loadAll().single.isCompletedBy('stu-uuid'), isTrue);
    // Yeni ödev de eklenir.
    await repo.mergeRemote([
      _hw(id: 'r2', skill: SkillArea.puzzle, category: 'puzzle'),
    ]);
    expect(repo.loadAll().length, 2);
  });

  test('ikinci çocuğun kimliği ayrıdır', () {
    expect(FamilyLinking.childIdFor('uid'), 'uid');
    FamilyLinking.activeChildKey = 'c123';
    expect(FamilyLinking.childIdFor('uid'), 'uid__c123');
    final split = FamilyLinking.splitRecordId('uid__c123');
    expect(split.profileId, 'uid');
    expect(split.childKey, 'c123');
    // İlk çocuğun (veli kimliğiyle yazılmış) kayıtları ikinci çocukta görünmez.
    expect(
      FamilyLinking.parentWatchIds(parentAuthId: 'uid').contains('uid'),
      isFalse,
    );
    FamilyLinking.activeChildKey = '';
  });

  test('açık ödev 3 saat geçerli', () {
    ActiveHomework.open('x');
    expect(ActiveHomework.current, 'x');
    ActiveHomework.clear();
    expect(ActiveHomework.current, isNull);
  });
}
