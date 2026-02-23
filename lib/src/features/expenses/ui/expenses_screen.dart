import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Map<String, dynamic> _summary = const {};
  List<Map<String, dynamic>> _items = const [];
  int _page = 1;
  int _total = 0;
  static const _pageSize = 20;
  bool get _canWrite => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'expenses.write');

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
        dio.get<Map<String, dynamic>>(
          '/api/expenses/summary',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        ),
        dio.get<Map<String, dynamic>>(
          '/api/expenses',
          queryParameters: {
            'page': page,
            'pageSize': _pageSize,
            if (_search.text.trim().isNotEmpty) 'search': _search.text.trim(),
          },
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        ),
      ]);

      final listData = responses[1].data ?? const {};
      final list = (listData['items'] as List?) ?? const [];

      setState(() {
        _summary = responses[0].data ?? const {};
        _items = list
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _page = _toInt(listData['page']).clamp(1, 1 << 30);
        _total = _toInt(listData['total']);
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
    if (!_canWrite) return;
    final isEdit = current != null;
    final date =
        TextEditingController(text: (current?['dateRaw'] ?? '').toString());
    final category =
        TextEditingController(text: (current?['category'] ?? '').toString());
    final item =
        TextEditingController(text: (current?['item'] ?? '').toString());
    final vendor =
        TextEditingController(text: (current?['vendor'] ?? '').toString());
    final amount =
        TextEditingController(text: (current?['amountRaw'] ?? '').toString());

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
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
              Text(isEdit ? 'Edit Expense' : 'Add Expense',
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
              TextField(
                  controller: category,
                  decoration: const InputDecoration(labelText: 'Category')),
              const SizedBox(height: 8),
              TextField(
                  controller: item,
                  decoration: const InputDecoration(labelText: 'Item')),
              const SizedBox(height: 8),
              TextField(
                  controller: vendor,
                  decoration: const InputDecoration(labelText: 'Vendor')),
              const SizedBox(height: 8),
              TextField(
                controller: amount,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Amount'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _saving
                    ? null
                    : () async {
                        final token = ref.read(authControllerProvider).token;
                        if (token == null || token.isEmpty) return;
                        final amountValue =
                            double.tryParse(amount.text.trim()) ?? 0;
                        if (date.text.trim().isEmpty ||
                            category.text.trim().isEmpty ||
                            item.text.trim().isEmpty ||
                            vendor.text.trim().isEmpty ||
                            amountValue <= 0) {
                          if (!ctx.mounted) return;
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                                content: Text(
                                    'Fill all required fields with valid values.')),
                          );
                          return;
                        }

                        setState(() => _saving = true);
                        try {
                          final dio = ref.read(dioProvider);
                          final body = {
                            'date': date.text.trim(),
                            'category': category.text.trim(),
                            'item': item.text.trim(),
                            'vendor': vendor.text.trim(),
                            'amount': amountValue,
                          };
                          if (isEdit) {
                            await dio.put(
                              '/api/expenses/${current['id']}',
                              data: body,
                              options: Options(
                                  headers: {'Authorization': 'Bearer $token'}),
                            );
                          } else {
                            await dio.post(
                              '/api/expenses',
                              data: body,
                              options: Options(
                                  headers: {'Authorization': 'Bearer $token'}),
                            );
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
                child: Text(isEdit ? 'Save Changes' : 'Create Expense'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) await _load(page: _page);
  }

  Future<void> _delete(Map<String, dynamic> row) async {
    if (!_canWrite) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Expense'),
        content: Text('Delete expense ${row['item'] ?? ''}?'),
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
      await dio.delete(
        '/api/expenses/${row['id']}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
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
      title: 'Expenses',
      activePath: '/expenses',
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
                      Expanded(
                        child: TextField(
                          controller: _search,
                          decoration: const InputDecoration(
                              hintText: 'Search expenses',
                              prefixIcon: Icon(Icons.search)),
                          onSubmitted: (_) => _load(page: 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                          onPressed: _canWrite ? () => _openForm() : null,
                          icon: const Icon(Icons.add),
                          label: const Text('Add')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Text(_error!,
                        style: const TextStyle(color: AppTheme.danger)),
                  ..._items.map((row) => Card(
                        child: ListTile(
                          title: Text('${row['category']} • ${row['item']}'),
                          subtitle: Text('${row['date']} • ${row['vendor']}'),
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text((row['amount'] ?? '').toString(),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.green)),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                      onPressed: _saving || !_canWrite
                                          ? null
                                          : () => _openForm(current: row),
                                      icon: const Icon(Icons.edit_outlined)),
                                  IconButton(
                                      onPressed: _saving || !_canWrite
                                          ? null
                                          : () => _delete(row),
                                      icon: const Icon(Icons.delete_outline)),
                                ],
                              ),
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
            const Text('Expense Snapshot',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Total (month): Ksh ${_fmt(summary['totalExpenses'])}'),
            Text('Daily average: Ksh ${_fmt(summary['dailyAverage'])}'),
            Text(
                'Largest category: ${summary['largestCategory'] ?? '-'} (Ksh ${_fmt(summary['largestAmount'])})'),
          ],
        ),
      ),
    );
  }

  static String _fmt(Object? v) =>
      (v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0)
          .toStringAsFixed(2);
}
