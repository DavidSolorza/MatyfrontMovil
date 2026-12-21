import 'dart:convert';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/dio_client.dart';
import '../../core/notifications/local_notifications_service.dart';
import '../../core/storage/role_storage.dart';
import 'abuela_models.dart';

class AbuelaCubit extends Cubit<AbuelaSyncState> {
  final DioClient _dioClient;
  final LocalNotificationsService _notifications;

  AbuelaCubit(this._dioClient, this._notifications) : super(const AbuelaSyncState(loading: true));

  Future<void> syncAndScheduleAlarms() async {
    if (state.reminders.isEmpty) emit(const AbuelaSyncState(loading: true));
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>('/sync/abuela');
      final data = response.data?['data'] as Map<String, dynamic>? ?? {};

      final schedules = (data['schedules'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final daily = (data['dailyReminders'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final appts = (data['upcomingAppointments'] as List<dynamic>? ??
              data['todayAppointments'] as List<dynamic>? ?? [])
          .cast<Map<String, dynamic>>();

      final items = <AbuelaReminderItem>[
        ...schedules.map((s) => AbuelaReminderItem(
              time: (s['timeOfDay'] as String).substring(0, 5),
              title: 'Pastilla: ${s['medicationName']} (${s['dosageText']})',
              subtitle: 'Tomar ${s['doseQuantity']} ${s['unitType']} ahora.',
              medicationId: s['medicationId'] as String?,
              scheduleId: s['scheduleId'] as String?,
              doseQuantity: (s['doseQuantity'] as num?)?.toDouble() ?? 1.0,
            )),
        ...daily.map((d) => AbuelaReminderItem(
              time: (d['timeOfDay'] as String).substring(0, 5),
              title: d['title'] as String,
              subtitle: d['message'] as String,
              reminderDate: d['reminderDate'] as String?,
            )),
      ]..sort((a, b) => a.time.compareTo(b.time));

      emit(AbuelaSyncState(
        reminders: items,
        todayAppointments: appts.map((a) => '${a['title']} — ${a['location'] ?? ''}').toList(),
      ));

      final role = await RoleStorage().getRole();
      await _scheduleLocalAlarms(items, appts, isCuidadora: role == AppRole.cuidadora);
    } catch (_) {
      emit(const AbuelaSyncState(error: 'Sin conexión. Se mantienen tus alarmas guardadas.'));
    }
  }

  Future<void> _scheduleLocalAlarms(
    List<AbuelaReminderItem> items,
    List<Map<String, dynamic>> appts, {
    required bool isCuidadora,
  }) async {
    try {
      await _notifications.cancelAll();
      var nextId = 1;
      for (final item in items) {
        final parts = item.time.split(':');
        final h = int.parse(parts[0]);
        final m = int.parse(parts[1]);
        final hasMed = isCuidadora && item.medicationId != null && item.scheduleId != null;
        final payload = hasMed
            ? jsonEncode({
                'medicationId': item.medicationId,
                'scheduleId': item.scheduleId,
                'doseQuantity': item.doseQuantity ?? 1,
                'title': item.title,
                'body': item.subtitle,
              })
            : null;
        if (item.reminderDate == null) {
          await _notifications.scheduleDaily(
            id: nextId++, title: item.title, body: item.subtitle, hour: h, minute: m,
            payload: payload, withDoseActions: hasMed,
          );
        } else {
          final d = DateTime.tryParse(item.reminderDate!);
          if (d != null) {
            await _notifications.scheduleOneTime(id: nextId++, title: 'Mañana: ${item.title}', body: '${item.subtitle} (a las ${item.time})', scheduledAt: DateTime(d.year, d.month, d.day - 1, 9, 0));
            await _notifications.scheduleOneTime(id: nextId++, title: item.title, body: item.subtitle, scheduledAt: DateTime(d.year, d.month, d.day, h, m));
          }
        }
      }
      for (final apt in appts) {
        final dt = DateTime.tryParse(apt['scheduledAt'] as String? ?? '')?.toLocal();
        if (dt == null) continue;
        final hhmm = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
        final place = (apt['location'] as String? ?? '').isNotEmpty ? ' en ${apt['location']}' : '';
        final title = apt['title'] as String? ?? 'Recordatorio';
        await _notifications.scheduleOneTime(id: nextId++, title: 'Mañana tienes: $title', body: 'Será a las $hhmm$place. Prepara tus documentos y fórmulas.', scheduledAt: DateTime(dt.year, dt.month, dt.day - 1, 9, 0));
        await _notifications.scheduleOneTime(id: nextId++, title: 'Hoy tienes: $title', body: 'Hora: $hhmm$place. Recuerda llevar tus documentos.', scheduledAt: DateTime(dt.year, dt.month, dt.day, 7, 30));
      }
    } catch (_) {}
  }
}
