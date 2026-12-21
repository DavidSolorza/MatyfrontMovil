import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/network/dio_client.dart';
import 'png_converter.dart';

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
      final res = await widget.dioClient.dio.get<List<int>>('/documents/$id/file', options: Options(responseType: ResponseType.bytes));
      final bytes = Uint8List.fromList(res.data ?? []);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(title)),
          body: Center(child: InteractiveViewer(minScale: 0.5, maxScale: 4, child: Image.memory(bytes))),
        ),
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No se pudo cargar la imagen PNG')));
    }
  }

  Future<void> _pickAndUpload(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1800, imageQuality: 90);
    if (picked == null || !mounted) return;
    final titleCtrl = TextEditingController();
    String cat = 'FORMULA';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Subir Fórmula / Documento'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Título (ej. Fórmula Losartán)')),
          DropdownButtonFormField<String>(
            initialValue: cat,
            items: const [
              DropdownMenuItem(value: 'FORMULA', child: Text('Fórmula')),
              DropdownMenuItem(value: 'ORDEN', child: Text('Orden Médica')),
              DropdownMenuItem(value: 'EXAMEN', child: Text('Examen')),
              DropdownMenuItem(value: 'OTRO', child: Text('Otro')),
            ],
            onChanged: (v) => cat = v ?? 'FORMULA',
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Subir')),
        ],
      ),
    );
    if (confirmed != true || titleCtrl.text.trim().isEmpty) return;

    try {
      final pngBytes = await convertToPngBytes(await picked.readAsBytes());
      final form = FormData.fromMap({
        'title': titleCtrl.text.trim(),
        'category': cat,
        'issueDate': DateTime.now().toIso8601String().substring(0, 10),
        'file': MultipartFile.fromBytes(pngBytes, filename: 'formula.png', contentType: DioMediaType('image', 'png')),
      });
      await widget.dioClient.dio.post('/documents', data: form);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Imagen subida correctamente')));
      _load();
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Error al subir la imagen')));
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
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          builder: (ctx) => SafeArea(child: Wrap(children: [
            ListTile(leading: const Icon(Icons.photo_library), title: const Text('Elegir de Galería'), onTap: () { Navigator.pop(ctx); _pickAndUpload(ImageSource.gallery); }),
            ListTile(leading: const Icon(Icons.camera_alt), title: const Text('Tomar Foto'), onTap: () { Navigator.pop(ctx); _pickAndUpload(ImageSource.camera); }),
          ])),
        ),
        icon: const Icon(Icons.add_a_photo),
        label: const Text('Subir PNG'),
      ),
      body: Column(children: [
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
                    leading: const CircleAvatar(child: Icon(Icons.image)),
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
      ]),
    );
  }
}
