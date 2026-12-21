import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/storage/role_storage.dart';
import 'role_cubit.dart';

class RoleSelectorScreen extends StatelessWidget {
  const RoleSelectorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'MonitoreoMaty',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Elige quién usará este teléfono:',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18, color: Color(0xFF475569)),
              ),
              const SizedBox(height: 32),
              _RoleCard(
                icon: Icons.favorite_outline,
                title: 'Cuidadora',
                subtitle: 'Pastillero, stock, fórmulas PNG, citas y notas.',
                color: const Color(0xFF0F766E),
                onTap: () => context.read<RoleCubit>().selectRole(AppRole.cuidadora),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                icon: Icons.person_outline,
                title: 'Abuela',
                subtitle: 'Recordatorios grandes de hoy y alarmas sin menús.',
                color: const Color(0xFFB45309),
                onTap: () => context.read<RoleCubit>().selectRole(AppRole.abuela),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _RoleCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: 0.35), width: 2),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Row(
            children: [
              Icon(icon, size: 42, color: color),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(fontSize: 15, color: Color(0xFF475569))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
