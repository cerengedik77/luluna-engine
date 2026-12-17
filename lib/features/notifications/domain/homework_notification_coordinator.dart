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

  /// Veliye günlük çalışma hatırlatması. Açık ödev varsa onu da söyler.
  Future<void> syncDaily({
    required List<HomeworkAssignment> open,
    required NotificationPrefs prefs,
  }) async {
    if (!prefs.enabled || !prefs.dailyReminder) {
      await _dispatcher.cancel(dailyReminderId);
      return;
    }
    final n = open.length;
    final first = n == 0
        ? ''
        : (open.first.title.trim().isEmpty ? 'Ödev' : open.first.title);
    await _dispatcher.scheduleDaily(
      id: dailyReminderId,
      hour: prefs.reminderHour,
      minute: prefs.reminderMinute,
      title: n == 0 ? 'LuLuna zamanı' : 'Bugünkü Ödevler',
      body: switch (n) {
        0 => 'Bugün çocuğunuzla birlikte 10 dakika oynayın. Kısa ve '
            'düzenli çalışma en iyisidir.',
        1 => '$first hâlâ açık. Bugün 10 dakika birlikte yapın.',
        _ => '$n açık ödev var. Bugün 10 dakika birlikte yapın.',
      },
      payload: 'homework',
    );
  }

  static const teacherFollowUpId = 71003;
  static const _completedBase = 74000;
  static const ramRenewalBase = 75000;

  /// Ödev tamamlanınca öğretmene haber.
  Future<void> onCompleted(
    HomeworkAssignment assignment,
    NotificationPrefs prefs,
  ) async {
    if (!prefs.enabled || !prefs.homeworkAlerts) return;
    final title = assignment.title.trim().isEmpty ? 'Ödev' : assignment.title;
    await _dispatcher.showNow(
      id: _completedBase + (assignment.id.hashCode.abs() % 900),
      title: 'Ödev tamamlandı',
      body: '$title tamamlandı. Sonuçları öğretmen panelinden görebilirsiniz.',
      payload: 'teacher_homework',
    );
  }

  /// Öğretmene ödev takibi: 2 günden uzun süredir yapılmamış ödevler için
  /// her gün hatırlatma; yoksa iptal.
  Future<void> syncTeacherFollowUp({
    required List<HomeworkAssignment> teacherAssignments,
    required NotificationPrefs prefs,
    DateTime? now,
  }) async {
    final t = now ?? DateTime.now();
    final waiting = [
      for (final a in teacherAssignments)
        if (a.completedStudentIds.length < a.studentIds.length &&
            t.difference(a.createdAt) > const Duration(days: 2))
          a,
    ];
    if (!prefs.enabled || waiting.isEmpty) {
      await _dispatcher.cancel(teacherFollowUpId);
      return;
    }
    await _dispatcher.scheduleDaily(
      id: teacherFollowUpId,
      hour: 9,
      minute: 0,
      title: 'Ödev takibi',
      body: waiting.length == 1
          ? '"${waiting.first.title}" 2 günden uzun süredir bekliyor.'
          : '${waiting.length} ödev 2 günden uzun süredir bekliyor.',
      payload: 'teacher_homework',
    );
  }

  /// RAM raporu bitişinden 15 gün önce (yeniden inceleme formu süresi).
  Future<void> scheduleRamRenewal({
    required String studentId,
    required String studentName,
    required DateTime reportEnd,
  }) async {
    final id = ramRenewalBase + (studentId.hashCode.abs() % 900);
    await _dispatcher.cancel(id);
    await _dispatcher.scheduleAt(
      id: id,
      when: DateTime(reportEnd.year, reportEnd.month, reportEnd.day - 15, 10),
      title: 'RAM raporu yenileme: $studentName',
      body: 'Destek eğitim raporunun bitmesine 15 gün kaldı. Yeniden '
          'inceleme formunu RAM\'a gönderin; LuLuna\'daki Performans '
          'Özeti\'ni ekleyebilirsiniz.',
      payload: 'ram_renewal',
    );
  }
}
