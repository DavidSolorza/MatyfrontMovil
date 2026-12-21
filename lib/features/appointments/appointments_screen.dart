import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';

class AppointmentsScreen extends StatefulWidget {
  final DioClient dioClient;
  const AppointmentsScreen({super.key, required this.dioClient});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/appointments');
      _items = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } catch (_) {
      _error = 'No se pudo conectar con el servidor.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markDone(String id) async {
    await widget.dioClient.dio.patch('/appointments/$id', data: {'status': 'DONE'});
    _load();
  }

  void _openAddSheet() {
    final titleCtrl = TextEditingController();
    final locationCtrl = TextEditingController();
    String type = 'CITA_MEDICA';
    DateTime pickedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay pickedTime = const TimeOfDay(hour: 9, minute: 0);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Nueva Cita o Reclamo', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: const [
                  DropdownMenuItem(value: 'CITA_MEDICA', child: Text('Cita Médica')),
                  DropdownMenuItem(value: 'RECLAMO_MEDICAMENTO', child: Text('Reclamo Farmacia')),
                ],
                onChanged: (v) => type = v ?? 'CITA_MEDICA',
              ),
              const SizedBox(height: 12),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Descripción')),
              const SizedBox(height: 12),
              TextField(controller: locationCtrl, decoration: const InputDecoration(labelText: 'Lugar')),
              const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Fecha: ${pickedDate.year}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')} ${pickedTime.hour.toString().padLeft(2, '0')}:${pickedTime.minute.toString().padLeft(2, '0')}'),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final d = await showDatePicker(context: ctx, initialDate: pickedDate, firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d == null || !ctx.mounted) return;
                final t = await showTimePicker(context: ctx, initialTime: pickedTime);
                if (t != null) setModal(() { pickedDate = d; pickedTime = t; });
              },
            ),
            FilledButton(
              onPressed: () async {
                final dt = DateTime(pickedDate.year, pickedDate.month, pickedDate.day, pickedTime.hour, pickedTime.minute);
                await widget.dioClient.dio.post('/appointments', data: {
                  'type': type, 'title': titleCtrl.text, 'scheduledAt': dt.toIso8601String(), 'location': locationCtrl.text,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Agendar'),
            ),
          ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_error!, style: const TextStyle(color: Color(0xFF475569))),
        const SizedBox(height: 12),
        FilledButton(onPressed: _load, child: const Text('Reintentar')),
      ]));
    }
    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _openAddSheet, child: const Icon(Icons.add)),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _items.length,
          itemBuilder: (_, index) {
            final apt = _items[index];
            final pending = apt['status'] == 'PENDING';
            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(apt['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${apt['type']} • ${apt['scheduledAt']}'),
                trailing: pending
                    ? TextButton(onPressed: () => _markDone(apt['id'] as String), child: const Text('Completar'))
                    : Chip(label: Text(apt['status'] == 'DONE' ? 'Completada' : 'Cancelada')),
              ),
            );
          },
        ),
      ),
    );
  }
}
