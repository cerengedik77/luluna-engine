import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/app/app.dart';
import 'package:luluna/app/widgets/education_ui.dart';
import 'package:luluna/data/models/auth_session.dart';
import 'package:luluna/data/models/user_role.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/data/repositories/auth_repository.dart';
import 'package:luluna/data/repositories/profile_repository.dart';
import 'package:luluna/features/account/presentation/profile_screen.dart';
import 'package:luluna/features/onboarding/welcome_intro_screen.dart';
import 'package:luluna/features/student/presentation/student_home_screen.dart';
import 'package:luluna/features/student/presentation/student_learn_screen.dart';
import 'package:luluna/features/teacher/presentation/teacher_dashboard_screen.dart';
import 'package:luluna/features/teacher/presentation/teacher_student_detail_screen.dart';
import 'package:luluna/data/repositories/education_demo_repository.dart';

const _kvkk = KvkkConsent(
  privacyNotice: true,
  dataProcessing: true,
  healthData: true,
  micCamera: true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<SharedPreferences> readyPrefs({
    required UserRole role,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = LocalAuthRepository(prefs);
    await auth.registerEmail(email: 'u@test.com', password: 'secret12');
    final session =
        await auth.signInEmail(email: 'u@test.com', password: 'secret12');
    await auth.updateKvkk(_kvkk);
    await prefs.setBool('permissions_intro_seen_${session.userId}', true);
    await ProfileRepository(prefs, userId: session.userId).saveRole(role);
    return prefs;
  }

  testWidgets('öğrenci ana: ödev fotoğraf öğrenme', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await readyPrefs(role: UserRole.student);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: StudentHomeScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Etkinlikler'), findsOneWidget);
    expect(find.text('Öğrenme'), findsOneWidget);
    expect(find.text('Ödevler'), findsOneWidget);
    expect(find.text('Ödevlerim'), findsOneWidget);
    expect(find.byTooltip('Profil'), findsOneWidget);
    expect(find.byTooltip('Çıkış'), findsNothing);
  });

  testWidgets('öğrenme sayfası kare ızgara', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await readyPrefs(role: UserRole.student);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: StudentLearnScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Matematik'), findsOneWidget);
    expect(find.text('Yapboz'), findsOneWidget);
    expect(find.text('Kavram Etkinlikleri'), findsOneWidget);
    expect(find.byType(EducationSquareTile), findsWidgets);
  });

  testWidgets('öğretmen paneli öğrenci listesi', (tester) async {
    final prefs = await readyPrefs(role: UserRole.teacher);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: TeacherDashboardScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Öğretmen Paneli'), findsOneWidget);
    expect(find.text('Öğrencilerim'), findsOneWidget);
    expect(find.text('Henüz Öğrenci Yok'), findsOneWidget);
    expect(find.text('Ayşe'), findsNothing);
    expect(find.text('Mehmet'), findsNothing);
    expect(find.byTooltip('Profil'), findsOneWidget);
    expect(find.byTooltip('Çıkış'), findsNothing);
  });

  testWidgets('öğrenci detay beceri chip', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await readyPrefs(role: UserRole.teacher);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          teacherStudentsProvider.overrideWith(
            (ref) async => [InMemoryEducationDemoRepository.demoStudent],
          ),
        ],
        child: const MaterialApp(
          home: TeacherStudentDetailScreen(studentId: 'demo-student-1'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Beceri Seviyeleri'), findsOneWidget);
    expect(find.text('Performans'), findsOneWidget);
    expect(find.text('Ayşe'), findsOneWidget);
    expect(find.byType(SkillTierChip), findsWidgets);
    expect(find.byType(ChoiceChip), findsWidgets);
  });

  testWidgets('giriş ekranı marka metni', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          welcomeGateProvider.overrideWith(
            () => WelcomeGateNotifier(startPassed: true),
          ),
        ],
        child: const LulunaApp(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Veli Girişi'), findsOneWidget);
    expect(find.text('Öğretmen Girişi'), findsOneWidget);
    expect(find.text('LuLuna'), findsWidgets);
  });

  testWidgets('profil: bilgiler erişilebilirlik hesap ve çıkış', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final prefs = await readyPrefs(role: UserRole.student);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: ProfileScreen()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Profil'), findsOneWidget);
    expect(find.text('Erişilebilirlik'), findsOneWidget);
    expect(find.text('Bildirimler'), findsOneWidget);
    expect(find.text('İzinler'), findsOneWidget);
    expect(find.text('Hesap ve Veri'), findsOneWidget);
    expect(find.text('İletişim'), findsOneWidget);
    expect(find.text('Çıkış Yap'), findsOneWidget);
    expect(find.text('Sesli Yönergeler'), findsNothing);

    await tester.tap(find.text('Erişilebilirlik'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Sesli Yönergeler'), findsOneWidget);

    await tester.tap(find.text('Hesap ve Veri'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Veriyi Dışa Aktar'), findsOneWidget);
    expect(find.text('Hesabı Sil'), findsOneWidget);
  });
}
