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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/appointments');
      _items = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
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
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final apt = _items[index];
        return Card(
          color: Colors.white,
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(apt['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${apt['type']} • ${apt['scheduledAt']}'),
            trailing: Chip(label: Text(apt['status'] as String)),
          ),
        );
      },
    );
  }
}
