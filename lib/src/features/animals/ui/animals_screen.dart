import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class AnimalsScreen extends ConsumerStatefulWidget {
  const AnimalsScreen({super.key});

  @override
  ConsumerState<AnimalsScreen> createState() => _AnimalsScreenState();
}

class _AnimalsScreenState extends ConsumerState<AnimalsScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<Map<String, dynamic>> _animals = const [];
  int _page = 1;
  int _total = 0;
  static const _pageSize = 25;

  bool get _canWrite => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'animals.write');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({int page = 1}) async {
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
      final res = await dio.get<Map<String, dynamic>>(
        '/api/animals',
        queryParameters: {
          'page': page,
          'pageSize': _pageSize,
          if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final data = res.data ?? const {};
      final items = (data['items'] as List?) ?? const [];
      setState(() {
        _animals = items
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _total = _toInt(data['total']);
        _page = _toInt(data['page']).clamp(1, 1 << 30);
        _loading = false;
      });
    } on DioException catch (e) {
      setState(() {
        _error = _errorFromDio(e);
        _loading = false;
      });
    }
  }

  Future<void> _deleteAnimal(String tagId) async {
    if (!_canWrite) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Animal'),
        content: Text('Set animal $tagId inactive?'),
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
        '/api/animals/$tagId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      await _load(page: _page);
    } on DioException catch (e) {
      setState(() => _error = _errorFromDio(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openAnimalForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final tag =
        TextEditingController(text: (current?['tagId'] ?? '').toString());
    final type =
        TextEditingController(text: (current?['type'] ?? '').toString());
    final breed =
        TextEditingController(text: (current?['breed'] ?? '').toString());
    final birthDate =
        TextEditingController(text: (current?['birthDate'] ?? '').toString());
    final weight =
        TextEditingController(text: _extractWeight(current?['weight']));
    String health = (current?['health'] ?? 'healthy').toString();
    String status = (current?['status'] ?? 'active').toString();
    final isEdit = current != null;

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
                    Text(isEdit ? 'Edit Animal' : 'Add Animal',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    TextField(
                        controller: tag,
                        enabled: !isEdit,
                        decoration: const InputDecoration(
                            labelText: 'Tag ID (e.g. C-001)')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: type,
                        decoration: const InputDecoration(labelText: 'Type')),
                    const SizedBox(height: 8),
                    TextField(
                        controller: breed,
                        decoration: const InputDecoration(labelText: 'Breed')),
                    const SizedBox(height: 8),
                    TextField(
                      controller: birthDate,
                      readOnly: true,
                      onTap: () => pickDateIntoController(ctx, birthDate),
                      decoration: dateInputDecoration('Birth Date'),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                        controller: weight,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'Weight (kg)')),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: health,
                      items: const [
                        DropdownMenuItem(
                            value: 'healthy', child: Text('healthy')),
                        DropdownMenuItem(
                            value: 'attention', child: Text('attention')),
                        DropdownMenuItem(value: 'sick', child: Text('sick')),
                      ],
                      onChanged: (v) => setInner(() => health = v ?? 'healthy'),
                      decoration: const InputDecoration(labelText: 'Health'),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      items: const [
                        DropdownMenuItem(
                            value: 'active', child: Text('active')),
                        DropdownMenuItem(
                            value: 'inactive', child: Text('inactive')),
                        DropdownMenuItem(value: 'sold', child: Text('sold')),
                      ],
                      onChanged: (v) => setInner(() => status = v ?? 'active'),
                      decoration: const InputDecoration(labelText: 'Status'),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () async {
                        final token = ref.read(authControllerProvider).token;
                        if (token == null) return;
                        try {
                          final dio = ref.read(dioProvider);
                          final body = {
                            if (!isEdit) 'tagId': tag.text.trim(),
                            'type': type.text.trim(),
                            'breed': breed.text.trim(),
                            'birthDate': birthDate.text.trim(),
                            'weightKg': double.tryParse(weight.text.trim()),
                            'healthStatus': health,
                            'status': status,
                          };
                          if (isEdit) {
                            await dio.put(
                              '/api/animals/${tag.text.trim()}',
                              data: body,
                              options: Options(
                                  headers: {'Authorization': 'Bearer $token'}),
                            );
                          } else {
                            await dio.post(
                              '/api/animals',
                              data: body,
                              options: Options(
                                  headers: {'Authorization': 'Bearer $token'}),
                            );
                          }
                          if (ctx.mounted) Navigator.pop(ctx, true);
                        } on DioException catch (e) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            SnackBar(content: Text(_errorFromDio(e))),
                          );
                        }
                      },
                      child: Text(isEdit ? 'Save Changes' : 'Create Animal'),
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
      await _load(page: _page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = (_total / _pageSize).ceil().clamp(1, 1 << 30);
    return AppScaffold(
      title: 'Animals',
      activePath: '/animals',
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
                      Expanded(
                        child: TextField(
                          controller: _search,
                          decoration: const InputDecoration(
                            hintText: 'Search by tag/type/breed',
                            prefixIcon: Icon(Icons.search),
                          ),
                          onSubmitted: (_) => _load(page: 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        onPressed: _saving || !_canWrite
                            ? null
                            : () => _openAnimalForm(),
                        icon: const Icon(Icons.add),
                        label: const Text('Add'),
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
                  ..._animals.map((a) {
                    final tagId = (a['tagId'] ?? '').toString();
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(tagId,
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.green)),
                                ),
                                _chip((a['status'] ?? '').toString()),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text('Type: ${a['type'] ?? '-'}'),
                            Text('Breed: ${a['breed'] ?? '-'}'),
                            Text('Birth Date: ${a['birthDate'] ?? '-'}'),
                            Text('Weight: ${a['weight'] ?? '-'}'),
                            Text('Health: ${a['health'] ?? '-'}'),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                OutlinedButton.icon(
                                  onPressed: _saving || !_canWrite
                                      ? null
                                      : () => _openAnimalForm(current: a),
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Edit'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  onPressed: _saving || !_canWrite
                                      ? null
                                      : () => _deleteAnimal(tagId),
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
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed:
                            _page > 1 ? () => _load(page: _page - 1) : null,
                        child: const Text('Prev'),
                      ),
                      Text('Page $_page / $totalPages'),
                      TextButton(
                        onPressed: _page < totalPages
                            ? () => _load(page: _page + 1)
                            : null,
                        child: const Text('Next'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _chip(String value) {
    final v = value.toLowerCase();
    Color bg = const Color(0xFFE7F0E7);
    Color fg = AppTheme.green;
    if (v == 'sold') {
      bg = const Color(0xFFFFE5CC);
      fg = const Color(0xFF914D00);
    } else if (v == 'inactive') {
      bg = const Color(0xFFE9E9E9);
      fg = const Color(0xFF555555);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration:
          BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
      child: Text(value,
          style:
              TextStyle(fontSize: 12, color: fg, fontWeight: FontWeight.w700)),
    );
  }

  int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _errorFromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] != null) {
      return data['error'].toString();
    }
    return e.message ?? 'Request failed';
  }

  String _extractWeight(Object? raw) {
    final s = (raw ?? '').toString();
    return s.replaceAll(' kg', '').trim();
  }
}
