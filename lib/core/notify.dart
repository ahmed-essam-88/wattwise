import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';

/// Local notifications only — no paid push infrastructure.
class Notify {
  Notify._();
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    try {
      await _plugin.initialize(settings: const InitializationSettings(android: android));
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (e) {
      debugPrint('notify init failed: $e');
    }
  }

  static Future<void> show(int id, String title, String body) async {
    if (!_ready) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails('wattwise', 'WATTWISE',
          importance: Importance.defaultImportance),
    );
    await _plugin.show(id: id, title: title, body: body, notificationDetails: details);
  }

  /// Inexact repeating local notification (OS alarm, no network, free).
  static Future<void> periodic(int id, String title, String body) async {
    if (!_ready) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails('wattwise', 'WATTWISE',
          importance: Importance.defaultImportance),
    );
    await _plugin.periodicallyShow(
        id: id, title: title, body: body,
        repeatInterval: RepeatInterval.weekly,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle);
  }
}
