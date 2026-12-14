import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:luluna/data/models/skill_level.dart';
import 'package:luluna/data/services/notification_dispatcher.dart';
import 'package:luluna/features/assignments/domain/assignment_models.dart';
import 'package:luluna/features/notifications/data/notification_prefs_repository.dart';
import 'package:luluna/features/notifications/domain/homework_notification_coordinator.dart';
import 'package:luluna/features/notifications/domain/notification_prefs.dart';

HomeworkAssignment _hw({
  String id = 'hw1',
  String title = 'Toplama – Orta',
  List<String> completed = const [],
}) {
  return HomeworkAssignment(
    id: id,
    teacherId: 't1',
    title: title,
    skill: SkillArea.mathematics,
    category: 'addition',
    difficulty: SkillTier.medium,
    questionCount: 10,
    studentIds: const ['demo-student-1'],
    createdAt: DateTime(2026, 9, 21),
    completedStudentIds: completed,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('HomeworkNotificationCoordinator', () {
    test('atamada öğrenci ve veli uyarısı gider', () async {
      final bus = RecordingNotificationDispatcher();
      final coord = HomeworkNotificationCoordinator(bus);
      await coord.onAssigned(_hw(), const NotificationPrefs());

      expect(bus.shown.length, 2);
      expect(bus.shown.map((e) => e.title), [
        'Yeni ödevin var',
        'Yeni ödev atandı',
      ]);
      expect(bus.shown.first.body, contains('Toplama'));
    });

    test('tercih kapalıysa anlık uyarı yok', () async {
      final bus = RecordingNotificationDispatcher();
      final coord = HomeworkNotificationCoordinator(bus);
      await coord.onAssigned(
        _hw(),
        const NotificationPrefs(homeworkAlerts: false),
      );
      expect(bus.shown, isEmpty);
    });

    test('açık ödev varken günlük hatırlatma planlanır', () async {
      final bus = RecordingNotificationDispatcher();
      final coord = HomeworkNotificationCoordinator(bus);
      await coord.syncDaily(
        open: [_hw()],
        prefs: const NotificationPrefs(reminderHour: 18, reminderMinute: 30),
      );
      expect(bus.scheduled, hasLength(1));
      expect(bus.scheduled.single.hour, 18);
      expect(bus.scheduled.single.minute, 30);
      expect(bus.scheduled.single.body, contains('hâlâ açık'));
    });

    test('ödev tamamlanınca günlük hatırlatma iptal', () async {
      final bus = RecordingNotificationDispatcher();
      final coord = HomeworkNotificationCoordinator(bus);
      await coord.syncDaily(
        open: [_hw()],
        prefs: const NotificationPrefs(),
      );
      expect(bus.scheduled, isNotEmpty);
      await coord.syncDaily(
        open: const [],
        prefs: const NotificationPrefs(),
      );
      expect(bus.cancelled, contains(HomeworkNotificationCoordinator.dailyReminderId));
      expect(bus.scheduled, isEmpty);
    });
  });

  group('NotificationPrefsRepository', () {
    test('kaydet ve oku', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = NotificationPrefsRepository(prefs);
      await repo.save(
        const NotificationPrefs(
          dailyReminder: false,
          reminderHour: 9,
          reminderMinute: 15,
        ),
      );
      final loaded = repo.load();
      expect(loaded.dailyReminder, isFalse);
      expect(loaded.reminderClock, '09:15');
    });
  });
}
