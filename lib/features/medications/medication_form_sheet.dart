import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';

List<String> computeScheduleTimes(TimeOfDay first, int everyHours) {
  if (everyHours <= 0 || 24 % everyHours != 0) return [];
  final count = 24 ~/ everyHours;
  return List.generate(count, (i) {
    final h = (first.hour + i * everyHours) % 24;
    return '${h.toString().padLeft(2, '0')}:${first.minute.toString().padLeft(2, '0')}';
  });
}

Future<void> showMedicationFormSheet(
  BuildContext context,
  DioClient dioClient,
  VoidCallback onSaved,
) async {
  final nameCtrl = TextEditingController();
  final doseCtrl = TextEditingController();
  final stockCtrl = TextEditingController(text: '21');
  int everyHours = 8;
  TimeOfDay firstTime = const TimeOfDay(hour: 8, minute: 0);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final times = computeScheduleTimes(firstTime, everyHours);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Nuevo Medicamento y Horarios', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nombre (ej. Amoxicilina)')),
              const SizedBox(height: 12),
              TextField(controller: doseCtrl, decoration: const InputDecoration(labelText: 'Dosis (ej. 500 mg)')),
              const SizedBox(height: 12),
              TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Cantidad total de pastas')),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: everyHours,
                decoration: const InputDecoration(labelText: 'Frecuencia automática'),
                items: const [
                  DropdownMenuItem(value: 8, child: Text('Cada 8 horas (3 veces al día)')),
                  DropdownMenuItem(value: 12, child: Text('Cada 12 horas (2 veces al día)')),
                  DropdownMenuItem(value: 6, child: Text('Cada 6 horas (4 veces al día)')),
                  DropdownMenuItem(value: 24, child: Text('Cada 24 horas (1 vez al día)')),
                  DropdownMenuItem(value: 0, child: Text('Sin horarios por ahora')),
                ],
                onChanged: (v) => setModal(() => everyHours = v ?? 8),
              ),
              if (everyHours > 0)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Primera toma: ${firstTime.hour.toString().padLeft(2, '0')}:${firstTime.minute.toString().padLeft(2, '0')}'),
                  subtitle: Text('Se crearán: ${times.join(' · ')}'),
                  trailing: const Icon(Icons.access_time),
                  onTap: () async {
                    final picked = await showTimePicker(context: ctx, initialTime: firstTime);
                    if (picked != null) setModal(() => firstTime = picked);
                  },
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  final res = await dioClient.dio.post<Map<String, dynamic>>('/medications', data: {
                    'name': nameCtrl.text,
                    'dosageText': doseCtrl.text,
                    'stockCurrent': int.tryParse(stockCtrl.text) ?? 21,
                    'stockMinAlert': 5,
                    'unitType': 'pastillas',
                  });
                  final medId = (res.data?['data'] as Map<String, dynamic>?)?['id'] as String?;
                  if (medId != null) {
                    for (final t in times) {
                      await dioClient.dio.post('/medications/$medId/schedules', data: {'timeOfDay': t, 'doseQuantity': 1});
                    }
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  onSaved();
                },
                child: const Text('Guardar medicamento y horarios'),
              ),
            ]),
          ),
        );
      },
    ),
  );
}
