import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class OfflineSyncState {
  const OfflineSyncState({
    this.pendingQueue = const [],
    this.lastSyncAt,
  });

  final List<Map<String, dynamic>> pendingQueue;
  final DateTime? lastSyncAt;

  int get pendingCount => pendingQueue.length;

  OfflineSyncState copyWith({
    List<Map<String, dynamic>>? pendingQueue,
    DateTime? lastSyncAt,
  }) {
    return OfflineSyncState(
      pendingQueue: pendingQueue ?? this.pendingQueue,
      lastSyncAt: lastSyncAt ?? this.lastSyncAt,
    );
  }
}

final offlineSyncProvider =
    StateNotifierProvider<OfflineSyncController, OfflineSyncState>((ref) {
  return OfflineSyncController()..bootstrap();
});

class OfflineSyncController extends StateNotifier<OfflineSyncState> {
  OfflineSyncController() : super(const OfflineSyncState());

  static const _queueKey = 'farmpro_offline_queue';
  static const _cachePrefix = 'farmpro_cache_';

  Future<void> bootstrap() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_queueKey) ?? const <String>[];
    final queue = raw.map((v) {
      final decoded = jsonDecode(v);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.cast<String, dynamic>();
      return <String, dynamic>{};
    }).toList(growable: false);
    state = state.copyWith(pendingQueue: queue);
  }

  Future<void> enqueueFailedWrite({
    required String method,
    required String path,
    Map<String, dynamic>? data,
  }) async {
    final item = <String, dynamic>{
      'method': method,
      'path': path,
      'data': data ?? const <String, dynamic>{},
      'timestamp': DateTime.now().toIso8601String(),
    };
    final next = [...state.pendingQueue, item];
    state = state.copyWith(pendingQueue: next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        _queueKey, next.map(jsonEncode).toList(growable: false));
  }

  Future<void> markSynced() async {
    state = state.copyWith(lastSyncAt: DateTime.now(), pendingQueue: const []);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_queueKey);
  }

  Future<void> cacheGetResponse(
      String requestPath, Map<String, dynamic> response) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_cachePrefix$requestPath', jsonEncode(response));
  }

  Future<Map<String, dynamic>?> readCachedResponse(String requestPath) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_cachePrefix$requestPath');
    if (raw == null || raw.isEmpty) return null;
    final decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) return decoded;
    if (decoded is Map) return decoded.cast<String, dynamic>();
    return null;
  }
}
