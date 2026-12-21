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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Nueva Cita o Reclamo', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          DropdownButtonFormField<String>(
            initialValue: type,
            items: const [
              DropdownMenuItem(value: 'CITA_MEDICA', child: Text('Cita Médica')),
              DropdownMenuItem(value: 'RECLAMO_MEDICAMENTO', child: Text('Reclamo Farmacia')),
            ],
            onChanged: (v) => type = v ?? 'CITA_MEDICA',
          ),
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Descripción')),
          TextField(controller: locationCtrl, decoration: const InputDecoration(labelText: 'Lugar')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await widget.dioClient.dio.post('/appointments', data: {
                'type': type,
                'title': titleCtrl.text,
                'scheduledAt': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
                'location': locationCtrl.text,
              });
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Agendar'),
          ),
        ]),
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
                    ? TextButton(onPressed: () => _markDone(apt['id'] as String), child: const Text('Realizada'))
                    : Chip(label: Text(apt['status'] as String)),
              ),
            );
          },
        ),
      ),
    );
  }
}
