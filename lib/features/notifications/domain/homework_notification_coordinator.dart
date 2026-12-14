import '../../../data/services/notification_dispatcher.dart';
import '../../assignments/domain/assignment_models.dart';
import 'notification_prefs.dart';

/// Ödev atanınca anlık uyarı; açık ödev varsa günlük hatırlatma.
class HomeworkNotificationCoordinator {
  HomeworkNotificationCoordinator(this._dispatcher);

  final NotificationDispatcher _dispatcher;

  static const dailyReminderId = 71001;
  static const _studentNewBase = 72000;
  static const _parentNewBase = 83000;

  static int homeworkNoticeId(String assignmentId, {required bool parent}) {
    final base = parent ? _parentNewBase : _studentNewBase;
    return base + (assignmentId.hashCode.abs() % 9000);
  }

  Future<void> onAssigned(
    HomeworkAssignment assignment,
    NotificationPrefs prefs,
  ) async {
    if (!prefs.enabled || !prefs.homeworkAlerts) return;
    final title = assignment.title.trim().isEmpty ? 'Ödev' : assignment.title;
    await _dispatcher.showNow(
      id: homeworkNoticeId(assignment.id, parent: false),
      title: 'Yeni ödevin var',
      body: '$title. Ana ekrandan Ödevler’e bakabilirsin.',
      payload: 'homework',
    );
    await _dispatcher.showNow(
      id: homeworkNoticeId(assignment.id, parent: true),
      title: 'Yeni ödev atandı',
      body:
          '$title. Çocuğunun tamamlamasını veli panelinden takip edebilirsin.',
      payload: 'homework',
    );
  }

  Future<void> onDeleted(String assignmentId) async {
    await _dispatcher.cancel(homeworkNoticeId(assignmentId, parent: false));
    await _dispatcher.cancel(homeworkNoticeId(assignmentId, parent: true));
  }

  Future<void> syncDaily({
    required List<HomeworkAssignment> open,
    required NotificationPrefs prefs,
  }) async {
    if (!prefs.enabled || !prefs.dailyReminder || open.isEmpty) {
      await _dispatcher.cancel(dailyReminderId);
      return;
    }
    final n = open.length;
    final first = open.first.title.trim().isEmpty ? 'Ödev' : open.first.title;
    await _dispatcher.scheduleDaily(
      id: dailyReminderId,
      hour: prefs.reminderHour,
      minute: prefs.reminderMinute,
      title: 'Bugünkü Ödevler',
      body: n == 1
          ? '$first hâlâ açık. Çocuğun ekranından devam edin.'
          : '$n açık ödev var. Yapılmadıysa çocuğun ekranından devam edin.',
      payload: 'homework',
    );
  }
}
