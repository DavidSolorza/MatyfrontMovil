import 'dart:async';

class _CacheEntry {
  final dynamic data;
  final DateTime savedAt;
  _CacheEntry(this.data) : savedAt = DateTime.now();
}

class DataBusService {
  DataBusService._();
  static final DataBusService instance = DataBusService._();

  final Map<String, _CacheEntry> _cache = {};
  final StreamController<String> _bus = StreamController<String>.broadcast();
  static const Duration _ttl = Duration(seconds: 30);

  Stream<String> get stream => _bus.stream;

  dynamic get(String key) {
    final entry = _cache[key];
    if (entry == null) return null;
    if (DateTime.now().difference(entry.savedAt) > _ttl) return null;
    return entry.data;
  }

  void set(String key, dynamic data) {
    _cache[key] = _CacheEntry(data);
  }

  void invalidate([String? prefix]) {
    if (prefix == null) {
      _cache.clear();
    } else {
      _cache.removeWhere((k, _) => k.startsWith(prefix));
    }
    _bus.add(prefix ?? '*');
  }
}
