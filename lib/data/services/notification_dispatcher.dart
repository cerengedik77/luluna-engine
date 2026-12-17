import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Cihaz bildirimi (yerel). Testlerde [RecordingNotificationDispatcher] kullanılır.
abstract class NotificationDispatcher {
  Future<void> ensureInitialized();

  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String? payload,
  });

  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    String? payload,
  });

  /// Belirli bir tarihte bir kez gösterilir (geçmişteyse gösterilmez).
  Future<void> scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    String? payload,
  });

  Future<void> cancel(int id);
}

class NoopNotificationDispatcher implements NotificationDispatcher {
  const NoopNotificationDispatcher();

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {}

  @override
  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    String? payload,
  }) async {}

  @override
  Future<void> scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    String? payload,
  }) async {}

  @override
  Future<void> cancel(int id) async {}
}

/// Birim testlerde gönderilen bildirimleri kaydeder.
class RecordingNotificationDispatcher implements NotificationDispatcher {
  final shown = <({int id, String title, String body, String? payload})>[];
  final scheduled = <({int id, int hour, int minute, String title, String body})>[];
  final cancelled = <int>[];

  @override
  Future<void> ensureInitialized() async {}

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    shown.add((id: id, title: title, body: body, payload: payload));
  }

  @override
  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    String? payload,
  }) async {
    scheduled.add((
      id: id,
      hour: hour,
      minute: minute,
      title: title,
      body: body,
    ));
  }

  final scheduledAt = <({int id, DateTime when, String title})>[];

  @override
  Future<void> scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    String? payload,
  }) async {
    scheduledAt.add((id: id, when: when, title: title));
  }

  @override
  Future<void> cancel(int id) async {
    cancelled.add(id);
    shown.removeWhere((e) => e.id == id);
    scheduled.removeWhere((e) => e.id == id);
  }
}

/// Android / iOS yerel bildirim. Plugin yoksa veya hata olursa sessizce no-op.
class LocalNotificationDispatcher implements NotificationDispatcher {
  LocalNotificationDispatcher({this.onTap});

  void Function(String? payload)? onTap;

  final _plugin = FlutterLocalNotificationsPlugin();
  var _ready = false;
  var _tzReady = false;

  static const _channel = AndroidNotificationDetails(
    'luluna_homework',
    'Ödevler',
    channelDescription: 'Yeni ödev ve günlük hatırlatmalar',
    importance: Importance.high,
    priority: Priority.high,
  );

  static const _details = NotificationDetails(
    android: _channel,
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  void _ensureTimeZone() {
    if (_tzReady) return;
    tzdata.initializeTimeZones();
    try {
      tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
    } catch (_) {
      tz.setLocalLocation(tz.UTC);
    }
    _tzReady = true;
  }

  @override
  Future<void> ensureInitialized() async {
    if (_ready) return;
    // Widget testlerinde eklenti yok; sessizce no-op.
    final binding = WidgetsBinding.instance.runtimeType.toString();
    if (binding.contains('Test')) return;
    try {
      _ensureTimeZone();
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwin = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      await _plugin.initialize(
        settings: const InitializationSettings(android: android, iOS: darwin),
        onDidReceiveNotificationResponse: (response) {
          onTap?.call(response.payload);
        },
      );
      _ready = true;
    } catch (e) {
      debugPrint('LocalNotificationDispatcher.init: $e');
      _ready = false;
    }
  }

  @override
  Future<void> showNow({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    await ensureInitialized();
    if (!_ready) return;
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: _details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('LocalNotificationDispatcher.show: $e');
    }
  }

  @override
  Future<void> scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    String? payload,
  }) async {
    await ensureInitialized();
    if (!_ready) return;
    _ensureTimeZone();
    try {
      final now = tz.TZDateTime.now(tz.local);
      var when = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );
      if (!when.isAfter(now)) {
        when = when.add(const Duration(days: 1));
      }
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (e) {
      debugPrint('LocalNotificationDispatcher.schedule: $e');
    }
  }

  @override
  Future<void> scheduleAt({
    required int id,
    required DateTime when,
    required String title,
    required String body,
    String? payload,
  }) async {
    await ensureInitialized();
    if (!_ready) return;
    _ensureTimeZone();
    try {
      final at = tz.TZDateTime.from(when, tz.local);
      if (!at.isAfter(tz.TZDateTime.now(tz.local))) return;
      await _plugin.zonedSchedule(
        id: id,
        scheduledDate: at,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: title,
        body: body,
        payload: payload,
      );
    } catch (e) {
      debugPrint('LocalNotificationDispatcher.scheduleAt: $e');
    }
  }

  @override
  Future<void> cancel(int id) async {
    if (!_ready) return;
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('LocalNotificationDispatcher.cancel: $e');
    }
  }
}
