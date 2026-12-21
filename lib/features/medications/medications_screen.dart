import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';

class MedicationsScreen extends StatefulWidget {
  final DioClient dioClient;
  const MedicationsScreen({super.key, required this.dioClient});

  @override
  State<MedicationsScreen> createState() => _MedicationsScreenState();
}

class _MedicationsScreenState extends State<MedicationsScreen> {
  List<Map<String, dynamic>> _meds = [];
  String _filter = 'TODOS';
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
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/medications');
      _meds = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } catch (_) {
      _error = 'No se pudo conectar con el servidor.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markTaken(String medId) async {
    try {
      await widget.dioClient.dio.post('/dose-logs', data: {
        'medicationId': medId, 'quantityTaken': 1, 'status': 'TAKEN',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Toma registrada')));
        _load();
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error al registrar toma')));
    }
  }

  void _openAddSheet() {
    final nameCtrl = TextEditingController();
    final doseCtrl = TextEditingController();
    final stockCtrl = TextEditingController(text: '30');
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Nuevo Medicamento', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nombre')),
          TextField(controller: doseCtrl, decoration: const InputDecoration(labelText: 'Dosis (ej. 50 mg)')),
          TextField(controller: stockCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stock inicial')),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await widget.dioClient.dio.post('/medications', data: {
                'name': nameCtrl.text, 'dosageText': doseCtrl.text,
                'stockCurrent': int.tryParse(stockCtrl.text) ?? 30, 'stockMinAlert': 5, 'unitType': 'tabletas',
              });
              if (ctx.mounted) Navigator.pop(ctx);
              _load();
            },
            child: const Text('Guardar'),
          ),
        ]),
      ),
    );
  }

  Color _badgeColor(String s) => s == 'ROJO' ? const Color(0xFFFEE2E2) : (s == 'AMARILLO' ? const Color(0xFFFEF3C7) : const Color(0xFFDCFCE7));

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
    final visible = _meds.where((m) => _filter == 'TODOS' || m['trafficLight'] == _filter).toList();
    return Scaffold(
      floatingActionButton: FloatingActionButton(onPressed: _openAddSheet, child: const Icon(Icons.add)),
      body: Column(children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(children: const [
            ('TODOS', 'Todos'),
            ('ROJO', 'Faltante (≤3d)'),
            ('AMARILLO', 'Por acabarse (4-7d)'),
            ('VERDE', 'Suficiente (+7d)'),
          ].map((f) => Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(label: Text(f.$2), selected: _filter == f.$1, onSelected: (_) => setState(() => _filter = f.$1)),
          )).toList()),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: visible.length,
              itemBuilder: (_, i) {
                final m = visible[i];
                final light = (m['trafficLight'] as String?) ?? 'VERDE';
                return Card(
                  color: Colors.white,
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    title: Text('${m['name']} (${m['dosageText']})', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('Stock: ${m['stockCurrent']} ${m['unitType']} • Días: ${m['daysRemaining'] ?? '—'}'),
                    leading: CircleAvatar(backgroundColor: _badgeColor(light), child: Text(light[0])),
                    trailing: FilledButton(onPressed: () => _markTaken(m['id'] as String), child: const Text('Ya se la di')),
                  ),
                );
              },
            ),
          ),
        ),
      ]),
    );
  }
}
