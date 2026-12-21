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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/documents');
      _docs = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openPng(String id, String title) async {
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
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _docs.length,
      itemBuilder: (context, index) {
        final d = _docs[index];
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
    );
  }
}
