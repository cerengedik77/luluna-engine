import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:luluna/data/models/user_role.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/data/repositories/auth_repository.dart';
import 'package:luluna/data/repositories/profile_repository.dart';
import 'package:luluna/features/account/presentation/profile_screen.dart';
import 'package:luluna/features/education/domain/activity_models.dart';
import 'package:luluna/features/education/presentation/activity_session_controller.dart';
import 'package:luluna/features/feedback/data/feedback_model.dart';
import 'package:luluna/features/feedback/data/feedback_repository.dart';
import 'package:luluna/features/feedback/presentation/feedback_sheet.dart';
import 'package:luluna/features/parent/presentation/parent_home_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Feedback Feature Tests', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    test('AppFeedback toMap ve fromMap doğru çalışır', () {
      final now = DateTime(2026, 9, 27, 20);
      final feedback = AppFeedback(
        id: 'fb-1',
        rating: 5,
        category: 'Genel',
        comment: 'Harika bir uygulama!',
        createdAt: now,
        userRole: 'parent',
        appVersion: '1.0.1',
      );

      final map = feedback.toMap();
      expect(map['id'], 'fb-1');
      expect(map['rating'], 5);
      expect(map['category'], 'Genel');
      expect(map['comment'], 'Harika bir uygulama!');
      expect(map['userRole'], 'parent');

      final fromMap = AppFeedback.fromMap(map);
      expect(fromMap.id, feedback.id);
      expect(fromMap.rating, 5);
      expect(fromMap.comment, feedback.comment);
      expect(fromMap.category, feedback.category);
    });

    test('FeedbackRepository saveFeedback ve getFeedbacks kaydeder', () async {
      final repo = FeedbackRepository(prefs);

      expect(repo.getFeedbacks(), isEmpty);

      final feedback = AppFeedback(
        id: 'fb-2',
        rating: 4,
        category: 'Genel',
        comment: 'Daha fazla Türkçe oyunu eklensin.',
        createdAt: DateTime.now(),
      );

      await repo.saveFeedback(feedback);

      final list = repo.getFeedbacks();
      expect(list.length, 1);
      expect(list.first.id, 'fb-2');
      expect(list.first.rating, 4);
      expect(list.first.category, 'Genel');
    });

    testWidgets('FeedbackBottomSheet render edilir ve 5 yıldız seçilip gönderilir',
        (tester) async {
      final repo = FeedbackRepository(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            feedbackRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FeedbackBottomSheet(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text("LuLuna'yı Değerlendir"), findsOneWidget);
      expect(find.text('Harika, Çok Sevdik!'), findsOneWidget);
      expect(find.text('Görüş veya Öneriniz (Opsiyonel)'), findsOneWidget);

      final submitBtn = find.byKey(const Key('submit_feedback_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Yüksek puan başarı görünümü kontrolü
      expect(find.text('Çok Teşekkür Ederiz!'), findsOneWidget);
      expect(find.byKey(const Key('rate_on_store_button')), findsOneWidget);
      expect(find.byKey(const Key('close_feedback_button')), findsOneWidget);

      final feedbacks = repo.getFeedbacks();
      expect(feedbacks.length, 1);
      expect(feedbacks.first.rating, 5);
    });

    testWidgets('Düşük puan verildiğinde destek görünümü görüntülenir',
        (tester) async {
      final repo = FeedbackRepository(prefs);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            feedbackRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: FeedbackBottomSheet(),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 1. yıldıza tıkla
      final star1 = find.byKey(const Key('star_1'));
      expect(star1, findsOneWidget);
      await tester.tap(star1);
      await tester.pumpAndSettle();

      expect(find.text('Geliştirilmesi Gereken Noktalar Var'), findsOneWidget);

      // Gönder butonuna tıkla
      final submitBtn = find.byKey(const Key('submit_feedback_button'));
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      // Düşük puan başarı görünümü kontrolü
      expect(find.text('Görüşünüz Alındı 💙'), findsOneWidget);
      expect(find.byKey(const Key('done_feedback_button')), findsOneWidget);

      final feedbacks = repo.getFeedbacks();
      expect(feedbacks.length, 1);
      expect(feedbacks.first.rating, 1);
    });

    testWidgets(
        'ProfileScreen Bizi Değerlendir satırını tek başlık olarak render eder',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = LocalAuthRepository(prefs);
      await auth.registerEmail(email: 'p@test.com', password: 'secret12');
      final session =
          await auth.signInEmail(email: 'p@test.com', password: 'secret12');
      await ProfileRepository(prefs, userId: session.userId)
          .saveRole(UserRole.parent);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: ProfileScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bizi Değerlendir'), findsOneWidget);
      // "Görüş Bildir" trailing metni kaldırıldı
      expect(find.text('Görüş Bildir'), findsNothing);
    });

    testWidgets('ParentHomeScreen Bize Katkıda Bulun kartı kaldırıldı',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = LocalAuthRepository(prefs);
      await auth.registerEmail(email: 'p2@test.com', password: 'secret12');
      final session =
          await auth.signInEmail(email: 'p2@test.com', password: 'secret12');
      await ProfileRepository(prefs, userId: session.userId)
          .saveRole(UserRole.parent);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const MaterialApp(home: ParentHomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Eski kart metinleri bulunmamalı
      expect(find.text('Bize Katkıda Bulun'), findsNothing);
    });

    testWidgets(
        'İlk veli açılışında açılmaz; çocuk dönüşü + 5 yeni etkinlikte açılır',
        (tester) async {
      tester.view.physicalSize = const Size(800, 2400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final auth = LocalAuthRepository(prefs);
      await auth.registerEmail(email: 'p3@test.com', password: 'secret12');
      final session =
          await auth.signInEmail(email: 'p3@test.com', password: 'secret12');
      await ProfileRepository(prefs, userId: session.userId)
          .saveRole(UserRole.parent);

      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      final attemptRepo = container.read(activityAttemptRepositoryProvider);
      for (var i = 1; i <= 5; i++) {
        await attemptRepo.append(
          ActivityAttempt(
            id: 'attempt-old-$i',
            studentId: session.userId,
            skill: 'math',
            category: 'sayilar',
            difficulty: 'easy',
            questionId: 'q-old-$i',
            correct: true,
            givenAnswer: '1',
            attemptedAt: DateTime.now(),
          ),
        );
      }

      // İlk veli paneli — sheet yok
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: ParentHomeScreen()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text("LuLuna'yı Değerlendir"), findsNothing);
      expect(prefs.getInt('auto_feedback_attempt_baseline'), 5);

      // 5 yeni etkinlik (çocuk oturumu)
      for (var i = 1; i <= 5; i++) {
        await attemptRepo.append(
          ActivityAttempt(
            id: 'attempt-new-$i',
            studentId: session.userId,
            skill: 'math',
            category: 'sayilar',
            difficulty: 'easy',
            questionId: 'q-new-$i',
            correct: true,
            givenAnswer: '1',
            attemptedAt: DateTime.now(),
          ),
        );
      }

      // Çocuk dönüşü olmadan veli paneli — hâlâ açılmaz
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: ParentHomeScreen(key: UniqueKey())),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text("LuLuna'yı Değerlendir"), findsNothing);

      // requestParentMode sonrası bayrak — çocuk → veli dönüşü
      await prefs.setBool(
        ParentHomeScreen.pendingAutoFeedbackAfterChildKey,
        true,
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(home: ParentHomeScreen(key: UniqueKey())),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text("LuLuna'yı Değerlendir"), findsOneWidget);
      expect(prefs.getBool('has_prompted_auto_feedback'), isTrue);

      container.dispose();
    });
  });
}
