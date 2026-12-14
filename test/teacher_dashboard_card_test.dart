import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/app/widgets/education_ui.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/features/teacher/presentation/teacher_dashboard_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Öğretmen paneli boş öğrenci kartı ve aktif öğrenci çipi doğru render edilir', (tester) async {
    SharedPreferences.setMockInitialValues({
      'active_role': 'teacher',
      'user_role': 'teacher',
      'demo_mode': false,
      'education_accessibility_v1': '{"reducedDistractionMode": false}',
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          teacherStudentsProvider.overrideWith((ref) => Future.value([])),
        ],
        child: const MaterialApp(
          home: TeacherDashboardScreen(),
        ),
      ),
    );

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // '0 Aktif Öğrenci' çipi doğrulanır
    expect(find.text('0 Aktif Öğrenci'), findsOneWidget);

    // 'Henüz Öğrenci Yok' kart başlığı doğrulanır
    expect(find.text('Henüz Öğrenci Yok'), findsOneWidget);

    // Kart içindeki sağa doğru ok animasyonu doğrulanır
    expect(find.byType(LulunaForwardArrow), findsWidgets);

    // Kartın açıklama metni doğrulanır
    expect(
      find.text('Veliden aldığınız davet kodunu girerek öğrenci ekleyebilirsiniz.'),
      findsOneWidget,
    );
  });
}
