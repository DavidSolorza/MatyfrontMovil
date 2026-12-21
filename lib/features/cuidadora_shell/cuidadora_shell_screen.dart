 import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/bus/data_bus_service.dart';
import '../../core/network/dio_client.dart';
import '../../core/notifications/local_notifications_service.dart';
import '../abuela_mode/abuela_cubit.dart';
import '../appointments/appointments_screen.dart';
import '../daily_reminders/daily_reminders_screen.dart';
import '../documents/documents_screen.dart';
import '../medications/medications_screen.dart';
import '../notes/notes_screen.dart';
import '../role_selector/role_cubit.dart';

class CuidadoraShellScreen extends StatefulWidget {
  final DioClient dioClient;
  const CuidadoraShellScreen({super.key, required this.dioClient});

  @override
  State<CuidadoraShellScreen> createState() => _CuidadoraShellScreenState();
}

class _CuidadoraShellScreenState extends State<CuidadoraShellScreen> {
  int _index = 0;
  late final List<Widget> _screens;
  StreamSubscription<String>? _busSub;

  @override
  void initState() {
    super.initState();
    _screens = [
      MedicationsScreen(dioClient: widget.dioClient),
      DocumentsScreen(dioClient: widget.dioClient),
      AppointmentsScreen(dioClient: widget.dioClient),
      DailyRemindersScreen(dioClient: widget.dioClient),
      NotesScreen(dioClient: widget.dioClient),
    ];
    context.read<AbuelaCubit>().syncAndScheduleAlarms();
    _busSub = DataBusService.instance.stream.listen((_) {
      if (mounted) context.read<AbuelaCubit>().syncAndScheduleAlarms();
    });
  }

  @override
  void dispose() {
    _busSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('monitoreoMaty — Cuidadora'),
        actions: [
          IconButton(
            tooltip: 'Probar notificación en 5s',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () async {
              final meds = context.read<AbuelaCubit>().state.reminders.where((r) => r.medicationId != null).toList();
              final payload = meds.isNotEmpty
                  ? jsonEncode({
                      'medicationId': meds.first.medicationId,
                      'scheduleId': meds.first.scheduleId,
                      'doseQuantity': meds.first.doseQuantity ?? 1,
                      'title': meds.first.title,
                      'body': meds.first.subtitle,
                    })
                  : null;
              await LocalNotificationsService().scheduleTestIn5Seconds(withDoseActions: true, payload: payload);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bloquea el teléfono: sonará en 5s con los botones Ya se la di / Posponer 10m.')),
                );
              }
            },
          ),
          TextButton(
            onPressed: () => context.read<RoleCubit>().resetRole(),
            child: const Text('Cambiar rol'),
          ),
        ],
      ),
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.medication), label: 'Pastillero'),
          NavigationDestination(icon: Icon(Icons.image), label: 'Fórmulas'),
          NavigationDestination(icon: Icon(Icons.calendar_today), label: 'Citas'),
          NavigationDestination(icon: Icon(Icons.notifications), label: 'Recordar'),
          NavigationDestination(icon: Icon(Icons.note_alt), label: 'Notas'),
        ],
      ),
    );
  }
}
