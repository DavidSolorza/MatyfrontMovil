import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../features/cuidadora_shell/cuidadora_alarm_screen.dart';
import '../network/dio_client.dart';
import '../storage/role_storage.dart';
import 'local_notifications_service.dart';

const String kActionTaken = 'ACTION_TAKEN';
const String kActionSnooze = 'ACTION_SNOOZE';
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> onNotificationActionBackground(NotificationResponse response) async {
  await handleNotificationAction(response);
}

Future<void> handleNotificationAction(NotificationResponse response) async {
  final raw = response.payload;
  if (raw == null || raw.isEmpty) return;

  final Map<String, dynamic> data;
  try {
    data = jsonDecode(raw) as Map<String, dynamic>;
  } catch (_) {
    return;
  }

  final medicationId = data['medicationId'] as String?;
  final scheduleId = data['scheduleId'] as String?;
  final doseQuantity = (data['doseQuantity'] as num?)?.toDouble() ?? 1.0;
  if (medicationId == null || scheduleId == null) return;

  final storage = RoleStorage();
  final role = await storage.getRole();
  if (role != AppRole.cuidadora) return;

  if (response.actionId == kActionTaken) {
    await DioClient(storage).dio.post('/dose-logs', data: {
      'medicationId': medicationId,
      'scheduleId': scheduleId,
      'quantityTaken': doseQuantity,
      'status': 'TAKEN',
      'notes': 'Confirmada desde notificación',
    });
    return;
  }

  if (response.actionId == kActionSnooze) {
    await DioClient(storage).dio.post('/dose-logs', data: {
      'medicationId': medicationId,
      'scheduleId': scheduleId,
      'quantityTaken': 0,
      'status': 'SKIPPED',
      'notes': 'Pospuesta 10 min desde notificación',
    });
    await LocalNotificationsService.instance.scheduleOneTime(
      id: DateTime.now().millisecondsSinceEpoch % 100000,
      title: 'Alarma pospuesta: ${data['title'] ?? 'Medicamento'}',
      body: (data['body'] as String?) ?? 'Es hora de dar la dosis pendiente.',
      scheduledAt: DateTime.now().add(const Duration(minutes: 10)),
      payload: raw,
      withDoseActions: true,
    );
    return;
  }

  openAlarmScreenFromPayload(raw);
}

void openAlarmScreenFromPayload(String raw) {
  try {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final medId = data['medicationId'] as String?;
    final schId = data['scheduleId'] as String?;
    if (medId == null || schId == null) return;
    appNavigatorKey.currentState?.push(MaterialPageRoute<void>(
      builder: (_) => CuidadoraAlarmScreen(
        medicationId: medId,
        scheduleId: schId,
        doseQuantity: (data['doseQuantity'] as num?)?.toDouble() ?? 1.0,
        title: (data['title'] as String?) ?? 'Alarma de Medicamento',
        body: (data['body'] as String?) ?? 'Es hora de administrar la dosis.',
        rawPayload: raw,
      ),
    ));
  } catch (_) {}
}
