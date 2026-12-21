import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../core/network/dio_client.dart';

class DocumentsScreen extends StatefulWidget {
  final DioClient dioClient;
  const DocumentsScreen({super.key, required this.dioClient});

  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  List<Map<String, dynamic>> _docs = [];
  String _category = 'TODAS';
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
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/documents');
      _docs = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } catch (_) {
      _error = 'No se pudo conectar con el servidor.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPng(String id, String title) async {
    try {
      final res = await widget.dioClient.dio.get<List<int>>(
        '/documents/$id/file',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = Uint8List.fromList(res.data ?? []);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(child: InteractiveViewer(minScale: 0.5, maxScale: 4, child: Image.memory(bytes))),
        ),
      ));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo cargar la imagen PNG')));
      }
    }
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
    final visible = _docs.where((d) => _category == 'TODAS' || d['category'] == _category).toList();
    return Column(children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Row(children: ['TODAS', 'FORMULA', 'ORDEN', 'EXAMEN'].map((c) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(label: Text(c), selected: _category == c, onSelected: (_) => setState(() => _category = c)),
        )).toList()),
      ),
      Expanded(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: visible.length,
            itemBuilder: (_, index) {
              final d = visible[index];
              return Card(
                color: Colors.white,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  title: Text(d['title'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text('${d['category']} • ${d['issueDate']}'),
                  trailing: const Icon(Icons.zoom_in),
                  onTap: () => _openPng(d['id'] as String, d['title'] as String),
                ),
              );
            },
          ),
        ),
      ),
    ]);
  }
}
