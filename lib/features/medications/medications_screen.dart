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
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.dioClient.dio.get<Map<String, dynamic>>('/medications');
      _meds = (res.data?['data'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _markTaken(String medId) async {
    await widget.dioClient.dio.post('/dose-logs', data: {
      'medicationId': medId,
      'quantityTaken': 1,
      'status': 'TAKEN',
    });
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Toma registrada')));
      _load();
    }
  }

  Color _badgeColor(String status) {
    if (status == 'ROJO') return const Color(0xFFFEE2E2);
    if (status == 'AMARILLO') return const Color(0xFFFEF3C7);
    return const Color(0xFFDCFCE7);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _meds.length,
        itemBuilder: (context, index) {
          final m = _meds[index];
          final light = (m['trafficLight'] as String?) ?? 'VERDE';
          return Card(
            color: Colors.white,
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              title: Text('${m['name']} (${m['dosageText']})', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Stock: ${m['stockCurrent']} ${m['unitType']} • Días: ${m['daysRemaining'] ?? '—'}'),
              leading: CircleAvatar(backgroundColor: _badgeColor(light), child: Text(light[0])),
              trailing: FilledButton(
                onPressed: () => _markTaken(m['id'] as String),
                child: const Text('Ya se la di'),
              ),
            ),
          );
        },
      ),
    );
  }
}
