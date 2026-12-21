import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:workmanager/workmanager.dart';
import 'core/network/dio_client.dart';
import 'core/notifications/local_notifications_service.dart';
import 'core/notifications/notification_action_handler.dart';
import 'core/storage/role_storage.dart';
import 'core/theme/app_themes.dart';
import 'features/abuela_mode/abuela_cubit.dart';
import 'features/abuela_mode/abuela_home_screen.dart';
import 'features/cuidadora_shell/cuidadora_shell_screen.dart';
import 'features/role_selector/role_cubit.dart';
import 'features/role_selector/role_selector_screen.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((taskName, inputData) async {
    final storage = RoleStorage();
    final notifications = LocalNotificationsService();
    await notifications.init();
    final cubit = AbuelaCubit(DioClient(storage), notifications);
    await cubit.syncAndScheduleAlarms();
    return true;
  });
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final roleStorage = RoleStorage();
  final notifications = LocalNotificationsService();
  await notifications.init();
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    'maty_abuela_sync',
    'syncAbuelaReminders',
    frequency: const Duration(hours: 6),
  );

  runApp(MonitoreoMatyApp(
    roleStorage: roleStorage,
    dioClient: DioClient(roleStorage),
    notifications: notifications,
  ));
}

class MonitoreoMatyApp extends StatelessWidget {
  final RoleStorage roleStorage;
  final DioClient dioClient;
  final LocalNotificationsService notifications;

  const MonitoreoMatyApp({
    super.key,
    required this.roleStorage,
    required this.dioClient,
    required this.notifications,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => RoleCubit(roleStorage)..loadSavedRole()),
        BlocProvider(create: (_) => AbuelaCubit(dioClient, notifications)..syncAndScheduleAlarms()),
      ],
      child: BlocBuilder<RoleCubit, AppRole?>(
        builder: (context, role) {
          return MaterialApp(
            navigatorKey: appNavigatorKey,
            title: 'monitoreoMaty',
            debugShowCheckedModeBanner: false,
            theme: role == AppRole.abuela ? AppThemes.themeAbuela : AppThemes.themeCuidadora,
            home: switch (role) {
              null => const RoleSelectorScreen(),
              AppRole.abuela => const AbuelaHomeScreen(),
              AppRole.cuidadora => CuidadoraShellScreen(dioClient: dioClient),
            },
          );
        },
      ),
    );
  }
}
