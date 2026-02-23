import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  bool _saving = false;
  String? _error;
  Map<String, dynamic> _stats = const {};
  List<Map<String, dynamic>> _items = const [];
  int _page = 1;
  int _total = 0;
  static const _pageSize = 20;
  bool get _canManage => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'users.manage');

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
          '/api/users/stats',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        ),
        dio.get<Map<String, dynamic>>(
          '/api/users',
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
        _stats = responses[0].data ?? const {};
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
    if (!_canManage) return;
    final isEdit = current != null;
    final name =
        TextEditingController(text: (current?['name'] ?? '').toString());
    final email =
        TextEditingController(text: (current?['email'] ?? '').toString());
    final phone =
        TextEditingController(text: (current?['phone'] ?? '').toString());
    final password = TextEditingController();
    String role = _normalizeRole((current?['role'] ?? 'worker').toString());
    String status = (current?['status'] ?? 'active').toString().toLowerCase();
    bool showPassword = false;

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
                  Text(isEdit ? 'Edit User' : 'Add User',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  TextField(
                      controller: name,
                      decoration: const InputDecoration(labelText: 'Name')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: email,
                      decoration: const InputDecoration(labelText: 'Email')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: phone,
                      decoration:
                          const InputDecoration(labelText: 'Phone (+254...)')),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: role,
                    items: const [
                      DropdownMenuItem(value: 'owner', child: Text('owner')),
                      DropdownMenuItem(
                          value: 'manager', child: Text('manager')),
                      DropdownMenuItem(value: 'worker', child: Text('worker')),
                      DropdownMenuItem(
                          value: 'veterinarian', child: Text('veterinarian')),
                    ],
                    onChanged: (v) => setInner(() => role = v ?? 'worker'),
                    decoration: const InputDecoration(labelText: 'Role'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    items: const [
                      DropdownMenuItem(value: 'active', child: Text('active')),
                      DropdownMenuItem(
                          value: 'inactive', child: Text('inactive')),
                    ],
                    onChanged: (v) => setInner(() => status = v ?? 'active'),
                    decoration: const InputDecoration(labelText: 'Status'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: password,
                    obscureText: !showPassword,
                    decoration: InputDecoration(
                      labelText:
                          isEdit ? 'New Password (optional)' : 'Password',
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setInner(() => showPassword = !showPassword),
                        icon: Icon(showPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _saving
                        ? null
                        : () async {
                            final token =
                                ref.read(authControllerProvider).token;
                            if (token == null || token.isEmpty) return;

                            final emailValue = email.text.trim();
                            if (name.text.trim().isEmpty ||
                                emailValue.isEmpty ||
                                !emailValue.contains('@') ||
                                (!isEdit && password.text.trim().length < 6) ||
                                (isEdit &&
                                    password.text.trim().isNotEmpty &&
                                    password.text.trim().length < 6)) {
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Please provide valid user data.')),
                              );
                              return;
                            }

                            setState(() => _saving = true);
                            try {
                              final dio = ref.read(dioProvider);
                              final body = {
                                'name': name.text.trim(),
                                'email': emailValue,
                                'phone': _normalizePhone(phone.text.trim()),
                                'role': role,
                                'status': status,
                                if (password.text.trim().isNotEmpty)
                                  'password': password.text.trim(),
                              };
                              if (isEdit) {
                                await dio.put(
                                  '/api/users/${current['id']}',
                                  data: body,
                                  options: Options(headers: {
                                    'Authorization': 'Bearer $token'
                                  }),
                                );
                              } else {
                                await dio.post(
                                  '/api/users',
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
                    child: Text(isEdit ? 'Save Changes' : 'Create User'),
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
        title: const Text('Delete User'),
        content: Text('Delete user ${row['name'] ?? ''}?'),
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
        '/api/users/${row['id']}',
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
      title: 'Users',
      activePath: '/users',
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
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _search,
                          decoration: const InputDecoration(
                              hintText: 'Search users',
                              prefixIcon: Icon(Icons.search)),
                          onSubmitted: (_) => _load(page: 1),
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                          onPressed: _canManage ? () => _openForm() : null,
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
                          leading: CircleAvatar(
                              child: Text((row['initials'] ?? 'U').toString())),
                          title: Text((row['name'] ?? '').toString()),
                          subtitle: Text('${row['role']} • ${row['email']}'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text((row['status'] ?? '').toString(),
                                  style: const TextStyle(
                                      fontSize: 12, color: AppTheme.muted)),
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

  static String _normalizeRole(String role) {
    final v = role.toLowerCase().trim();
    switch (v) {
      case 'owner':
      case 'manager':
      case 'worker':
      case 'veterinarian':
        return v;
      default:
        return 'worker';
    }
  }

  static String _normalizePhone(String phone) {
    final cleaned = phone.replaceAll(' ', '');
    if (cleaned.startsWith('0')) return '+254${cleaned.substring(1)}';
    if (cleaned.startsWith('254')) return '+$cleaned';
    return cleaned;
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
            const Text('Team Snapshot',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('Total staff: ${stats['totalStaff'] ?? 0}'),
            Text('Active users: ${stats['activeUsers'] ?? 0}'),
            Text('Managers: ${stats['managers'] ?? 0}'),
            Text('Veterinarians: ${stats['veterinarians'] ?? 0}'),
          ],
        ),
      ),
    );
  }
}
