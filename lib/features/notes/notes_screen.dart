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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/notes');
      _notes = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } catch (_) {
      _error = 'No se pudo conectar con el servidor.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Color(0xFF475569))),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Reintentar')),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _notes.length,
      itemBuilder: (context, index) {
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
    );
  }
}
