import '../../core/env.dart';

/// Yerel veli–çocuk kimlik eşlemesi (aynı cihaz).
/// Bulut (Supabase) açıkken yalnızca gerçek auth / eğitim UUID’leri kullanılır.
abstract final class FamilyLinking {
  static const demoChildId = 'demo-student-1';

  static bool get _localAliases => Env.isDemoMode;

  /// Öğrenci denemelerinin yazılacağı kanonik id.
  static String studentRecordId({
    required String authUserId,
    String? email,
  }) {
    if (!_localAliases) return authUserId;
    if (authUserId.isEmpty) return demoChildId;
    return authUserId;
  }

  /// Bu öğrenci kaydına ait olabilecek deneme id’leri.
  static Set<String> aliasesForStudent(String profileId) {
    return <String>{profileId}..removeWhere((e) => e.isEmpty);
  }

  /// Veli panelinin izleyeceği tüm öğrenci id’leri.
  static Set<String> parentWatchIds({
    required String parentAuthId,
    String? parentEmail,
    String? educationStudentId,
  }) {
    final ids = <String>{
      if (parentAuthId.isNotEmpty) parentAuthId,
      studentRecordId(authUserId: parentAuthId, email: parentEmail),
      if (educationStudentId != null && educationStudentId.isNotEmpty)
        educationStudentId,
    };
    return ids..removeWhere((e) => e.isEmpty);
  }

  /// Veli, çocuğun (veya kendi oturumunun) denemelerini görür.
  static bool parentWatches({
    required String attemptStudentId,
    required String parentAuthId,
    String? parentEmail,
    String? educationStudentId,
  }) {
    if (attemptStudentId.isEmpty) return false;
    return parentWatchIds(
      parentAuthId: parentAuthId,
      parentEmail: parentEmail,
      educationStudentId: educationStudentId,
    ).contains(attemptStudentId);
  }
}
