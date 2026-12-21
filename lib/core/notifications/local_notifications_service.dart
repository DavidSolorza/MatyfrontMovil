import 'dart:typed_data';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'notification_action_handler.dart';

class LocalNotificationsService {
  LocalNotificationsService._();
  static final LocalNotificationsService instance = LocalNotificationsService._();
  factory LocalNotificationsService() => instance;

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    _configureLocalTimezone();
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings),
      onDidReceiveNotificationResponse: handleNotificationAction,
      onDidReceiveBackgroundNotificationResponse: onNotificationActionBackground,
    );
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
    final launch = await _plugin.getNotificationAppLaunchDetails();
    final payload = launch?.notificationResponse?.payload;
    if ((launch?.didNotificationLaunchApp ?? false) && payload != null) {
      Future.delayed(const Duration(milliseconds: 500), () => openAlarmScreenFromPayload(payload));
    }
    _initialized = true;
  }

  void _configureLocalTimezone() {
    final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
    for (final loc in tz.timeZoneDatabase.locations.values) {
      if (loc.currentTimeZone.offset == offsetMs) {
        tz.setLocalLocation(loc);
        return;
      }
    }
  }

  Future<void> cancelAll() async => _plugin.cancelAll();

  NotificationDetails _buildDetails(String title, String body, {bool withDoseActions = false}) {
    if (withDoseActions) {
      return NotificationDetails(
        android: AndroidNotificationDetails(
          'maty_cuidadora_despertador_v4',
          'Despertador de Medicamentos (Cuidadora)',
          channelDescription: 'Alarma sonora continua para administrar medicamentos',
          importance: Importance.max,
          priority: Priority.max,
          category: AndroidNotificationCategory.alarm,
          audioAttributesUsage: AudioAttributesUsage.alarm,
          fullScreenIntent: true,
          ongoing: true,
          autoCancel: false,
          playSound: true,
          enableVibration: true,
          vibrationPattern: Int64List.fromList([0, 800, 400, 800, 400, 800]),
          additionalFlags: Int32List.fromList([4]),
          visibility: NotificationVisibility.public,
          actions: const [
            AndroidNotificationAction(kActionTaken, 'Ya se la di', showsUserInterface: false, cancelNotification: true),
            AndroidNotificationAction(kActionSnooze, 'Posponer 10m', showsUserInterface: false, cancelNotification: true),
          ],
        ),
      );
    }

    return NotificationDetails(
      android: AndroidNotificationDetails(
        'maty_abuela_info_v2',
        'Recordatorios de Maty',
        channelDescription: 'Recordatorios claros y sencillos para la abuela',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        enableVibration: true,
        visibility: NotificationVisibility.public,
        styleInformation: BigTextStyleInformation(body, contentTitle: title),
      ),
    );
  }

  Future<void> scheduleTestIn5Seconds({bool withDoseActions = false, String? payload}) async {
    await init();
    final target = tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _scheduleWithFallback(
      9999,
      withDoseActions ? 'Alarma: Hora de pastilla' : 'Recordatorio Maty',
      withDoseActions ? 'Amoxicilina 500 mg — Toma 1 pastilla ahora.' : 'Recuerda revisar tus medicamentos y agenda de hoy.',
      target,
      null,
      payload: payload,
      withDoseActions: withDoseActions,
    );
  }

  Future<void> scheduleDaily({
    required int id,
    required String title,
    required String body,
    required int hour,
    required int minute,
    String? payload,
    bool withDoseActions = false,
  }) async {
    await init();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduled.isBefore(now)) scheduled = scheduled.add(const Duration(days: 1));
    await _scheduleWithFallback(id, title, body, scheduled, DateTimeComponents.time, payload: payload, withDoseActions: withDoseActions);
  }

  Future<void> scheduleOneTime({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledAt,
    String? payload,
    bool withDoseActions = false,
  }) async {
    await init();
    final target = tz.TZDateTime.from(scheduledAt, tz.local);
    if (target.isBefore(tz.TZDateTime.now(tz.local))) return;
    await _scheduleWithFallback(id, title, body, target, null, payload: payload, withDoseActions: withDoseActions);
  }

  Future<void> _scheduleWithFallback(
    int id,
    String title,
    String body,
    tz.TZDateTime scheduled,
    DateTimeComponents? matchComponents, {
    String? payload,
    bool withDoseActions = false,
  }) async {
    final details = _buildDetails(title, body, withDoseActions: withDoseActions);
    final mode = withDoseActions ? AndroidScheduleMode.alarmClock : AndroidScheduleMode.exactAllowWhileIdle;
    try {
      await _plugin.zonedSchedule(
        id, title, body, scheduled, details,
        payload: payload,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
      );
    } on PlatformException {
      await _plugin.zonedSchedule(
        id, title, body, scheduled, details,
        payload: payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchComponents,
      );
    }
  }
}
