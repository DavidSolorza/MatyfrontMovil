import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class LocalNotificationsService {
  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(const InitializationSettings(android: androidSettings));
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  Future<void> cancelAll() async => _plugin.cancelAll();

  NotificationDetails _buildDetails(String title, String body) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        'maty_reminders',
        'Recordatorios de Maty',
        channelDescription: 'Alarmas de medicamentos, citas y agenda diaria de Maty',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      ),
    );
  }

  Future<void> scheduleTestIn5Seconds() async {
    final target = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _scheduleWithFallback(
      9999,
      'Prueba de Recordatorio Maty',
      'Si ves esto con la pantalla bloqueada o en otra app, las notificaciones funcionan perfecto.',
      target,
      null,
    );
  }

  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    await _scheduleWithFallback(id, title, body, scheduled, DateTimeComponents.time);
  }

  Future<void> scheduleOneTime({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
  }) async {
    final target = tz.TZDateTime.from(scheduledAt, tz.local);
    if (target.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _scheduleWithFallback(id, title, body, target, null);
  }

  Future<void> _scheduleWithFallback(
    int id,
    String title,
    String body,
    tz.TZDateTime scheduled,
    DateTimeComponents? matchComponents,
  ) async {
    final details = _buildDetails(title, body);
    try {
      await _plugin.zonedSchedule(
        id, title, body, scheduled, details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
      );
    } on PlatformException {
      await _plugin.zonedSchedule(
        id, title, body, scheduled, details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
      );
    }
  }
}
