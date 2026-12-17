import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/child_profile.dart';
import '../models/family_linking.dart';
import '../models/user_role.dart';

/// Rol ve çocuk profili kalıcılığı — yerel SharedPreferences + Supabase senkronizasyonu.
class ProfileRepository {
  ProfileRepository(this._prefs, {this.userId, this.client});

  final SharedPreferences _prefs;
  final String? userId;
  final SupabaseClient? client;

  static const _roleKey = 'user_role';
  static const _profileKey = 'child_profile';

  String _k(String base) => userId == null ? base : '${base}_$userId';

  UserRole? loadRole() {
    final name = _prefs.getString(_k(_roleKey));
    return UserRole.parse(name);
  }

  Future<void> saveRole(UserRole role) =>
      _prefs.setString(_k(_roleKey), role.name);

  Future<void> clearRole() => _prefs.remove(_k(_roleKey));

  ChildProfile? loadProfile() {
    final json =
        _prefs.getString('${_k(_profileKey)}${FamilyLinking.childSuffix}');
    if (json == null) return null;
    return ChildProfile.fromJson(json);
  }

  Future<void> saveProfile(ChildProfile profile) async {
    await _prefs.setString(
      '${_k(_profileKey)}${FamilyLinking.childSuffix}',
      profile.toJson(),
    );
  }

  /// Supabase `profiles.role` — yeni cihazda rol geri yükleme.
  Future<UserRole?> fetchRemoteRole() async {
    final c = client;
    final uid = userId ?? c?.auth.currentUser?.id;
    if (c == null || uid == null) return null;
    try {
      final row = await c
          .from('profiles')
          .select('role')
          .eq('id', uid)
          .maybeSingle();
      return UserRole.parse(row?['role'] as String?);
    } catch (e) {
      debugPrint('ProfileRepository.fetchRemoteRole: $e');
      return null;
    }
  }

  /// Supabase üzerinden kayıtlı çocuk profilini çeker ve yerel önbelleği günceller.
  Future<ChildProfile?> fetchRemoteProfile() async {
    final c = client;
    final uid = userId ?? c?.auth.currentUser?.id;
    if (c == null || uid == null) return null;

    try {
      final row = await c
          .from('students')
          .select('name, preferences, accessibility')
          .eq('profile_id', uid)
          .eq('child_key', FamilyLinking.activeChildKey)
          .limit(1)
          .maybeSingle();

      if (row != null && row['name'] != null) {
        final prefs = Map<String, dynamic>.from(
          (row['preferences'] as Map?) ?? const {},
        );
        final access = Map<String, dynamic>.from(
          (row['accessibility'] as Map?) ?? const {},
        );

        final merged = <String, dynamic>{
          ...prefs,
          'name': row['name'] as String? ?? prefs['name'] ?? '',
          'highSensitivitySound': access['highSensitivitySound'] ??
              prefs['highSensitivitySound'] ??
              false,
          'highSensitivityVisual': access['highSensitivityVisual'] ??
              prefs['highSensitivityVisual'] ??
              false,
        };

        final profile = ChildProfile.fromMap(merged);
        await saveProfile(profile);
        return profile;
      }
    } catch (e) {
      debugPrint('ProfileRepository.fetchRemoteProfile: $e');
    }
    return null;
  }

  Future<void> clear() async {
    await _prefs.remove(_k(_roleKey));
    await _prefs.remove(_k(_profileKey));
  }
}

