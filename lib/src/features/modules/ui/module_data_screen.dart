import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class ModuleDataScreen extends ConsumerStatefulWidget {
  const ModuleDataScreen({
    super.key,
    required this.title,
    required this.routePath,
    this.summaryEndpoint,
    this.listEndpoint,
    this.extraLists = const {},
  });

  final String title;
  final String routePath;
  final String? summaryEndpoint;
  final String? listEndpoint;
  final Map<String, String> extraLists;

  @override
  ConsumerState<ModuleDataScreen> createState() => _ModuleDataScreenState();
}

class _ModuleDataScreenState extends ConsumerState<ModuleDataScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = const [];
  Map<String, List<Map<String, dynamic>>> _extraItems = const {};

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    final token = ref.read(authControllerProvider).token;
    if (token == null || token.isEmpty) {
      setState(() {
        _error = 'No session token.';
        _loading = false;
      });
      return;
    }

    final dio = ref.read(dioProvider);
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      Map<String, dynamic> summary = {};
      List<Map<String, dynamic>> items = const [];
      final extras = <String, List<Map<String, dynamic>>>{};

      if (widget.summaryEndpoint != null) {
        final res = await dio.get(
          widget.summaryEndpoint!,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        summary = _toMap(res.data);
      }

      if (widget.listEndpoint != null) {
        final res = await dio.get(
          widget.listEndpoint!,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        items = _extractItems(res.data);
      }

      for (final entry in widget.extraLists.entries) {
        final res = await dio.get(
          entry.value,
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        extras[entry.key] = _extractItems(res.data);
      }

      if (!mounted) return;
      setState(() {
        _summary = summary;
        _items = items;
        _extraItems = extras;
        _loading = false;
      });
    } on DioException catch (e) {
      if (!mounted) return;
      final message = (e.response?.data is Map)
          ? (e.response?.data['error']?.toString() ??
              e.message ??
              'Request failed')
          : (e.message ?? 'Request failed');
      setState(() {
        _error = message;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: widget.title,
      activePath: widget.routePath,
      onRefresh: _load,
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(_error!,
                          style: const TextStyle(color: AppTheme.danger)),
                    ),
                  if (_summary.isNotEmpty) ...[
                    const Text('Summary',
                        style: TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _summary.entries.take(12).map((entry) {
                        return Container(
                          width: 170,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_prettyLabel(entry.key),
                                  style: const TextStyle(
                                      fontSize: 11, color: AppTheme.muted)),
                              const SizedBox(height: 4),
                              Text(
                                _formatValue(entry.value),
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.green),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                  ],
                  _section(title: 'Records', items: _items),
                  ..._extraItems.entries.map((entry) =>
                      _section(title: entry.key, items: entry.value)),
                ],
              ),
            ),
    );
  }

  Widget _section(
      {required String title, required List<Map<String, dynamic>> items}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (items.isEmpty)
          const Text('No records yet.',
              style: TextStyle(color: AppTheme.muted)),
        ...items.take(30).map((row) {
          final keys = row.keys.toList(growable: false);
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: keys.take(8).map((k) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: RichText(
                      text: TextSpan(
                        style: const TextStyle(
                            color: Colors.black87, fontSize: 13),
                        children: [
                          TextSpan(
                            text: '${_prettyLabel(k)}: ',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: AppTheme.green),
                          ),
                          TextSpan(text: _formatValue(row[k])),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        }),
        const SizedBox(height: 14),
      ],
    );
  }

  Map<String, dynamic> _toMap(Object? raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return raw.cast<String, dynamic>();
    return {};
  }

  List<Map<String, dynamic>> _extractItems(Object? raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      final items = m['items'];
      if (items is List) {
        return items
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
      return [m];
    }
    return const [];
  }

  String _prettyLabel(String raw) {
    final out = raw
        .replaceAllMapped(
            RegExp('([a-z0-9])([A-Z])'), (m) => '${m.group(1)} ${m.group(2)}')
        .replaceAll('_', ' ')
        .trim();
    if (out.isEmpty) return raw;
    return out[0].toUpperCase() + out.substring(1);
  }

  String _formatValue(Object? value) {
    if (value == null) return '-';
    if (value is bool) return value ? 'Yes' : 'No';
    if (value is num) return value.toString();
    if (value is List) return value.join(', ');
    if (value is Map) return value.toString();
    return value.toString();
  }
}
