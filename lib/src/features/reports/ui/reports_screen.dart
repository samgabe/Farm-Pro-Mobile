import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Map<String, dynamic> _stats = const {};
  List<Map<String, dynamic>> _reports = const [];
  List<Map<String, dynamic>> _receipts = const [];
  List<Map<String, dynamic>> _sales = const [];
  int _page = 1;
  int _total = 0;
  static const _pageSize = 12;

  String _dateRange = 'Last 7 days';
  String _reportType = 'Financial';
  String _format = 'PDF';
  String _selectedSaleId = '';
  bool get _canGenerate => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'reports.generate');
  bool get _canManageEtims => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'etims.manage');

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

    final dio = ref.read(dioProvider);
    try {
      final results = await Future.wait([
        dio.get<Map<String, dynamic>>('/api/reports/stats',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/reports',
            queryParameters: {'page': page, 'pageSize': _pageSize},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get('/api/etims/receipts',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get<Map<String, dynamic>>('/api/sales',
            queryParameters: {'page': 1, 'pageSize': 100},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
      ]);

      final reportPayload = results[1].data ?? const {};
      final reportItems = (reportPayload['items'] as List?) ?? const [];
      final receiptPayload = results[2].data;
      final salePayload = results[3].data ?? const {};
      final saleItems = (salePayload['items'] as List?) ?? const [];

      setState(() {
        _stats = results[0].data ?? const {};
        _reports = reportItems
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _receipts = _extractList(receiptPayload);
        _sales = saleItems
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList(growable: false);
        _selectedSaleId = _selectedSaleId.isEmpty && _sales.isNotEmpty
            ? '${_sales.first['id']}'
            : _selectedSaleId;
        _page = _toInt(reportPayload['page']).clamp(1, 1 << 30);
        _total = _toInt(reportPayload['total']);
        _loading = false;
      });
    } on DioException catch (e) {
      setState(() {
        _error = _errorFromDio(e);
        _loading = false;
      });
    }
  }

  Future<void> _generateReport() async {
    if (!_canGenerate) return;
    final token = ref.read(authControllerProvider).token;
    if (token == null || token.isEmpty) return;

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/api/reports/generate',
        data: {
          'dateRange': _dateRange,
          'reportType': _reportType,
          'format': _format
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      await _load(page: _page);
    } on DioException catch (e) {
      setState(() => _error = _errorFromDio(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _generateReceipt() async {
    if (!_canManageEtims) return;
    final token = ref.read(authControllerProvider).token;
    if (token == null || token.isEmpty) return;
    final saleId = int.tryParse(_selectedSaleId) ?? 0;
    if (saleId <= 0) {
      setState(() => _error = 'Select a valid sale first.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final dio = ref.read(dioProvider);
      await dio.post(
        '/api/etims/receipts/generate/$saleId',
        data: const {},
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
      title: 'Reports',
      activePath: '/reports',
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
                  _StatsCard(stats: _stats),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Generate Report',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: _dateRange,
                            items: const [
                              DropdownMenuItem(
                                  value: 'Last 7 days',
                                  child: Text('Last 7 days')),
                              DropdownMenuItem(
                                  value: 'Last 30 days',
                                  child: Text('Last 30 days')),
                              DropdownMenuItem(
                                  value: 'This month',
                                  child: Text('This month')),
                              DropdownMenuItem(
                                  value: 'This quarter',
                                  child: Text('This quarter')),
                            ],
                            onChanged: (v) =>
                                setState(() => _dateRange = v ?? 'Last 7 days'),
                            decoration:
                                const InputDecoration(labelText: 'Date range'),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _reportType,
                            items: const [
                              DropdownMenuItem(
                                  value: 'Financial', child: Text('Financial')),
                              DropdownMenuItem(
                                  value: 'Breeding', child: Text('Breeding')),
                              DropdownMenuItem(
                                  value: 'Feeding', child: Text('Feeding')),
                              DropdownMenuItem(
                                  value: 'Production',
                                  child: Text('Production')),
                              DropdownMenuItem(
                                  value: 'Sales', child: Text('Sales')),
                            ],
                            onChanged: (v) =>
                                setState(() => _reportType = v ?? 'Financial'),
                            decoration:
                                const InputDecoration(labelText: 'Report type'),
                          ),
                          const SizedBox(height: 8),
                          DropdownButtonFormField<String>(
                            initialValue: _format,
                            items: const [
                              DropdownMenuItem(
                                  value: 'PDF', child: Text('PDF')),
                              DropdownMenuItem(
                                  value: 'CSV', child: Text('CSV')),
                              DropdownMenuItem(
                                  value: 'JSON', child: Text('JSON')),
                            ],
                            onChanged: (v) =>
                                setState(() => _format = v ?? 'PDF'),
                            decoration:
                                const InputDecoration(labelText: 'Format'),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                              onPressed: _saving || !_canGenerate
                                  ? null
                                  : _generateReport,
                              child: const Text('Generate')),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('eTIMS Receipts',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedSaleId.isEmpty
                                ? null
                                : _selectedSaleId,
                            items: _sales
                                .map(
                                  (s) => DropdownMenuItem<String>(
                                    value: '${s['id']}',
                                    child: Text(
                                        '#${s['id']} • ${s['product']} • ${s['buyer']} • ${s['total']}'),
                                  ),
                                )
                                .toList(growable: false),
                            onChanged: (v) =>
                                setState(() => _selectedSaleId = v ?? ''),
                            decoration:
                                const InputDecoration(labelText: 'Sale'),
                          ),
                          const SizedBox(height: 10),
                          FilledButton(
                              onPressed: _saving || !_canManageEtims
                                  ? null
                                  : _generateReceipt,
                              child: const Text('Generate Receipt')),
                          if (_receipts.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text('Recent receipts: ${_receipts.length}',
                                style: const TextStyle(color: AppTheme.muted)),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Text(_error!,
                        style: const TextStyle(color: AppTheme.danger)),
                  ..._reports.map((row) => Card(
                        child: ListTile(
                          title: Text((row['title'] ?? '').toString()),
                          subtitle: Text(
                              '${row['generated'] ?? '-'} • ${row['detail'] ?? ''}'),
                          trailing: Text((row['format'] ?? '').toString()),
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

  List<Map<String, dynamic>> _extractList(Object? raw) {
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

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final Map<String, dynamic> stats;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Report Metrics',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Gross revenue: Ksh ${_fmt(stats['grossRevenue'])}'),
            Text('Net revenue: Ksh ${_fmt(stats['netRevenue'])}'),
            Text('VAT collected: Ksh ${_fmt(stats['vatCollected'])}'),
            Text('Operating costs: Ksh ${_fmt(stats['operatingCosts'])}'),
            Text('Monthly profit: Ksh ${_fmt(stats['monthlyProfit'])}'),
          ],
        ),
      ),
    );
  }

  static String _fmt(Object? v) =>
      (v is num ? v : num.tryParse(v?.toString() ?? '') ?? 0)
          .toStringAsFixed(2);
}
