import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class SalesScreen extends ConsumerStatefulWidget {
  const SalesScreen({super.key});

  @override
  ConsumerState<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends ConsumerState<SalesScreen> {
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
      ref.read(authControllerProvider).user?.role ?? '', 'sales.write');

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
          '/api/sales/summary',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        ),
        dio.get<Map<String, dynamic>>(
          '/api/sales',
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
    final product =
        TextEditingController(text: (current?['product'] ?? '').toString());
    final quantityValue = TextEditingController(
        text: (current?['quantityValue'] ?? '').toString());
    final quantityUnit = TextEditingController(
        text: (current?['quantityUnit'] ?? '').toString());
    final buyer =
        TextEditingController(text: (current?['buyer'] ?? '').toString());
    final buyerPin =
        TextEditingController(text: (current?['buyerPIN'] ?? '').toString());
    final county = TextEditingController(
        text: (current?['deliveryCounty'] ?? '').toString());
    final subcounty = TextEditingController(
        text: (current?['deliverySubcounty'] ?? '').toString());
    final pricePerUnit = TextEditingController(
        text: (current?['pricePerUnit'] ?? '').toString());
    final vatRate =
        TextEditingController(text: (current?['vatRate'] ?? '0.16').toString());
    bool vatApplicable = ((current?['vatApplicable'] ?? false) == true);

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
                  Text(isEdit ? 'Edit Sale' : 'Add Sale',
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
                      controller: product,
                      decoration: const InputDecoration(labelText: 'Product')),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                          child: TextField(
                              controller: quantityValue,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: const InputDecoration(
                                  labelText: 'Quantity'))),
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
                      controller: buyer,
                      decoration: const InputDecoration(labelText: 'Buyer')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: buyerPin,
                      decoration: const InputDecoration(
                          labelText: 'Buyer PIN (optional)')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: county,
                      decoration: const InputDecoration(
                          labelText: 'Delivery County (optional)')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: subcounty,
                      decoration: const InputDecoration(
                          labelText: 'Delivery Subcounty (optional)')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: pricePerUnit,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration:
                          const InputDecoration(labelText: 'Price per unit')),
                  SwitchListTile(
                    value: vatApplicable,
                    onChanged: (v) => setInner(() => vatApplicable = v),
                    title: const Text('VAT Applicable'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (vatApplicable)
                    TextField(
                        controller: vatRate,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration:
                            const InputDecoration(labelText: 'VAT rate (0-1)')),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final token =
                                ref.read(authControllerProvider).token;
                            if (token == null || token.isEmpty) return;

                            final qty =
                                double.tryParse(quantityValue.text.trim()) ?? 0;
                            final price =
                                double.tryParse(pricePerUnit.text.trim()) ?? 0;
                            final rate =
                                double.tryParse(vatRate.text.trim()) ?? 0;
                            if (date.text.trim().isEmpty ||
                                product.text.trim().isEmpty ||
                                quantityUnit.text.trim().isEmpty ||
                                buyer.text.trim().isEmpty ||
                                qty <= 0 ||
                                price <= 0 ||
                                (vatApplicable && (rate < 0 || rate > 1))) {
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
                                'product': product.text.trim(),
                                'quantityValue': qty,
                                'quantityUnit': quantityUnit.text.trim(),
                                'buyer': buyer.text.trim(),
                                'buyerPIN': buyerPin.text.trim(),
                                'deliveryCounty': county.text.trim(),
                                'deliverySubcounty': subcounty.text.trim(),
                                'vatApplicable': vatApplicable,
                                'vatRate': vatApplicable ? rate : 0,
                                'pricePerUnit': price,
                              };
                              if (isEdit) {
                                await dio.put(
                                  '/api/sales/${current['id']}',
                                  data: body,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }),
                                );
                              } else {
                                await dio.post(
                                  '/api/sales',
                                  data: body,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }),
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
                    child: Text(isEdit ? 'Save Changes' : 'Create Sale'),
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
    if (!_canWrite) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Sale'),
        content: Text('Delete sale ${row['product'] ?? ''}?'),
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
        '/api/sales/${row['id']}',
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
      title: 'Sales',
      activePath: '/sales',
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
                              hintText: 'Search sales',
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
                          title: Text('${row['product']} • ${row['quantity']}'),
                          subtitle: Text('${row['date']} • ${row['buyer']}'),
                          trailing: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text((row['total'] ?? '').toString(),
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
            const Text('Sales Snapshot',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Total revenue (month): Ksh ${_fmt(summary['totalRevenue'])}'),
            Text('Daily average: Ksh ${_fmt(summary['dailyAverage'])}'),
            Text(
                'Top product: ${summary['topProduct'] ?? '-'} (Ksh ${_fmt(summary['topAmount'])})'),
          ],
        ),
      ),
    );
  }

  static String _fmt(Object? v) =>
      (v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0)
          .toStringAsFixed(2);
}
