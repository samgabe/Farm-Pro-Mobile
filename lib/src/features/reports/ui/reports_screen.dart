import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'dart:io';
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
  bool _downloading = false;
  String? _error;
  String? _downloadingReportId;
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

  Future<void> _downloadReport(String reportId, String fileName, String format) async {
    final token = ref.read(authControllerProvider).token;
    if (token == null || token.isEmpty) return;

    setState(() {
      _downloading = true;
      _downloadingReportId = reportId;
      _error = null;
    });

    try {
      final dio = ref.read(dioProvider);
      
      // Use the correct endpoint that exists in the backend
      final response = await dio.get(
        '/api/reports/$reportId/download',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 500, // Don't throw for 4xx errors
        ),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to download report. Status: ${response.statusCode}');
      }

      // Get the downloads directory
      final directory = await getDownloadsDirectory();
      if (directory == null) {
        throw Exception('Could not access downloads directory');
      }

      // Create the file with correct extension based on format
      final fileExtension = _getFileExtensionFromFormat(format);
      final fullFileName = '$fileName.$fileExtension';
      final filePath = '${directory.path}/$fullFileName';
      final file = await File(filePath).writeAsBytes(response.data);

      // Show success message with open option
      if (mounted) {
        _showDownloadSuccessDialog(file, fileName);
      }
    } on DioException catch (e) {
      String errorMessage = 'Download failed';
      if (e.response?.statusCode == 404) {
        errorMessage = 'Report not found or may have been deleted.';
      } else if (e.response?.statusCode == 403) {
        errorMessage = 'You don\'t have permission to download this report.';
      } else if (e.response?.statusCode == 401) {
        errorMessage = 'Session expired. Please login again.';
      } else if (e.response?.statusCode == 400) {
        errorMessage = 'Invalid report ID.';
      } else {
        errorMessage = e.message ?? 'Download failed';
      }
      setState(() => _error = errorMessage);
    } catch (e) {
      setState(() => _error = 'Download failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() {
          _downloading = false;
          _downloadingReportId = null;
        });
      }
    }
  }

  void _showDownloadSuccessDialog(File file, String fileName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(
              Icons.check_circle,
              color: AppTheme.green,
              size: 24,
            ),
            const SizedBox(width: 8),
            const Text('Download Complete'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Report downloaded successfully!'),
            const SizedBox(height: 8),
            Text(
              'File: ${file.path}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Tap "Open File" to view or share the report.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.of(context).pop();
              _openFile(file);
            },
            icon: const Icon(Icons.open_in_new, size: 18),
            label: const Text('Open File'),
          ),
        ],
      ),
    );
  }

  Future<void> _openFile(File file) async {
    try {
      // Check if file exists
      if (!await file.exists()) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('File not found'),
              backgroundColor: AppTheme.danger,
            ),
          );
        }
        return;
      }

      // Get file extension for MIME type
      final fileName = file.path.toLowerCase();
      String mimeType;
      
      if (fileName.endsWith('.pdf')) {
        mimeType = 'application/pdf';
      } else if (fileName.endsWith('.csv')) {
        mimeType = 'text/csv';
      } else if (fileName.endsWith('.json')) {
        mimeType = 'application/json';
      } else {
        mimeType = 'application/octet-stream';
      }

      // Use share_plus to open the file securely
      final result = await Share.shareXFiles(
        [XFile(file.path, mimeType: mimeType)],
        subject: 'FarmPro Report',
        sharePositionOrigin: Rect.zero,
      );

      // Check if user actually opened the file or just dismissed the share sheet
      if (result.status == ShareResultStatus.success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('File opened successfully'),
              backgroundColor: AppTheme.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    } catch (e) {
      // Fallback: show file location if sharing fails
      if (mounted) {
        _showFileLocationDialog(file);
      }
    }
  }

  void _showFileLocationDialog(File file) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('File Location'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your report has been saved to:'),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppTheme.border),
              ),
              child: Text(
                file.path,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'You can open this file manually using a file manager app.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  String _getFileExtensionFromFormat(String format) {
    switch (format.toLowerCase()) {
      case 'pdf':
        return 'pdf';
      case 'csv':
        return 'csv';
      case 'json':
        return 'json';
      default:
        return 'json'; // Default to JSON as backend does
    }
  }

  String _getFileExtension(String fileName) {
    final lowerFileName = fileName.toLowerCase();
    if (lowerFileName.contains('pdf')) return 'pdf';
    if (lowerFileName.contains('csv')) return 'csv';
    if (lowerFileName.contains('json')) return 'json';
    return 'pdf'; // Default to PDF
  }

  IconData _getFormatIcon(String format) {
    switch (format.toLowerCase()) {
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'csv':
        return Icons.table_chart;
      case 'json':
        return Icons.code;
      default:
        return Icons.description;
    }
  }

  Color _getFormatColor(String format) {
    switch (format.toLowerCase()) {
      case 'pdf':
        return Colors.red;
      case 'csv':
        return Colors.green;
      case 'json':
        return Colors.blue;
      default:
        return Colors.grey;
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
                  ..._reports.map((row) {
                    final reportId = '${row['id'] ?? ''}';
                    final title = (row['title'] ?? '').toString();
                    final subtitle = '${row['generated'] ?? '-'} • ${row['detail'] ?? ''}';
                    final format = (row['format'] ?? '').toString();
                    final isDownloading = _downloadingReportId == reportId;
                    
                    return Card(
                      child: InkWell(
                        onTap: isDownloading 
                            ? null 
                            : () => _downloadReport(reportId, title, format),
                        borderRadius: BorderRadius.circular(12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: AppTheme.green.withValues(alpha: 0.1),
                            child: Icon(
                              _getFormatIcon(format),
                              color: AppTheme.green,
                              size: 20,
                            ),
                          ),
                          title: Text(title),
                          subtitle: Text(subtitle),
                          trailing: isDownloading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _getFormatColor(format),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        format,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.download,
                                      color: AppTheme.green,
                                      size: 20,
                                    ),
                                  ],
                                ),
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
