import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class ProductionScreen extends ConsumerStatefulWidget {
  const ProductionScreen({super.key});

  @override
  ConsumerState<ProductionScreen> createState() => _ProductionScreenState();
}

class _ProductionScreenState extends ConsumerState<ProductionScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Map<String, dynamic> _summary = const {};
  List<Map<String, dynamic>> _logs = const [];
  int _page = 1;
  int _total = 0;
  static const _pageSize = 20;
  bool get _canCreate => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'production.create');
  bool get _canManage => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'production.manage');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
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
        dio.get<Map<String, dynamic>>('/api/production/summary',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/production/logs',
            queryParameters: {'page': page, 'pageSize': _pageSize},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
      ]);

      final payload = responses[1].data ?? const {};
      final list = (payload['items'] as List?) ?? const [];

      setState(() {
        _summary = responses[0].data ?? const {};
        _logs = list
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _page = _toInt(payload['page']).clamp(1, 1 << 30);
        _total = _toInt(payload['total']);
        _loading = false;
      });
    } on DioException catch (e) {
      setState(() {
        _loading = false;
        _error = _errorFromDio(e);
      });
    }
  }

  Future<void> _openForm({Map<String, dynamic>? current}) async {
    if (current == null && !_canCreate) return;
    if (current != null && !_canManage) return;
    final isEdit = current != null;
    final date =
        TextEditingController(text: (current?['dateRaw'] ?? '').toString());
    final milkCow =
        TextEditingController(text: (current?['milkCowValue'] ?? 0).toString());
    final milkGoat = TextEditingController(
        text: (current?['milkGoatValue'] ?? 0).toString());
    final eggs =
        TextEditingController(text: (current?['eggsValue'] ?? 0).toString());
    final wool =
        TextEditingController(text: (current?['woolValue'] ?? 0).toString());
    final meat =
        TextEditingController(text: (current?['meatValue'] ?? 0).toString());
    final totalValue =
        TextEditingController(text: (current?['totalValue'] ?? 0).toString());
    bool overrideTotal = false;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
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
                  Text(isEdit ? 'Edit Production Log' : 'Add Production Log',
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
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                              controller: milkCow,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Cow milk (L)'))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: TextField(
                              controller: milkGoat,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Goat milk (L)'))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                              controller: eggs,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration:
                                  const InputDecoration(labelText: 'Eggs'))),
                      const SizedBox(width: 8),
                      Expanded(
                          child: TextField(
                              controller: wool,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Wool (kg)'))),
                    ],
                  ),
                  const SizedBox(height: 8),
                  TextField(
                      controller: meat,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Meat (kg)')),
                  SwitchListTile(
                    value: overrideTotal,
                    onChanged: (v) => setInner(() => overrideTotal = v),
                    title: const Text('Manual total override'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (overrideTotal)
                    TextField(
                        controller: totalValue,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Total value (Ksh)')),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final token =
                                ref.read(authControllerProvider).token;
                            if (token == null || token.isEmpty) return;

                            final milkCowValue =
                                double.tryParse(milkCow.text.trim()) ?? 0;
                            final milkGoatValue =
                                double.tryParse(milkGoat.text.trim()) ?? 0;
                            final eggsValue =
                                double.tryParse(eggs.text.trim()) ?? 0;
                            final woolValue =
                                double.tryParse(wool.text.trim()) ?? 0;
                            final meatValue =
                                double.tryParse(meat.text.trim()) ?? 0;
                            final totalRaw =
                                double.tryParse(totalValue.text.trim()) ?? 0;
                            if (date.text.trim().isEmpty ||
                                milkCowValue < 0 ||
                                milkGoatValue < 0 ||
                                eggsValue < 0 ||
                                woolValue < 0 ||
                                meatValue < 0 ||
                                (overrideTotal && totalRaw < 0)) {
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Please provide valid production values.')),
                              );
                              return;
                            }

                            final milkTotal = milkCowValue + milkGoatValue;
                            // Keep parity with web defaults for value calculation when not overridden.
                            final computedTotal = (milkCowValue * 60) +
                                (milkGoatValue * 80) +
                                (eggsValue * 15) +
                                (woolValue * 500) +
                                (meatValue * 450);

                            setState(() => _saving = true);
                            try {
                              final dio = ref.read(dioProvider);
                              final body = {
                                'date': date.text.trim(),
                                'milkLiters': milkTotal,
                                'milkCowLiters': milkCowValue,
                                'milkGoatLiters': milkGoatValue,
                                'eggsCount': eggsValue,
                                'woolKg': woolValue,
                                'meatKg': meatValue,
                                'totalValue':
                                    overrideTotal ? totalRaw : computedTotal,
                              };
                              if (isEdit) {
                                await dio.put(
                                    '/api/production/logs/${current['id']}',
                                    data: body,
                                    options: Options(headers: {
                                      'Authorization': 'Bearer $token'
                                    }));
                              } else {
                                await dio.post('/api/production/logs',
                                    data: body,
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
                    child: Text(isEdit ? 'Save Changes' : 'Create Log'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) await _load(page: _page);
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    if (!_canManage) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Production Log'),
        content: Text('Delete production log for ${row['date'] ?? ''}?'),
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
      await dio.delete('/api/production/logs/${row['id']}',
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
    return AppScaffold(
      title: 'Production',
      activePath: '/production',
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
                  _SummaryCard(summary: _summary),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      FilledButton.icon(
                          onPressed: _canCreate ? () => _openForm() : null,
                          icon: const Icon(Icons.add),
                          label: const Text('Add Log')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Text(_error!,
                        style: const TextStyle(color: AppTheme.danger)),
                  ..._logs.map((row) => Card(
                        child: ListTile(
                          title: Text('${row['date']} • ${row['total']}'),
                          subtitle: Text(
                              'Milk ${row['milk']} | Eggs ${row['eggs']} | Wool ${row['wool']} | Meat ${row['meat']}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                  onPressed: _saving || !_canManage
                                      ? null
                                      : () => _openForm(current: row),
                                  icon: const Icon(Icons.edit_outlined)),
                              IconButton(
                                  onPressed: _saving || !_canManage
                                      ? null
                                      : () => _delete(row),
                                  icon: const Icon(Icons.delete_outline)),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                          onPressed:
                              _page > 1 ? () => _load(page: _page - 1) : null,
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
            const Text('Production Snapshot (7 days)',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Milk total: ${_fmt(summary['weeklyMilkTotal'])} L'),
            Text(
                'Cow milk: ${_fmt(summary['weeklyMilkCow'])} L | Goat milk: ${_fmt(summary['weeklyMilkGoat'])} L'),
            Text(
                'Eggs: ${_fmt(summary['weeklyEggs'], decimals: 0)} | Wool: ${_fmt(summary['weeklyWool'])} kg | Meat: ${_fmt(summary['weeklyMeat'])} kg'),
            Text('Value: Ksh ${_fmt(summary['weeklyValue'])}'),
            Text(
                'Productivity change: ${_fmt(summary['productivityChange'])}%'),
          ],
        ),
      ),
    );
  }

  static String _fmt(Object? v, {int decimals = 2}) {
    final n =
        (v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0).toDouble();
    return n.toStringAsFixed(decimals);
  }
}
