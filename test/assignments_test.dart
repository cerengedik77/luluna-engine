import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/models/family_linking.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/features/assignments/data/assignment_repository.dart';
import 'package:luluna/features/assignments/domain/assignment_models.dart';
import 'package:luluna/features/assignments/domain/homework_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AssignmentMatching', () {
    test('demo-student ataması auth uid ile eşleşir', () {
      expect(
        AssignmentMatching.isForStudent('auth-xyz', ['demo-student-1']),
        isTrue,
      );
      expect(
        AssignmentMatching.isForStudent('demo-student-1', ['demo-student-1']),
        isTrue,
      );
      expect(
        AssignmentMatching.isForStudent('other', ['other-student']),
        isFalse,
      );
    });
  });

  group('AssignmentRepository', () {
    test('upsert, openForStudent, markCompletedMatching', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = AssignmentRepository(prefs);

      final hw = HomeworkAssignment(
        id: 'hw1',
        teacherId: 't1',
        title: 'Toplama – Orta',
        skill: SkillArea.mathematics,
        category: 'addition',
        difficulty: SkillTier.medium,
        questionCount: 10,
        studentIds: const ['demo-student-1'],
        createdAt: DateTime(2026, 8, 15),
      );
      await repo.upsert(hw);

      expect(repo.openForStudent('auth-uid').length, 1);
      expect(repo.forTeacher('t1').length, 1);

      final done = await repo.markCompletedMatching(
        studentId: 'auth-uid',
        skillName: 'mathematics',
        category: 'addition',
        difficulty: 'medium',
        questionCount: 10,
      );
      expect(done, ['hw1']);
      expect(repo.openForStudent('auth-uid'), isEmpty);
      expect(repo.forStudent('auth-uid').first.isCompletedBy('auth-uid'), isTrue);
    });

    test('soru bankası daha az soru verse de biten oturum ödevi kapatır', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = AssignmentRepository(prefs);
      await repo.upsert(
        HomeworkAssignment(
          id: 'hw2',
          teacherId: 't1',
          title: 'Çıkarma',
          skill: SkillArea.mathematics,
          category: 'subtraction',
          difficulty: SkillTier.easy,
          questionCount: 10,
          studentIds: const ['demo-student-1'],
          createdAt: DateTime(2026, 8, 15),
        ),
      );
      final done = await repo.markCompletedMatching(
        studentId: 's1',
        skillName: 'mathematics',
        category: 'subtraction',
        difficulty: 'easy',
        questionCount: 5,
      );
      expect(done, ['hw2']);
      expect(repo.openForStudent('s1'), isEmpty);
    });

    test('etkinlik ödevi markCompletedBySkill kategoriyle eşleşir', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = AssignmentRepository(prefs);
      await repo.upsert(
        HomeworkAssignment(
          id: 'hw-color',
          teacherId: 't1',
          title: 'Boyama',
          skill: SkillArea.coloring,
          category: 'coloring',
          difficulty: SkillTier.easy,
          questionCount: 1,
          studentIds: const ['demo-student-1'],
          createdAt: DateTime(2026, 8, 15),
        ),
      );
      final done = await repo.markCompletedBySkill(
        studentId: 'demo-student-1',
        skillName: 'coloring',
        category: 'coloring',
      );
      expect(done, ['hw-color']);
      expect(repo.openForStudent('demo-student-1'), isEmpty);
    });
  });

  group('HomeworkCatalog', () {
    test('soru oturumu yalnızca matematik ve Türkçe', () {
      expect(HomeworkCatalog.isQuestionSession(SkillArea.mathematics), isTrue);
      expect(HomeworkCatalog.isQuestionSession(SkillArea.language), isTrue);
      expect(HomeworkCatalog.isQuestionSession(SkillArea.coloring), isFalse);
      expect(HomeworkCatalog.isQuestionSession(SkillArea.puzzle), isFalse);
    });

    test('öğrenci rotası hub’larla hizalı', () {
      expect(
        HomeworkCatalog.studentRoute(
          skill: SkillArea.coloring,
          category: 'coloring',
          difficulty: SkillTier.easy,
          questionCount: 1,
          assignmentId: 'hw1',
        ),
        '/student/coloring',
      );
      expect(
        HomeworkCatalog.studentRoute(
          skill: SkillArea.puzzle,
          category: 'puzzle',
          difficulty: SkillTier.medium,
          questionCount: 1,
          assignmentId: 'hw1',
        ),
        '/student/puzzle',
      );
      final math = HomeworkCatalog.studentRoute(
        skill: SkillArea.mathematics,
        category: 'addition',
        difficulty: SkillTier.easy,
        questionCount: 10,
        assignmentId: 'hw1',
      );
      expect(math, contains('/student/math/addition/easy'));
      expect(math, contains('assignmentId=hw1'));
    });
  });

  group('FamilyLinking', () {
    test('kanonik kayıt id’si auth uid kullanır', () {
      expect(
        FamilyLinking.studentRecordId(
          authUserId: 'auth-xyz',
          email: 'other@test.com',
        ),
        'auth-xyz',
      );
      expect(
        FamilyLinking.studentRecordId(
          authUserId: '',
          email: 'other@test.com',
        ),
        FamilyLinking.demoChildId,
      );
    });

    test('veli kendi auth / eğitim id’sini izler', () {
      expect(
        FamilyLinking.parentWatches(
          attemptStudentId: 'parent-1',
          parentAuthId: 'parent-1',
          parentEmail: 'veli@ornek.com',
        ),
        isTrue,
      );
      expect(
        FamilyLinking.parentWatches(
          attemptStudentId: 'child-edu-1',
          parentAuthId: 'parent-1',
          parentEmail: 'veli@ornek.com',
          educationStudentId: 'child-edu-1',
        ),
        isTrue,
      );
      expect(
        FamilyLinking.parentWatches(
          attemptStudentId: 'baska-cocuk',
          parentAuthId: 'parent-1',
          parentEmail: 'veli@ornek.com',
        ),
        isFalse,
      );
    });

    test('ensureDemoAssignments öğretmenden öğrenciye 3 hazır ödev üretir', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = AssignmentRepository(prefs);

      await repo.ensureDemoAssignments(teacherId: 'demo-teacher-1');

      final teacherHw = repo.forTeacher('demo-teacher-1');
      expect(teacherHw.length, 3);
      expect(teacherHw.any((e) => e.title == 'Toplama Alıştırması'), isTrue);
      expect(teacherHw.any((e) => e.title == 'Zıt Kavramlar Oyunu'), isTrue);
      expect(teacherHw.any((e) => e.title == '4 Parçalı Yapboz'), isTrue);

      final studentOpen = repo.openForStudent('demo-student-1');
      expect(studentOpen.length, 3);
    });
  });
}
