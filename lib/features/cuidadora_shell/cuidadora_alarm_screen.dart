import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';
import '../../core/notifications/local_notifications_service.dart';
import '../../core/storage/role_storage.dart';

class CuidadoraAlarmScreen extends StatefulWidget {
  final String medicationId;
  final String scheduleId;
  final double doseQuantity;
  final String title;
  final String body;
  final String rawPayload;

  const CuidadoraAlarmScreen({
    super.key,
    required this.medicationId,
    required this.scheduleId,
    required this.doseQuantity,
    required this.title,
    required this.body,
    required this.rawPayload,
  });

  @override
  State<CuidadoraAlarmScreen> createState() => _CuidadoraAlarmScreenState();
}

class _CuidadoraAlarmScreenState extends State<CuidadoraAlarmScreen> {
  bool _busy = false;

  Future<void> _confirmTaken() async {
    setState(() => _busy = true);
    try {
      await LocalNotificationsService.instance.cancelAll();
      final dio = DioClient(RoleStorage()).dio;
      await dio.post('/dose-logs', data: {
        'medicationId': widget.medicationId,
        'scheduleId': widget.scheduleId,
        'quantityTaken': widget.doseQuantity,
        'status': 'TAKEN',
        'notes': 'Confirmada desde alarma despertador',
      });
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _snooze10m() async {
    setState(() => _busy = true);
    try {
      await LocalNotificationsService.instance.cancelAll();
      final dio = DioClient(RoleStorage()).dio;
      await dio.post('/dose-logs', data: {
        'medicationId': widget.medicationId,
        'scheduleId': widget.scheduleId,
        'quantityTaken': 0,
        'status': 'SKIPPED',
        'notes': 'Pospuesta 10 min desde alarma despertador',
      });
      await LocalNotificationsService.instance.scheduleOneTime(
        id: DateTime.now().millisecondsSinceEpoch % 100000,
        title: 'Alarma pospuesta: ${widget.title}',
        body: widget.body,
        scheduledAt: DateTime.now().add(const Duration(minutes: 10)),
        payload: widget.rawPayload,
        withDoseActions: true,
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F766E),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.alarm_on, size: 96, color: Colors.white),
              const SizedBox(height: 24),
              Text(widget.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
              const SizedBox(height: 12),
              Text(widget.body, textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, color: Color(0xFFCCFBF1))),
              const SizedBox(height: 48),
              SizedBox(
                height: 60,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0F766E)),
                  onPressed: _busy ? null : _confirmTaken,
                  icon: const Icon(Icons.check_circle, size: 28),
                  label: const Text('Ya se la di', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 56,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white, width: 2)),
                  onPressed: _busy ? null : _snooze10m,
                  icon: const Icon(Icons.snooze, size: 24),
                  label: const Text('Posponer 10 minutos', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
