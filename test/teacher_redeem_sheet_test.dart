import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/models/student_profile.dart';
import 'package:luluna/data/providers.dart';
import 'package:luluna/features/family/data/student_invite_repository.dart';
import 'package:luluna/features/family/presentation/student_invite_ui.dart';

void main() {
  testWidgets(
    'öğretmen davet koduyla öğrenci bağlar; pencere kapanırken çökmez',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'local_invite_student_v1': jsonEncode({
          'id': 'kid-1',
          'name': 'Ayşe',
          'code': 'ABC234',
        }),
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            studentInviteRepositoryProvider.overrideWithValue(
              LocalStudentInviteRepository(prefs),
            ),
            teacherStudentsProvider.overrideWith(
              (ref) async => const <StudentProfile>[],
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Center(
                  child: ElevatedButton(
                    onPressed: () => showTeacherRedeemInviteSheet(
                      context: context,
                      ref: ref,
                    ),
                    child: const Text('Kod ile ekle'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Kod ile ekle'));
      await tester.pumpAndSettle();
      expect(find.text('Öğrenci bağla'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'abc234');
      await tester.tap(find.text('Bağla'));
      await tester.pumpAndSettle();

      expect(find.text('Öğrenci bağla'), findsNothing);
      expect(find.text('Ayşe sınıfınıza eklendi'), findsOneWidget);
      expect(tester.takeException(), isNull);

      final links = prefs.getString('local_teacher_links_v1') ?? '';
      expect(links, contains('kid-1'));
    },
  );

  testWidgets('yanlış kodda hata gösterir ve pencere açık kalır',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'local_invite_student_v1': jsonEncode({
        'id': 'kid-1',
        'name': 'Ayşe',
        'code': 'ABC234',
      }),
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          studentInviteRepositoryProvider.overrideWithValue(
            LocalStudentInviteRepository(prefs),
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Consumer(
              builder: (context, ref, _) => ElevatedButton(
                onPressed: () => showTeacherRedeemInviteSheet(
                  context: context,
                  ref: ref,
                ),
                child: const Text('Kod ile ekle'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Kod ile ekle'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ZZZZZZ');
    await tester.tap(find.text('Bağla'));
    await tester.pumpAndSettle();

    expect(find.text('Öğrenci bağla'), findsOneWidget);
    expect(find.textContaining('Kod geçersiz'), findsOneWidget);
  });
}
