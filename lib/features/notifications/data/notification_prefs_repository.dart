import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/notification_prefs.dart';

class NotificationPrefsRepository {
  NotificationPrefsRepository(this._prefs);

  final SharedPreferences _prefs;
  static const _key = 'notification_prefs_v1';

  NotificationPrefs load() {
    final raw = _prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const NotificationPrefs();
    try {
      return NotificationPrefs.fromMap(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return const NotificationPrefs();
    }
  }

  Future<void> save(NotificationPrefs prefs) async {
    await _prefs.setString(_key, jsonEncode(prefs.toMap()));
  }
}
