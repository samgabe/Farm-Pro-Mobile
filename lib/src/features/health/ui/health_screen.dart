import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class HealthScreen extends ConsumerStatefulWidget {
  const HealthScreen({super.key});

  @override
  ConsumerState<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends ConsumerState<HealthScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<Map<String, dynamic>> _records = const [];
  List<String> _animalTags = const [];
  bool get _canWrite => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'health.write');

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
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      final recordsRes = await dio.get(
        '/api/health/records',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final animalsRes = await dio.get(
        '/api/animals?page=1&pageSize=200',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      final records = _extractItems(recordsRes.data);
      final animals = _extractItems(animalsRes.data);
      final tags = animals
          .map((e) => (e['tagId'] ?? '').toString())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);

      setState(() {
        _records = records;
        _animalTags = tags;
        _loading = false;
      });
    } on DioException catch (e) {
      setState(() {
        _error = _errorFromDio(e);
        _loading = false;
      });
    }
  }

  Future<void> _openRecordForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final isEdit = current != null;
    String animalTag = (current?['animalId'] ?? '').toString();
    final action =
        TextEditingController(text: (current?['action'] ?? '').toString());
    final treatment =
        TextEditingController(text: (current?['treatment'] ?? '').toString());
    final vet = TextEditingController(text: (current?['vet'] ?? '').toString());
    final notes = TextEditingController();
    final recordDate = TextEditingController(
        text: _toIsoDate((current?['date'] ?? '').toString()));
    final nextDue = TextEditingController(
        text:
            _toIsoDate((current?['nextDue'] ?? '').toString(), allowNA: true));

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setInner) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(isEdit ? 'Edit Health Record' : 'Add Health Record',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: animalTag.isEmpty ? null : animalTag,
                      items: _animalTags
                          .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(growable: false),
                      onChanged: (v) => setInner(() => animalTag = v ?? ''),
                      decoration:
                          const InputDecoration(labelText: 'Animal Tag'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                        controller: action,
                        decoration: const InputDecoration(labelText: 'Action')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: treatment,
                        decoration:
                            const InputDecoration(labelText: 'Treatment')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: vet,
                        decoration:
                            const InputDecoration(labelText: 'Veterinarian')),
                    const SizedBox(height: 8),
                    TextField(
                      controller: recordDate,
                      readOnly: true,
                      onTap: () => pickDateIntoController(ctx, recordDate),
                      decoration: dateInputDecoration('Record Date'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nextDue,
                      readOnly: true,
                      onTap: () => pickDateIntoController(ctx, nextDue),
                      decoration: dateInputDecoration('Next Due (optional)'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                        controller: notes,
                        maxLines: 3,
                        decoration: const InputDecoration(labelText: 'Notes')),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        final token = ref.read(authControllerProvider).token;
                        if (token == null) return;
                        try {
                          final dio = ref.read(dioProvider);
                          final payload = {
                            'animalTagId': animalTag,
                            'action': action.text.trim(),
                            'treatment': treatment.text.trim(),
                            'recordDate': recordDate.text.trim(),
                            'veterinarian': vet.text.trim(),
                            'nextDue': nextDue.text.trim(),
                            'notes': notes.text.trim(),
                          };
                          if (isEdit) {
                            await dio.put(
                              '/api/health/records/${current['id']}',
                              data: payload,
                              options: Options(
                                  headers: {'Authorization': 'Bearer $token'}),
                            );
                          } else {
                            await dio.post(
                              '/api/health/records',
                              data: payload,
                              options: Options(
                                  headers: {'Authorization': 'Bearer $token'}),
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } on DioException catch (e) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(content: Text(_errorFromDio(e))));
                        }
                      },
                      child: Text(isEdit ? 'Save Changes' : 'Create Record'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true) {
      await _load();
    }
  }

  Future<void> _deleteRecord(int id) async {
    if (!_canWrite) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Record'),
        content: const Text('Delete this health record?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    final token = ref.read(authControllerProvider).token;
    if (token == null) return;
    setState(() => _saving = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.delete(
        '/api/health/records/$id',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      await _load();
    } on DioException catch (e) {
      setState(() => _error = _errorFromDio(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScaffold(
      title: 'Health',
      activePath: '/health',
      userRole: ref.watch(authControllerProvider).user?.role ?? '',
      onRefresh: _load,
      onLogout: () => ref.read(authControllerProvider.notifier).logout(),
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      FilledButton.icon(
                        onPressed: _saving || !_canWrite
                            ? null
                            : () => _openRecordForm(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add Record'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(_error!,
                          style: const TextStyle(color: AppTheme.danger)),
                    ),
                  ..._records.map((r) {
                    final id = _toInt(r['id']);
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${r['animalId'] ?? '-'} • ${r['action'] ?? '-'}',
                                    style: const TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.green),
                                  ),
                                ),
                                Text('ID $id',
                                    style: const TextStyle(
                                        color: AppTheme.muted, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Treatment: ${r['treatment'] ?? '-'}'),
                            Text('Date: ${r['date'] ?? '-'}'),
                            Text('Veterinarian: ${r['vet'] ?? '-'}'),
                            Text('Next Due: ${r['nextDue'] ?? '-'}'),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _saving || !_canWrite
                                      ? null
                                      : () => _openRecordForm(current: r),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: _saving || !_canWrite
                                      ? null
                                      : () => _deleteRecord(id),
                                  icon: const Icon(Icons.delete_outline),
                                  label: const Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
    );
  }

  List<Map<String, dynamic>> _extractItems(Object? raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList(growable: false);
    }
    if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      final items = m['items'];
      if (items is List) {
        return items
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
      }
    }
    return const [];
  }

  String _errorFromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    return e.message ?? 'Request failed';
  }

  int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _toIsoDate(String input, {bool allowNA = false}) {
    final v = input.trim();
    if (v.isEmpty) return '';
    if (allowNA && v.toUpperCase() == 'N/A') return '';
    final slash = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(v);
    if (slash != null) {
      return '${slash.group(3)}-${slash.group(2)}-${slash.group(1)}';
    }
    final dash = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v);
    return dash ? v : '';
  }
}
