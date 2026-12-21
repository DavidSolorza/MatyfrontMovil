import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monitoreo_maty_movil/core/storage/role_storage.dart';
import 'package:monitoreo_maty_movil/features/role_selector/role_cubit.dart';
import 'package:monitoreo_maty_movil/features/role_selector/role_selector_screen.dart';

void main() {
  testWidgets('Muestra selector inicial Cuidadora y Abuela', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider(
          create: (_) => RoleCubit(RoleStorage()),
          child: const RoleSelectorScreen(),
        ),
      ),
    );
    expect(find.text('Cuidadora'), findsOneWidget);
    expect(find.text('Abuela'), findsOneWidget);
  });
}
