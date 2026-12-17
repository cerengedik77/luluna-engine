import '../../core/env.dart';

/// Yerel veli–çocuk kimlik eşlemesi (aynı cihaz).
/// Bulut (Supabase) açıkken yalnızca gerçek auth / eğitim UUID’leri kullanılır.
abstract final class FamilyLinking {
  static const demoChildId = 'demo-student-1';

  static bool get _localAliases => Env.isDemoMode;

  /// Velinin seçili çocuğu (boş: ilk çocuk). [activeChildProvider] ayarlar.
  /// Her çocuğun cihazda ve bulutta (students.child_key) ayrı kaydı vardır.
  static String activeChildKey = '';

  /// Seçili çocuğun anahtar eki ('' ya da '__c…'). İlk çocuğun eki boştur;
  /// böylece eski kayıtlar olduğu gibi okunur.
  static String get childSuffix =>
      activeChildKey.isEmpty ? '' : '__$activeChildKey';

  /// Öğrenci denemelerinin yazılacağı kanonik id.
  static String studentRecordId({
    required String authUserId,
    String? email,
  }) {
    if (authUserId.isEmpty) {
      return _localAliases ? '$demoChildId$childSuffix' : '';
    }
    return '$authUserId$childSuffix';
  }

  /// Öğrenci kaydı henüz okunmadığında seçili çocuğun yerel kimliği.
  static String childIdFor(String? authUserId, {String fallback = 'demo-student'}) {
    final uid = authUserId ?? '';
    if (uid.isEmpty) return fallback;
    return '$uid$childSuffix';
  }

  /// `uid__cKEY` biçimli kaydı (hesap kimliği, çocuk anahtarı) olarak ayırır.
  static ({String profileId, String childKey}) splitRecordId(String id) {
    final i = id.indexOf('__');
    if (i < 0) return (profileId: id, childKey: '');
    return (profileId: id.substring(0, i), childKey: id.substring(i + 2));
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
      // İlk çocuğun eski kayıtları velinin kimliğiyle; diğer çocuklar ekli.
      if (parentAuthId.isNotEmpty && activeChildKey.isEmpty) parentAuthId,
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
