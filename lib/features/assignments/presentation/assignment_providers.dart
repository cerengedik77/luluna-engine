import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../../data/providers.dart';
import '../../analytics/presentation/analytics_refresh.dart';
import '../../notifications/presentation/notification_providers.dart';
import '../data/assignment_cloud_sync.dart';
import '../data/assignment_repository.dart';
import '../domain/assignment_models.dart';
import '../../../data/models/family_linking.dart';

final assignmentRepositoryProvider = Provider<AssignmentRepository>((ref) {
  return AssignmentRepository(ref.watch(sharedPreferencesProvider));
});

final assignmentCloudSyncProvider = Provider<AssignmentCloudSync>((ref) {
  final client = ref.watch(supabaseClientProvider);
  if (client == null) return const NoopAssignmentCloudSync();
  return SupabaseAssignmentCloudSync(client);
});

final assignmentRefreshProvider =
    NotifierProvider<AssignmentRefreshNotifier, int>(
  AssignmentRefreshNotifier.new,
);

class AssignmentRefreshNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void bump() => state++;
}

final teacherAssignmentsProvider = Provider<List<HomeworkAssignment>>((ref) {
  ref.watch(assignmentRefreshProvider);
  final uid = ref.watch(authStateProvider)?.userId ?? 'demo-teacher-1';
  return ref.watch(assignmentRepositoryProvider).forTeacher(uid);
});

final studentAssignmentsProvider = Provider<List<HomeworkAssignment>>((ref) {
  ref.watch(assignmentRefreshProvider);
  final authId = FamilyLinking.childIdFor(ref.watch(authStateProvider)?.userId, fallback: '');
  final profileId =
      ref.watch(currentStudentProfileProvider).asData?.value?.id ?? authId;
  return ref.watch(assignmentRepositoryProvider).forStudent(profileId);
});

final studentOpenAssignmentsProvider = Provider<List<HomeworkAssignment>>((ref) {
  ref.watch(assignmentRefreshProvider);
  final authId = FamilyLinking.childIdFor(ref.watch(authStateProvider)?.userId, fallback: '');
  final profileId =
      ref.watch(currentStudentProfileProvider).asData?.value?.id ?? authId;
  return ref.watch(assignmentRepositoryProvider).openForStudent(profileId);
});

typedef ProviderReader = T Function<T>(ProviderListenable<T> provider);

/// Seçili çocuğun bu cihazdaki bütün kimlikleri: veli oturumuna bağlı yerel
/// kimlik, buluttaki öğrenci kaydı (öğretmenin gördüğü) ve hesap kimliği.
Set<String> childIdentityIds(ProviderReader read) {
  final authId = read(authStateProvider)?.userId ?? '';
  final profileId = read(currentStudentProfileProvider).asData?.value?.id ?? '';
  return {
    FamilyLinking.childIdFor(authId, fallback: ''),
    profileId,
    if (FamilyLinking.activeChildKey.isEmpty) authId,
  }..removeWhere((e) => e.isEmpty);
}

/// Tamamlanan ödevlerin durumunu buluta yazar (öğretmen kendi cihazında
/// görsün diye). Yalnızca bulut kimliği (uuid) olan öğrenciler gider.
Future<void> pushHomeworkCompletion(
  ProviderReader read,
  List<String> assignmentIds,
) async {
  if (assignmentIds.isEmpty) return;
  final all = read(assignmentRepositoryProvider).loadAll();
  final sync = read(assignmentCloudSyncProvider);
  for (final a in all) {
    if (!assignmentIds.contains(a.id)) continue;
    await sync.markCompleted(
      a.id,
      a.studentIds.where(a.completedStudentIds.contains),
    );
  }
}

/// Buluttaki ödevleri ve tamamlanma durumlarını cihaza alır.
Future<bool> pullHomeworkFromCloud(ProviderReader read) async {
  final sync = read(assignmentCloudSyncProvider);
  final repo = read(assignmentRepositoryProvider);
  final remote = await sync.pull();
  final changed = await repo.mergeRemote(remote);
  // Çevrimdışıyken bitirilmiş ödevlerin durumunu şimdi gönder.
  final local = {for (final a in repo.loadAll()) a.id: a};
  for (final r in remote) {
    final l = local[r.id];
    if (l == null) continue;
    final missing = [
      for (final sid in r.studentIds)
        if (l.completedStudentIds.contains(sid) &&
            !r.completedStudentIds.contains(sid))
          sid,
    ];
    if (missing.isNotEmpty) await sync.markCompleted(r.id, missing);
  }
  if (changed) read(assignmentRefreshProvider.notifier).bump();
  return changed;
}

/// Öğretmen ekranları açılınca: bağlı öğrencilerin denemeleri ve ödev
/// durumları buluttan gelir (veli ve öğretmen farklı cihaz/ağda olabilir).
final teacherCloudRefreshProvider = FutureProvider.autoDispose<void>((ref) async {
  if (ref.read(supabaseClientProvider) == null) return;
  final repo = ref.read(assignmentRepositoryProvider);
  final before = {
    for (final a in repo.loadAll()) a.id: a.completedStudentIds.length,
  };
  await pullHomeworkFromCloud(ref.read);
  // Çocuğun başka cihazda bitirdiği ödevler için öğretmene bildirim.
  final newlyDone = [
    for (final a in repo.loadAll())
      if (before.containsKey(a.id) &&
          a.completedStudentIds.length > before[a.id]!)
        a.id,
  ];
  if (newlyDone.isNotEmpty) {
    await notifyHomeworkCompleted(read: ref.read, ids: newlyDone);
  }
  await ref.read(appStateProvider.notifier).hydrateProgressFromCloud();
  ref.read(analyticsRefreshProvider.notifier).bump();
});

/// Çocuk ekranları açılınca buluttaki ödevleri bir kez çeker.
final homeworkCloudPullProvider = FutureProvider.autoDispose<bool>(
  (ref) => pullHomeworkFromCloud(ref.read),
);
