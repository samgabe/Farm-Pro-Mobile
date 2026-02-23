import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class FeedingScreen extends ConsumerStatefulWidget {
  const FeedingScreen({super.key});

  @override
  ConsumerState<FeedingScreen> createState() => _FeedingScreenState();
}

class _FeedingScreenState extends ConsumerState<FeedingScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;

  Map<String, dynamic> _summary = const {};
  List<Map<String, dynamic>> _records = const [];
  List<Map<String, dynamic>> _rations = const [];
  List<Map<String, dynamic>> _plans = const [];
  List<String> _animalTags = const [];

  int _page = 1;
  int _total = 0;
  static const _pageSize = 20;
  bool get _canWrite => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'feeding.write');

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
    if (token == null || token.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final dio = ref.read(dioProvider);
      final responses = await Future.wait([
        dio.get<Map<String, dynamic>>('/api/feeding/summary',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/feeding',
            queryParameters: {
              'page': page,
              'pageSize': _pageSize,
              if (_search.text.trim().isNotEmpty) 'search': _search.text.trim()
            },
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/feeding/rations',
            queryParameters: {'page': 1, 'pageSize': 300},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/feeding/plans',
            queryParameters: {'page': 1, 'pageSize': 300},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/animals',
            queryParameters: {'page': 1, 'pageSize': 400},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
      ]);

      final recordsPayload = responses[1].data ?? const {};
      final records = (recordsPayload['items'] as List?) ?? const [];
      final rationPayload = responses[2].data ?? const {};
      final rationItems = (rationPayload['items'] as List?) ?? const [];
      final planPayload = responses[3].data ?? const {};
      final planItems = (planPayload['items'] as List?) ?? const [];
      final animalsPayload = responses[4].data ?? const {};
      final animals = (animalsPayload['items'] as List?) ?? const [];

      setState(() {
        _summary = responses[0].data ?? const {};
        _records = records
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _rations = rationItems
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _plans = planItems
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _animalTags = animals
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .where(
                (e) => (e['status'] ?? '').toString().toLowerCase() == 'active')
            .map((e) => (e['tagId'] ?? '').toString())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
        _page = _toInt(recordsPayload['page']).clamp(1, 1 << 30);
        _total = _toInt(recordsPayload['total']);
        _loading = false;
      });
    } on DioException catch (e) {
      setState(() {
        _loading = false;
        _error = _errorFromDio(e);
      });
    }
  }

  Future<void> _openRecordForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final isEdit = current != null;
    final date =
        TextEditingController(text: (current?['dateRaw'] ?? '').toString());
    String animalTagId = (current?['animalTag'] ?? '').toString();
    String rationId = '${current?['rationId'] ?? 0}';
    String planId = '${current?['planId'] ?? 0}';
    final feedType =
        TextEditingController(text: (current?['feedType'] ?? '').toString());
    final quantityValue = TextEditingController(
        text: (current?['quantityValue'] ?? 0).toString());
    final quantityUnit = TextEditingController(
        text: (current?['quantityUnit'] ?? 'kg').toString());
    final supplier =
        TextEditingController(text: (current?['supplier'] ?? '').toString());
    final cost =
        TextEditingController(text: (current?['costRaw'] ?? 0).toString());
    final notes =
        TextEditingController(text: (current?['notes'] ?? '').toString());

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setInner) {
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
                Text(isEdit ? 'Edit Feeding Record' : 'Add Feeding Record',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                  controller: date,
                  readOnly: true,
                  onTap: () => pickDateIntoController(ctx, date),
                  decoration: dateInputDecoration('Date'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: animalTagId.isEmpty ? null : animalTagId,
                  items: _animalTags
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(growable: false),
                  onChanged: (v) => setInner(() => animalTagId = v ?? ''),
                  decoration:
                      const InputDecoration(labelText: 'Animal tag (optional)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: rationId,
                  items: [
                    const DropdownMenuItem(
                        value: '0', child: Text('No ration')),
                    ..._rations.map((r) => DropdownMenuItem(
                        value: '${r['id']}',
                        child: Text('${r['name']} (#${r['id']})'))),
                  ],
                  onChanged: (v) => setInner(() => rationId = v ?? '0'),
                  decoration: const InputDecoration(labelText: 'Ration'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: planId,
                  items: [
                    const DropdownMenuItem(value: '0', child: Text('No plan')),
                    ..._plans.map((p) => DropdownMenuItem(
                        value: '${p['id']}',
                        child: Text('${p['animalTag']} (#${p['id']})'))),
                  ],
                  onChanged: (v) => setInner(() => planId = v ?? '0'),
                  decoration: const InputDecoration(labelText: 'Plan'),
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: feedType,
                    decoration: const InputDecoration(labelText: 'Feed type')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: quantityValue,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Quantity'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: quantityUnit,
                            decoration:
                                const InputDecoration(labelText: 'Unit'))),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: supplier,
                    decoration: const InputDecoration(labelText: 'Supplier')),
                const SizedBox(height: 8),
                TextField(
                    controller: cost,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Cost')),
                const SizedBox(height: 8),
                TextField(
                    controller: notes,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)')),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          final token = ref.read(authControllerProvider).token;
                          if (token == null || token.isEmpty) return;

                          final qty =
                              double.tryParse(quantityValue.text.trim()) ?? -1;
                          final costValue =
                              double.tryParse(cost.text.trim()) ?? -1;
                          if (date.text.trim().isEmpty ||
                              feedType.text.trim().isEmpty ||
                              quantityUnit.text.trim().isEmpty ||
                              qty < 0 ||
                              costValue < 0) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Please provide valid feeding data.')));
                            return;
                          }

                          setState(() => _saving = true);
                          try {
                            final dio = ref.read(dioProvider);
                            final payload = {
                              'date': date.text.trim(),
                              'animalTagId': animalTagId.trim().toUpperCase(),
                              'rationId': int.tryParse(rationId) ?? 0,
                              'planId': int.tryParse(planId) ?? 0,
                              'feedType': feedType.text.trim(),
                              'quantityValue': qty,
                              'quantityUnit': quantityUnit.text.trim(),
                              'supplier': supplier.text.trim(),
                              'cost': costValue,
                              'notes': notes.text.trim(),
                            };

                            if (isEdit) {
                              await dio.put('/api/feeding/${current['id']}',
                                  data: payload,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }));
                            } else {
                              await dio.post('/api/feeding',
                                  data: payload,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }));
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on DioException catch (e) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(_errorFromDio(e))));
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  child: Text(isEdit ? 'Save Changes' : 'Create Record'),
                ),
              ],
            ),
          ),
        );
      }),
    );

    if (saved == true) await _load(page: _page);
  }

  Future<void> _openRationForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final isEdit = current != null;
    final name =
        TextEditingController(text: (current?['name'] ?? '').toString());
    final species =
        TextEditingController(text: (current?['species'] ?? '').toString());
    final state =
        TextEditingController(text: (current?['state'] ?? '').toString());
    final notes =
        TextEditingController(text: (current?['notes'] ?? '').toString());
    final ingredient = TextEditingController();
    final quantity = TextEditingController();
    final unit = TextEditingController(text: 'kg');

    final existingItems = <Map<String, dynamic>>[];
    final rawItems = current?['items'];
    if (rawItems is List) {
      for (final item in rawItems) {
        if (item is Map) existingItems.add(item.cast<String, dynamic>());
      }
    }

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setInner) {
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
                Text(isEdit ? 'Edit Ration' : 'Add Ration',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name')),
                const SizedBox(height: 8),
                TextField(
                    controller: species,
                    decoration:
                        const InputDecoration(labelText: 'Species (optional)')),
                const SizedBox(height: 8),
                TextField(
                    controller: state,
                    decoration:
                        const InputDecoration(labelText: 'State (optional)')),
                const SizedBox(height: 8),
                TextField(
                    controller: notes,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)')),
                const SizedBox(height: 8),
                const Text('Ration item'),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: ingredient,
                            decoration: const InputDecoration(
                                labelText: 'Ingredient'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: quantity,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration:
                                const InputDecoration(labelText: 'Qty'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: unit,
                            decoration:
                                const InputDecoration(labelText: 'Unit'))),
                  ],
                ),
                const SizedBox(height: 8),
                ...existingItems.map((e) => ListTile(
                      dense: true,
                      title: Text(
                          '${e['ingredient']} ${e['quantity']} ${e['unit']}'),
                      trailing: IconButton(
                        onPressed: () =>
                            setInner(() => existingItems.remove(e)),
                        icon: const Icon(Icons.close),
                      ),
                    )),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          final token = ref.read(authControllerProvider).token;
                          if (token == null || token.isEmpty) return;

                          if (name.text.trim().isEmpty) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                    content: Text('Ration name is required.')));
                            return;
                          }

                          final ingredientText = ingredient.text.trim();
                          if (ingredientText.isNotEmpty) {
                            final qty =
                                double.tryParse(quantity.text.trim()) ?? 0;
                            existingItems.add({
                              'ingredient': ingredientText,
                              'quantity': qty,
                              'unit': unit.text.trim().isEmpty
                                  ? 'kg'
                                  : unit.text.trim()
                            });
                          }

                          setState(() => _saving = true);
                          try {
                            final dio = ref.read(dioProvider);
                            final payload = {
                              'name': name.text.trim(),
                              'species': species.text.trim(),
                              'state': state.text.trim(),
                              'notes': notes.text.trim(),
                              'items': existingItems,
                            };
                            if (isEdit) {
                              await dio.put(
                                  '/api/feeding/rations/${current['id']}',
                                  data: payload,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }));
                            } else {
                              await dio.post('/api/feeding/rations',
                                  data: payload,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }));
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on DioException catch (e) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(_errorFromDio(e))));
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  child: Text(isEdit ? 'Save Changes' : 'Create Ration'),
                ),
              ],
            ),
          ),
        );
      }),
    );

    if (saved == true) await _load(page: _page);
  }

  Future<void> _openPlanForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final isEdit = current != null;
    String animalTagId = (current?['animalTag'] ?? '').toString();
    String rationId = '${current?['rationId'] ?? 0}';
    final state =
        TextEditingController(text: (current?['state'] ?? '').toString());
    final dailyQty = TextEditingController(
        text: (current?['dailyQuantityValue'] ?? 0).toString());
    final dailyUnit = TextEditingController(
        text: (current?['dailyQuantityUnit'] ?? 'kg').toString());
    final startDate =
        TextEditingController(text: (current?['startDate'] ?? '').toString());
    final endDate =
        TextEditingController(text: (current?['endDate'] ?? '').toString());
    String status = (current?['status'] ?? 'active').toString();
    final notes =
        TextEditingController(text: (current?['notes'] ?? '').toString());

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setInner) {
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
                Text(isEdit ? 'Edit Feeding Plan' : 'Add Feeding Plan',
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: animalTagId.isEmpty ? null : animalTagId,
                  items: _animalTags
                      .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                      .toList(growable: false),
                  onChanged: (v) => setInner(() => animalTagId = v ?? ''),
                  decoration:
                      const InputDecoration(labelText: 'Animal tag (optional)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: rationId,
                  items: [
                    const DropdownMenuItem(
                        value: '0', child: Text('No ration')),
                    ..._rations.map((r) => DropdownMenuItem(
                        value: '${r['id']}',
                        child: Text('${r['name']} (#${r['id']})'))),
                  ],
                  onChanged: (v) => setInner(() => rationId = v ?? '0'),
                  decoration: const InputDecoration(labelText: 'Ration'),
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: state,
                    decoration: const InputDecoration(
                        labelText: 'Animal state (optional)')),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                        child: TextField(
                            controller: dailyQty,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'Daily quantity'))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: TextField(
                            controller: dailyUnit,
                            decoration:
                                const InputDecoration(labelText: 'Unit'))),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: startDate,
                  readOnly: true,
                  onTap: () => pickDateIntoController(ctx, startDate),
                  decoration: dateInputDecoration('Start date'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: endDate,
                  readOnly: true,
                  onTap: () => pickDateIntoController(ctx, endDate),
                  decoration: dateInputDecoration('End date (optional)'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  items: const [
                    DropdownMenuItem(value: 'active', child: Text('active')),
                    DropdownMenuItem(
                        value: 'completed', child: Text('completed')),
                    DropdownMenuItem(value: 'paused', child: Text('paused')),
                  ],
                  onChanged: (v) => setInner(() => status = v ?? 'active'),
                  decoration: const InputDecoration(labelText: 'Status'),
                ),
                const SizedBox(height: 8),
                TextField(
                    controller: notes,
                    maxLines: 3,
                    decoration:
                        const InputDecoration(labelText: 'Notes (optional)')),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          final token = ref.read(authControllerProvider).token;
                          if (token == null || token.isEmpty) return;

                          final daily =
                              double.tryParse(dailyQty.text.trim()) ?? -1;
                          if (startDate.text.trim().isEmpty ||
                              daily < 0 ||
                              dailyUnit.text.trim().isEmpty) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(
                                content: Text(
                                    'Please provide valid feeding plan data.')));
                            return;
                          }

                          setState(() => _saving = true);
                          try {
                            final dio = ref.read(dioProvider);
                            final payload = {
                              'animalTagId': animalTagId.trim().toUpperCase(),
                              'rationId': int.tryParse(rationId) ?? 0,
                              'state': state.text.trim(),
                              'dailyQuantityValue': daily,
                              'dailyQuantityUnit': dailyUnit.text.trim(),
                              'startDate': startDate.text.trim(),
                              'endDate': endDate.text.trim(),
                              'status': status,
                              'notes': notes.text.trim(),
                            };

                            if (isEdit) {
                              await dio.put(
                                  '/api/feeding/plans/${current['id']}',
                                  data: payload,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }));
                            } else {
                              await dio.post('/api/feeding/plans',
                                  data: payload,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }));
                            }
                            if (ctx.mounted) Navigator.pop(ctx, true);
                          } on DioException catch (e) {
                            if (!ctx.mounted) return;
                            ScaffoldMessenger.of(ctx).showSnackBar(
                                SnackBar(content: Text(_errorFromDio(e))));
                          } finally {
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  child: Text(isEdit ? 'Save Changes' : 'Create Plan'),
                ),
              ],
            ),
          ),
        );
      }),
    );

    if (saved == true) await _load(page: _page);
  }

  Future<void> _delete(
      {required String endpoint, required String label}) async {
    if (!_canWrite) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete'),
        content: Text('Delete $label?'),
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
    if (token == null || token.isEmpty) return;

    setState(() => _saving = true);
    try {
      final dio = ref.read(dioProvider);
      await dio.delete(endpoint,
          options: Options(headers: {'Authorization': 'Bearer $token'}));
      await _load(page: _page);
    } on DioException catch (e) {
      setState(() => _error = _errorFromDio(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalPages = (_total / _pageSize).ceil().clamp(1, 1 << 30);
    return DefaultTabController(
      length: 3,
      child: AppScaffold(
        title: 'Feeding',
        activePath: '/feeding',
        userRole: ref.watch(authControllerProvider).user?.role ?? '',
        onRefresh: _load,
        onLogout: () => ref.read(authControllerProvider.notifier).logout(),
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  const TabBar(
                    tabs: [
                      Tab(text: 'Records'),
                      Tab(text: 'Rations'),
                      Tab(text: 'Plans'),
                    ],
                  ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        RefreshIndicator(
                          onRefresh: _load,
                          child: ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              _SummaryCard(summary: _summary),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _search,
                                      decoration: const InputDecoration(
                                          hintText: 'Search feeding records',
                                          prefixIcon: Icon(Icons.search)),
                                      onSubmitted: (_) => _load(page: 1),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  FilledButton.icon(
                                      onPressed: _canWrite
                                          ? () => _openRecordForm()
                                          : null,
                                      icon: const Icon(Icons.add),
                                      label: const Text('Add')),
                                ],
                              ),
                              const SizedBox(height: 10),
                              if (_error != null)
                                Text(_error!,
                                    style: const TextStyle(
                                        color: AppTheme.danger)),
                              ..._records.map((row) => Card(
                                    child: ListTile(
                                      title: Text(
                                          '${row['feedType']} • ${row['quantity']}'),
                                      subtitle: Text(
                                          '${row['date']} • ${row['animalTag']} • ${row['cost']}'),
                                      trailing: Wrap(
                                        spacing: 4,
                                        children: [
                                          IconButton(
                                              onPressed: _saving || !_canWrite
                                                  ? null
                                                  : () => _openRecordForm(
                                                      current: row),
                                              icon: const Icon(
                                                  Icons.edit_outlined)),
                                          IconButton(
                                              onPressed: _saving || !_canWrite
                                                  ? null
                                                  : () => _delete(
                                                      endpoint:
                                                          '/api/feeding/${row['id']}',
                                                      label: 'feeding record'),
                                              icon: const Icon(
                                                  Icons.delete_outline)),
                                        ],
                                      ),
                                    ),
                                  )),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                      onPressed: _page > 1
                                          ? () => _load(page: _page - 1)
                                          : null,
                                      child: const Text('Prev')),
                                  Text('Page $_page / $totalPages'),
                                  TextButton(
                                      onPressed: _page < totalPages
                                          ? () => _load(page: _page + 1)
                                          : null,
                                      child: const Text('Next')),
                                ],
                              ),
                            ],
                          ),
                        ),
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Row(
                              children: [
                                FilledButton.icon(
                                    onPressed: _canWrite
                                        ? () => _openRationForm()
                                        : null,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add Ration')),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ..._rations.map((row) {
                              final items = row['items'];
                              final itemSummary = (items is List)
                                  ? items
                                      .whereType<Map>()
                                      .map((e) => e.cast<String, dynamic>())
                                      .map((e) =>
                                          '${e['ingredient']} ${e['quantity']} ${e['unit']}')
                                      .join(', ')
                                  : '';
                              return Card(
                                child: ListTile(
                                  title: Text(
                                      '${row['name']} • ${row['species']} ${row['state']}'),
                                  subtitle: Text(itemSummary.isEmpty
                                      ? 'No ration items'
                                      : itemSummary),
                                  trailing: Wrap(
                                    spacing: 4,
                                    children: [
                                      IconButton(
                                          onPressed: _saving || !_canWrite
                                              ? null
                                              : () =>
                                                  _openRationForm(current: row),
                                          icon:
                                              const Icon(Icons.edit_outlined)),
                                      IconButton(
                                          onPressed: _saving || !_canWrite
                                              ? null
                                              : () => _delete(
                                                  endpoint:
                                                      '/api/feeding/rations/${row['id']}',
                                                  label: 'ration'),
                                          icon:
                                              const Icon(Icons.delete_outline)),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ),
                        ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Row(
                              children: [
                                FilledButton.icon(
                                    onPressed: _canWrite
                                        ? () => _openPlanForm()
                                        : null,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add Plan')),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ..._plans.map((row) => Card(
                                  child: ListTile(
                                    title: Text(
                                        '${row['animalTag']} • ${row['rationName']}'),
                                    subtitle: Text(
                                        'Daily: ${row['dailyQuantity']} | ${row['startDate']} - ${row['endDate']} | ${row['status']}'),
                                    trailing: Wrap(
                                      spacing: 4,
                                      children: [
                                        IconButton(
                                            onPressed: _saving || !_canWrite
                                                ? null
                                                : () =>
                                                    _openPlanForm(current: row),
                                            icon: const Icon(
                                                Icons.edit_outlined)),
                                        IconButton(
                                            onPressed: _saving || !_canWrite
                                                ? null
                                                : () => _delete(
                                                    endpoint:
                                                        '/api/feeding/plans/${row['id']}',
                                                    label: 'feeding plan'),
                                            icon: const Icon(
                                                Icons.delete_outline)),
                                      ],
                                    ),
                                  ),
                                )),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  int _toInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _errorFromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] != null) return data['error'].toString();
    return e.message ?? 'Request failed';
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.summary});

  final Map<String, dynamic> summary;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Feeding Snapshot',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Feed cost (month): Ksh ${_fmt(summary['totalCost'])}'),
            Text('Daily average: Ksh ${_fmt(summary['dailyAverage'])}'),
            Text(
                'Top feed: ${summary['topFeed'] ?? '-'} (Ksh ${_fmt(summary['topCost'])})'),
          ],
        ),
      ),
    );
  }

  static String _fmt(Object? v) =>
      (v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0)
          .toStringAsFixed(2);
}
