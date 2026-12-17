import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../data/models/user_role.dart';
import '../../../data/providers.dart';
import '../../../data/services/notification_dispatcher.dart';
import '../../assignments/domain/assignment_models.dart';
import '../../assignments/presentation/assignment_providers.dart';
import '../data/notification_prefs_repository.dart';
import '../domain/homework_notification_coordinator.dart';
import '../domain/notification_prefs.dart';

final notificationPrefsRepositoryProvider =
    Provider<NotificationPrefsRepository>((ref) {
  return NotificationPrefsRepository(ref.watch(sharedPreferencesProvider));
});

final notificationPrefsProvider =
    NotifierProvider<NotificationPrefsNotifier, NotificationPrefs>(
  NotificationPrefsNotifier.new,
);

class NotificationPrefsNotifier extends Notifier<NotificationPrefs> {
  @override
  NotificationPrefs build() {
    return ref.watch(notificationPrefsRepositoryProvider).load();
  }

  Future<void> update(NotificationPrefs next) async {
    state = next;
    await ref.read(notificationPrefsRepositoryProvider).save(next);
    await refreshHomeworkReminders(read: ref.read);
  }
}

final notificationDispatcherProvider = Provider<NotificationDispatcher>((ref) {
  return LocalNotificationDispatcher();
});

final homeworkNotificationCoordinatorProvider =
    Provider<HomeworkNotificationCoordinator>((ref) {
  return HomeworkNotificationCoordinator(
    ref.watch(notificationDispatcherProvider),
  );
});

/// Uygulama açılınca eklentiyi hazırla ve günlük hatırlatmayı hizala.
final notificationBootstrapProvider = Provider<void>((ref) {
  unawaited(_bootstrap(ref));
});

Future<void> _bootstrap(Ref ref) async {
  await ref.read(notificationDispatcherProvider).ensureInitialized();
  await refreshHomeworkReminders(read: ref.read);
}

Future<void> refreshHomeworkReminders({
  required T Function<T>(ProviderListenable<T> provider) read,
}) async {
  await read(homeworkNotificationCoordinatorProvider).syncDaily(
    open: read(studentOpenAssignmentsProvider),
    prefs: read(notificationPrefsProvider),
  );
}

Future<void> notifyHomeworkAssigned({
  required T Function<T>(ProviderListenable<T> provider) read,
  required HomeworkAssignment assignment,
}) async {
  await read(homeworkNotificationCoordinatorProvider).onAssigned(
    assignment,
    read(notificationPrefsProvider),
  );
  await refreshHomeworkReminders(read: read);
}

Future<void> notifyHomeworkDeleted({
  required T Function<T>(ProviderListenable<T> provider) read,
  required String assignmentId,
}) async {
  await read(homeworkNotificationCoordinatorProvider).onDeleted(assignmentId);
  await refreshHomeworkReminders(read: read);
}

/// Tamamlanan ödevler için öğretmene bildirim.
Future<void> notifyHomeworkCompleted({
  required T Function<T>(ProviderListenable<T> provider) read,
  required List<String> ids,
}) async {
  if (ids.isEmpty) return;
  // Bulut sürümünde "ödev tamamlandı" bildirimi öğretmenin telefonunda
  // çıkar (öğretmen durumu buluttan alınca); çocuğun/velinin cihazında değil.
  final role = read(appStateProvider).role;
  if (read(supabaseClientProvider) != null &&
      role != UserRole.teacher &&
      role != UserRole.admin) {
    return;
  }
  final all = read(assignmentRepositoryProvider).loadAll();
  for (final a in all) {
    if (!ids.contains(a.id)) continue;
    await read(homeworkNotificationCoordinatorProvider).onCompleted(
      a,
      read(notificationPrefsProvider),
    );
  }
}

/// Öğretmenin bekleyen ödevleri için günlük takip hatırlatması.
Future<void> refreshTeacherFollowUp({
  required T Function<T>(ProviderListenable<T> provider) read,
}) async {
  await read(homeworkNotificationCoordinatorProvider).syncTeacherFollowUp(
    teacherAssignments: read(teacherAssignmentsProvider),
    prefs: read(notificationPrefsProvider),
  );
}
