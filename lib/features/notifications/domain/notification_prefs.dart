/// Cihazdaki ödev / hatırlatma tercihleri.
class NotificationPrefs {
  const NotificationPrefs({
    this.enabled = true,
    this.homeworkAlerts = true,
    this.dailyReminder = true,
    this.reminderHour = 17,
    this.reminderMinute = 0,
  });

  final bool enabled;
  final bool homeworkAlerts;
  final bool dailyReminder;
  final int reminderHour;
  final int reminderMinute;

  String get reminderClock {
    final h = reminderHour.toString().padLeft(2, '0');
    final m = reminderMinute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  NotificationPrefs copyWith({
    bool? enabled,
    bool? homeworkAlerts,
    bool? dailyReminder,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return NotificationPrefs(
      enabled: enabled ?? this.enabled,
      homeworkAlerts: homeworkAlerts ?? this.homeworkAlerts,
      dailyReminder: dailyReminder ?? this.dailyReminder,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }

  Map<String, dynamic> toMap() => {
        'enabled': enabled,
        'homeworkAlerts': homeworkAlerts,
        'dailyReminder': dailyReminder,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
      };

  factory NotificationPrefs.fromMap(Map<String, dynamic> map) {
    return NotificationPrefs(
      enabled: map['enabled'] as bool? ?? true,
      homeworkAlerts: map['homeworkAlerts'] as bool? ?? true,
      dailyReminder: map['dailyReminder'] as bool? ?? true,
      reminderHour: map['reminderHour'] as int? ?? 17,
      reminderMinute: map['reminderMinute'] as int? ?? 0,
    );
  }
}
