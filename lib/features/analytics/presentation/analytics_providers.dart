import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/family_linking.dart';
import '../../../data/providers.dart';
import '../../education/presentation/activity_session_controller.dart';
import '../domain/analytics_models.dart';
import '../domain/analytics_service.dart';
import '../domain/report_export_service.dart';
import 'analytics_refresh.dart';
import '../../placement/domain/placement.dart';

export 'analytics_refresh.dart';

enum ReportDatePreset { days7, days30, days90, all }

final reportDatePresetProvider =
    NotifierProvider<ReportDatePresetNotifier, ReportDatePreset>(
  ReportDatePresetNotifier.new,
);

class ReportDatePresetNotifier extends Notifier<ReportDatePreset> {
  @override
  ReportDatePreset build() => ReportDatePreset.days30;

  void set(ReportDatePreset value) => state = value;
}

({DateTime? from, DateTime? to}) dateRangeForPreset(ReportDatePreset preset) {
  final now = DateTime.now();
  final end = DateTime(now.year, now.month, now.day);
  return switch (preset) {
    ReportDatePreset.days7 => (
        from: end.subtract(const Duration(days: 6)),
        to: end,
      ),
    ReportDatePreset.days30 => (
        from: end.subtract(const Duration(days: 29)),
        to: end,
      ),
    ReportDatePreset.days90 => (
        from: end.subtract(const Duration(days: 89)),
        to: end,
      ),
    ReportDatePreset.all => (from: null, to: null),
  };
}

final analyticsServiceProvider = Provider<AnalyticsService>(
  (ref) => const AnalyticsService(),
);

final reportExportServiceProvider = Provider<ReportExportService>(
  (ref) => TextReportExportService(),
);

final studentAnalyticsProvider =
    Provider.family<StudentAnalytics, String>((ref, studentId) {
  // Giriş değerlendirmesi ve aile gözlemi pratik değildir; hata ve başarı
  // raporlarına girmez.
  final attempts = [
    for (final a in ref.watch(activityAttemptRepositoryProvider).loadAll())
      if (!isPlacementAttempt(a)) a,
  ];
  final sessions = ref.watch(activitySessionRepositoryProvider).loadAll();
  final range = dateRangeForPreset(ref.watch(reportDatePresetProvider));
  ref.watch(analyticsRefreshProvider);
  final auth = ref.watch(authStateProvider);
  final educationId =
      ref.watch(currentStudentProfileProvider).asData?.value?.id;
  Set<String>? alsoMatch;
  if (auth != null) {
    final familyIds = FamilyLinking.parentWatchIds(
      parentAuthId: auth.userId,
      parentEmail: auth.email,
      educationStudentId: educationId,
    );
    if (familyIds.contains(studentId)) {
      alsoMatch = familyIds;
    }
  }
  return ref.watch(analyticsServiceProvider).build(
        studentId: studentId,
        attempts: attempts,
        sessions: sessions,
        from: range.from,
        to: range.to,
        alsoMatchStudentIds: alsoMatch,
      );
});

final teacherAnalyticsOverviewProvider =
    Provider<List<({String id, String name, StudentAnalytics analytics})>>(
  (ref) {
    ref.watch(analyticsRefreshProvider);
    final students =
        ref.watch(teacherStudentsProvider).asData?.value ?? const [];
    final attempts = ref.watch(activityAttemptRepositoryProvider).loadAll();
    final sessions = ref.watch(activitySessionRepositoryProvider).loadAll();
    final range = dateRangeForPreset(ref.watch(reportDatePresetProvider));
    final service = ref.watch(analyticsServiceProvider);
    return [
      for (final s in students)
        (
          id: s.id,
          name: s.name,
          analytics: service.build(
            studentId: s.id,
            attempts: attempts,
            sessions: sessions,
            from: range.from,
            to: range.to,
          ),
        ),
    ];
  },
);

/// Veli paneli — bağlı çocuğun performans özeti (öğretmen raporlarıyla aynı motor).
final parentAnalyticsOverviewProvider =
    Provider<List<({String id, String name, StudentAnalytics analytics})>>(
  (ref) {
    ref.watch(analyticsRefreshProvider);
    final auth = ref.watch(authStateProvider);
    if (auth == null) return const [];
    final app = ref.watch(appStateProvider);
    final educationId =
        ref.watch(currentStudentProfileProvider).asData?.value?.id;
    final watchIds = FamilyLinking.parentWatchIds(
      parentAuthId: auth.userId,
      parentEmail: auth.email,
      educationStudentId: educationId,
    );
    final studentId = (educationId != null && educationId.isNotEmpty)
        ? educationId
        : FamilyLinking.studentRecordId(
            authUserId: auth.userId,
            email: auth.email,
          );
    final rawName = app.profile?.name.trim();
    final name =
        (rawName != null && rawName.isNotEmpty) ? rawName : 'Çocuğum';
    final attempts = ref.watch(activityAttemptRepositoryProvider).loadAll();
    final sessions = ref.watch(activitySessionRepositoryProvider).loadAll();
    final range = dateRangeForPreset(ref.watch(reportDatePresetProvider));
    final service = ref.watch(analyticsServiceProvider);
    return [
      (
        id: studentId,
        name: name,
        analytics: service.build(
          studentId: studentId,
          attempts: attempts,
          sessions: sessions,
          from: range.from,
          to: range.to,
          alsoMatchStudentIds: watchIds,
        ),
      ),
    ];
  },
);
