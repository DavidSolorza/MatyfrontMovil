import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/dio_client.dart';
import '../../core/notifications/local_notifications_service.dart';
import 'abuela_models.dart';

class AbuelaCubit extends Cubit<AbuelaSyncState> {
  final DioClient _dioClient;
  final LocalNotificationsService _notifications;

  AbuelaCubit(this._dioClient, this._notifications) : super(const AbuelaSyncState(loading: true));

  Future<void> syncAndScheduleAlarms() async {
    emit(const AbuelaSyncState(loading: true));
    try {
      final response = await _dioClient.dio.get<Map<String, dynamic>>('/sync/abuela');
      final data = response.data?['data'] as Map<String, dynamic>? ?? {};

      final schedules = (data['schedules'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final daily = (data['dailyReminders'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
      final appts = (data['todayAppointments'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();

      final items = <AbuelaReminderItem>[
        ...schedules.map((s) => AbuelaReminderItem(
              time: (s['timeOfDay'] as String).substring(0, 5),
              title: '${s['medicationName']} (${s['dosageText']})',
              subtitle: 'Tomar ${s['doseQuantity']} ${s['unitType']}',
            )),
        ...daily.map((d) => AbuelaReminderItem(
              time: (d['timeOfDay'] as String).substring(0, 5),
              title: d['title'] as String,
              subtitle: d['message'] as String,
            )),
      ]..sort((a, b) => a.time.compareTo(b.time));

      emit(AbuelaSyncState(
        reminders: items,
        todayAppointments: appts.map((a) => '${a['title']} — ${a['location'] ?? ''}').toList(),
      ));

      await _scheduleLocalAlarms(items);
    } catch (_) {
      emit(const AbuelaSyncState(error: 'Sin conexión. Se mantienen tus alarmas guardadas.'));
    }
  }

  Future<void> _scheduleLocalAlarms(List<AbuelaReminderItem> items) async {
    try {
      await _notifications.cancelAll();
      for (var i = 0; i < items.length; i++) {
        final parts = items[i].time.split(':');
        await _notifications.scheduleDaily(
          id: i + 1,
          title: items[i].title,
          body: items[i].subtitle,
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      }
    } catch (_) {
      // No bloquear la UI si el sistema restringe alarmas exactas
    }
  }
}
