import 'package:shared_preferences/shared_preferences.dart';

/// Veli paneli haftalık etkinlik hedefi (SharedPreferences).
abstract final class ParentWeeklyGoal {
  static const prefsKey = 'parent_weekly_activity_goal';
  static const defaultGoal = 10;
  static const options = <int>[7, 10, 14, 21];

  static int read(SharedPreferences prefs) {
    final raw = prefs.getInt(prefsKey);
    if (raw == null) return defaultGoal;
    if (!options.contains(raw)) return defaultGoal;
    return raw;
  }

  static Future<void> write(SharedPreferences prefs, int goal) async {
    final value = options.contains(goal) ? goal : defaultGoal;
    await prefs.setInt(prefsKey, value);
  }
}
