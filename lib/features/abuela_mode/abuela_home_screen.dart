import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/notifications/local_notifications_service.dart';
import '../role_selector/role_cubit.dart';
import 'abuela_cubit.dart';
import 'abuela_models.dart';

class AbuelaHomeScreen extends StatelessWidget {
  const AbuelaHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis Recordatorios de Hoy', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            tooltip: 'Probar notificación en 5s',
            icon: const Icon(Icons.notifications_active_outlined),
            onPressed: () async {
              await LocalNotificationsService().scheduleTestIn5Seconds();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Bloquea el teléfono o cambia de app: sonará en 5 segundos.')),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<AbuelaCubit>().syncAndScheduleAlarms(),
          ),
          TextButton(
            onPressed: () => context.read<RoleCubit>().resetRole(),
            child: const Text('Cambiar'),
          ),
        ],
      ),
      body: BlocBuilder<AbuelaCubit, AbuelaSyncState>(
        builder: (context, state) {
          if (state.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (state.error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Text(state.error!, style: const TextStyle(fontSize: 18, color: Color(0xFF92400E))),
                ),
              ...state.todayAppointments.map((apt) => Card(
                    color: const Color(0xFFCCFBF1),
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text('Cita de hoy: $apt', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    ),
                  )),
              ...state.reminders.map((item) => Card(
                    color: Colors.white,
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.time, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF0F766E))),
                          const SizedBox(height: 6),
                          Text(item.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(item.subtitle, style: const TextStyle(fontSize: 20, color: Color(0xFF334155))),
                        ],
                      ),
                    ),
                  )),
            ],
          );
        },
      ),
    );
  }
}
