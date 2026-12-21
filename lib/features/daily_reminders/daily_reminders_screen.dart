import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';

class DailyRemindersScreen extends StatefulWidget {
  final DioClient dioClient;
  const DailyRemindersScreen({super.key, required this.dioClient});

  @override
  State<DailyRemindersScreen> createState() => _DailyRemindersScreenState();
}

class _DailyRemindersScreenState extends State<DailyRemindersScreen> {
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
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/daily-reminders');
      _items = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } catch (_) {
      _error = 'No se pudo conectar con el servidor.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openAddSheet() {
    final titleCtrl = TextEditingController();
    final msgCtrl = TextEditingController();
    TimeOfDay time = const TimeOfDay(hour: 19, minute: 0);
    DateTime? specificDate;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Nuevo Recordatorio', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Título (ej. Agenda de vida)')),
              const SizedBox(height: 12),
              TextField(controller: msgCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Qué debe hacer')),
              const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Hora: ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'),
              trailing: const Icon(Icons.access_time),
              onTap: () async {
                final picked = await showTimePicker(context: ctx, initialTime: time);
                if (picked != null) setModalState(() => time = picked);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(specificDate == null
                  ? 'Frecuencia: Todos los días'
                  : 'Fecha: ${specificDate!.year}-${specificDate!.month.toString().padLeft(2, '0')}-${specificDate!.day.toString().padLeft(2, '0')}'),
              trailing: specificDate == null
                  ? const Icon(Icons.calendar_today)
                  : IconButton(icon: const Icon(Icons.clear), onPressed: () => setModalState(() => specificDate = null)),
              onTap: () async {
                final d = await showDatePicker(context: ctx, initialDate: DateTime.now(), firstDate: DateTime.now(), lastDate: DateTime.now().add(const Duration(days: 365)));
                if (d != null) setModalState(() => specificDate = d);
              },
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () async {
                final hhmm = '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
                final dateStr = specificDate == null
                    ? null
                    : '${specificDate!.year}-${specificDate!.month.toString().padLeft(2, '0')}-${specificDate!.day.toString().padLeft(2, '0')}';
                await widget.dioClient.dio.post('/daily-reminders', data: {
                  'title': titleCtrl.text, 'message': msgCtrl.text, 'timeOfDay': hhmm, 'reminderDate': dateStr,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Guardar recordatorio'),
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
            final r = _items[index];
            final rDate = r['reminderDate'] as String?;
            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.notifications_active)),
                title: Text('${(r['timeOfDay'] as String).substring(0, 5)} — ${r['title']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${r['message']}\n${rDate ?? 'Todos los días'}'),
                isThreeLine: true,
              ),
            );
          },
        ),
      ),
    );
  }
}
