import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';

class NotesScreen extends StatefulWidget {
  final DioClient dioClient;
  const NotesScreen({super.key, required this.dioClient});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  List<Map<String, dynamic>> _notes = [];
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
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/notes');
      _notes = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } catch (_) {
      _error = 'No se pudo conectar con el servidor.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _openAddSheet() {
    final moodCtrl = TextEditingController();
    final sleepCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 24, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const Text('Nueva Nota de Evolución', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(controller: moodCtrl, decoration: const InputDecoration(labelText: '¿Cómo estuvo de ánimo?', hintText: 'Ej. Tranquila, contenta, decaída')),
            const SizedBox(height: 12),
            TextField(controller: sleepCtrl, decoration: const InputDecoration(labelText: '¿Cómo durmió anoche?', hintText: 'Ej. 7 horas seguidas, despertó 1 vez')),
            const SizedBox(height: 12),
            TextField(controller: contentCtrl, maxLines: 4, decoration: const InputDecoration(labelText: 'Nota para el médico', hintText: 'Ej. Presión 120/80, comió bien, sin mareos')),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                await widget.dioClient.dio.post('/notes', data: {
                  'mood': moodCtrl.text, 'sleepQuality': sleepCtrl.text, 'content': contentCtrl.text,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              },
              child: const Text('Guardar nota'),
            ),
          ]),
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
          itemCount: _notes.length,
          itemBuilder: (_, index) {
            final n = _notes[index];
            return Card(
              color: Colors.white,
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                title: Text(n['content'] as String),
                subtitle: Text('Ánimo: ${n['mood'] ?? '—'} • Sueño: ${n['sleepQuality'] ?? '—'}'),
              ),
            );
          },
        ),
      ),
    );
  }
}
