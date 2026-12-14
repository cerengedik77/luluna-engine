import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/app/widgets/education_ui.dart';
import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/features/assignments/data/assignment_repository.dart';
import 'package:luluna/features/assignments/domain/assignment_models.dart';
import 'package:luluna/features/assignments/presentation/assignment_providers.dart';
import 'package:luluna/features/student/presentation/student_homework_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Öğrenci ödev listesi kartları ve LulunaForwardArrow animasyon ikonu doğrulanır', (tester) async {
    SharedPreferences.setMockInitialValues({
      'active_role': 'student',
      'user_role': 'student',
      'demo_mode': false,
      'education_accessibility_v1': '{"reducedDistractionMode": false}',
    });
    final prefs = await SharedPreferences.getInstance();
    final repo = AssignmentRepository(prefs);

    await repo.upsert(
      HomeworkAssignment(
        id: 'test_hw_math',
        teacherId: 'teacher_1',
        title: 'Toplama Alıştırması',
        skill: SkillArea.mathematics,
        category: 'addition',
        difficulty: SkillTier.easy,
        questionCount: 8,
        studentIds: const ['demo-student-1'],
        createdAt: DateTime.now(),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          assignmentRepositoryProvider.overrideWithValue(repo),
        ],
        child: const MaterialApp(
          home: StudentHomeworkScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Kart başlığı ve rozetler doğrulanır
    expect(find.text('Toplama Alıştırması'), findsOneWidget);
    expect(find.text('8 Soru'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    // Kart içindeki sağ ok animasyonu (LulunaForwardArrow) ve modül ikonu doğrulanır
    expect(find.byType(LulunaForwardArrow), findsOneWidget);
    expect(find.byType(EducationModuleIcon), findsOneWidget);
  });
}
