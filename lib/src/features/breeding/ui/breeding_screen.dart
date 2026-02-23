import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:farmpro_mobile/src/core/auth/permissions.dart';
import 'package:farmpro_mobile/src/core/network/api_client.dart';
import 'package:farmpro_mobile/src/core/theme/app_theme.dart';
import 'package:farmpro_mobile/src/core/ui/app_scaffold.dart';
import 'package:farmpro_mobile/src/core/ui/date_input.dart';
import 'package:farmpro_mobile/src/features/auth/state/auth_controller.dart';

class BreedingScreen extends ConsumerStatefulWidget {
  const BreedingScreen({super.key});

  @override
  ConsumerState<BreedingScreen> createState() => _BreedingScreenState();
}

class _BreedingScreenState extends ConsumerState<BreedingScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;

  List<Map<String, dynamic>> _mammal = const [];
  List<Map<String, dynamic>> _poultry = const [];
  List<Map<String, dynamic>> _births = const [];
  List<String> _animalTags = const [];
  bool get _canWrite => hasActionAccess(
      ref.read(authControllerProvider).user?.role ?? '', 'breeding.write');

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  Future<void> _load() async {
    final token = ref.read(authControllerProvider).token;
    if (token == null || token.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final dio = ref.read(dioProvider);
      final responses = await Future.wait([
        dio.get('/api/breeding/active',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get('/api/breeding/poultry/active',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get('/api/breeding/births',
            options: Options(headers: {'Authorization': 'Bearer $token'})),
        dio.get('/api/animals',
            queryParameters: {'page': 1, 'pageSize': 400},
            options: Options(headers: {'Authorization': 'Bearer $token'})),
      ]);

      final animalsPayload = responses[3].data;
      final animals = _extractItems(animalsPayload);

      setState(() {
        _mammal = _extractItems(responses[0].data);
        _poultry = _extractItems(responses[1].data);
        _births = _extractItems(responses[2].data);
        _animalTags = animals
            .where(
                (a) => (a['status'] ?? '').toString().toLowerCase() == 'active')
            .map((a) => (a['tagId'] ?? '').toString())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
        _loading = false;
      });
    } on DioException catch (e) {
      setState(() {
        _loading = false;
        _error = _errorFromDio(e);
      });
    }
  }

  Future<void> _openCreateSelector() async {
    if (!_canWrite) return;
    final type = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Breeding Record'),
        content: const Text('Choose record type.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, 'mammal'),
              child: const Text('Mammal')),
          TextButton(
              onPressed: () => Navigator.pop(context, 'poultry'),
              child: const Text('Poultry')),
        ],
      ),
    );
    if (!mounted || type == null) return;
    if (type == 'poultry') {
      await _openPoultryForm();
    } else {
      await _openMammalForm();
    }
  }

  Future<void> _openMammalForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final isEdit = current != null;
    String motherTag = (current?['mother'] ?? '').toString();
    String fatherTag = (current?['father'] ?? '').toString();
    final species =
        TextEditingController(text: (current?['animal'] ?? '').toString());
    final breedingDate = TextEditingController(
        text: _toIsoDate((current?['breedDate'] ?? '').toString()));
    final heatDate = TextEditingController(
        text: _toIsoDate((current?['heatDate'] ?? '').toString()));
    final aiDate = TextEditingController(
        text: _toIsoDate((current?['aiDate'] ?? '').toString()));
    String aiSource = (current?['aiSource'] ?? '').toString();
    final aiName =
        TextEditingController(text: (current?['aiName'] ?? '').toString());
    final aiCode =
        TextEditingController(text: (current?['aiCode'] ?? '').toString());
    bool onHeat = (current?['onHeat'] ?? false) == true;
    final expectedBirthDate = TextEditingController(
        text: _toIsoDate((current?['expected'] ?? '').toString()));
    final notes =
        TextEditingController(text: (current?['notes'] ?? '').toString());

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
                  Text(isEdit ? 'Edit Mammal Breeding' : 'Add Mammal Breeding',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: motherTag.isEmpty ? null : motherTag,
                    items: _animalTags
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(growable: false),
                    onChanged: (v) => setInner(() => motherTag = v ?? ''),
                    decoration: const InputDecoration(labelText: 'Mother tag'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: fatherTag.isEmpty ? null : fatherTag,
                    items: _animalTags
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(growable: false),
                    onChanged: (v) => setInner(() => fatherTag = v ?? ''),
                    decoration: const InputDecoration(
                        labelText:
                            'Father tag (required for natural/internal AI)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                      controller: species,
                      decoration: const InputDecoration(labelText: 'Species')),
                  const SizedBox(height: 8),
                  TextField(
                    controller: breedingDate,
                    readOnly: true,
                    onTap: () => pickDateIntoController(ctx, breedingDate),
                    decoration: dateInputDecoration('Breeding date'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: heatDate,
                    readOnly: true,
                    onTap: () => pickDateIntoController(ctx, heatDate),
                    decoration: dateInputDecoration('Heat date (optional)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: aiDate,
                    readOnly: true,
                    onTap: () => pickDateIntoController(ctx, aiDate),
                    decoration: dateInputDecoration('AI date (optional)'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: aiSource.isEmpty ? null : aiSource,
                    items: const [
                      DropdownMenuItem(
                          value: 'natural', child: Text('natural')),
                      DropdownMenuItem(
                          value: 'internal', child: Text('internal')),
                      DropdownMenuItem(
                          value: 'external', child: Text('external')),
                    ],
                    onChanged: (v) => setInner(() => aiSource = v ?? ''),
                    decoration: const InputDecoration(
                        labelText: 'AI source (optional)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                      controller: aiName,
                      decoration: const InputDecoration(
                          labelText: 'AI sire name (optional)')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: aiCode,
                      decoration: const InputDecoration(
                          labelText: 'AI sire code (optional)')),
                  SwitchListTile(
                    value: onHeat,
                    onChanged: (v) => setInner(() => onHeat = v),
                    title: const Text('On heat'),
                    contentPadding: EdgeInsets.zero,
                  ),
                  TextField(
                    controller: expectedBirthDate,
                    readOnly: true,
                    onTap: () => pickDateIntoController(ctx, expectedBirthDate),
                    decoration:
                        dateInputDecoration('Expected birth date (optional)'),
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
                            final token =
                                ref.read(authControllerProvider).token;
                            if (token == null || token.isEmpty) return;

                            final breedDateValue = breedingDate.text.trim();
                            final source = aiSource.trim().toLowerCase();
                            final needsFather = source.isEmpty ||
                                source == 'internal' ||
                                source == 'natural';
                            if (motherTag.trim().isEmpty ||
                                species.text.trim().isEmpty ||
                                breedDateValue.isEmpty ||
                                (needsFather && fatherTag.trim().isEmpty) ||
                                motherTag.trim().toUpperCase() ==
                                    fatherTag.trim().toUpperCase()) {
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Please provide valid breeding data.')),
                              );
                              return;
                            }

                            setState(() => _saving = true);
                            try {
                              final dio = ref.read(dioProvider);
                              final body = {
                                'motherTagId': motherTag.trim().toUpperCase(),
                                'fatherTagId': fatherTag.trim().toUpperCase(),
                                'species': species.text.trim(),
                                'breedingDate': breedDateValue,
                                'heatDate': heatDate.text.trim(),
                                'aiDate': aiDate.text.trim(),
                                'aiSireSource': source,
                                'aiSireName': aiName.text.trim(),
                                'aiSireCode': aiCode.text.trim(),
                                'onHeat': onHeat,
                                'expectedBirthDate':
                                    expectedBirthDate.text.trim(),
                                'notes': notes.text.trim(),
                              };

                              if (isEdit) {
                                await dio.put('/api/breeding/${current['id']}',
                                    data: body,
                                    options: Options(headers: {
                                      'Authorization': 'Bearer $token'
                                    }));
                              } else {
                                await dio.post('/api/breeding',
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
                    child: Text(isEdit ? 'Save Changes' : 'Create Record'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) await _load();
  }

  Future<void> _openPoultryForm({Map<String, dynamic>? current}) async {
    if (!_canWrite) return;
    final isEdit = current != null;
    String henTag = (current?['hen'] ?? '').toString();
    String roosterTag = (current?['rooster'] ?? '').toString();
    final species =
        TextEditingController(text: (current?['species'] ?? '').toString());
    final eggSetDate = TextEditingController(
        text: _toIsoDate((current?['eggSetDate'] ?? '').toString()));
    final hatchDate = TextEditingController(
        text: _toIsoDate((current?['hatchDate'] ?? '').toString()));
    final eggsSet =
        TextEditingController(text: (current?['eggsSet'] ?? 0).toString());
    final chicksHatched = TextEditingController(
        text: (current?['chicksHatched'] ?? 0).toString());
    final notes =
        TextEditingController(text: (current?['notes'] ?? '').toString());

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
                  Text(
                      isEdit ? 'Edit Poultry Breeding' : 'Add Poultry Breeding',
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: henTag.isEmpty ? null : henTag,
                    items: _animalTags
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(growable: false),
                    onChanged: (v) => setInner(() => henTag = v ?? ''),
                    decoration: const InputDecoration(labelText: 'Hen tag'),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: roosterTag.isEmpty ? null : roosterTag,
                    items: _animalTags
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(growable: false),
                    onChanged: (v) => setInner(() => roosterTag = v ?? ''),
                    decoration: const InputDecoration(
                        labelText: 'Rooster tag (optional)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                      controller: species,
                      decoration: const InputDecoration(labelText: 'Species')),
                  const SizedBox(height: 8),
                  TextField(
                    controller: eggSetDate,
                    readOnly: true,
                    onTap: () => pickDateIntoController(ctx, eggSetDate),
                    decoration: dateInputDecoration('Egg set date'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: hatchDate,
                    readOnly: true,
                    onTap: () => pickDateIntoController(ctx, hatchDate),
                    decoration: dateInputDecoration('Hatch date (optional)'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                      controller: eggsSet,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Eggs set')),
                  const SizedBox(height: 8),
                  TextField(
                      controller: chicksHatched,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'Chicks hatched')),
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
                            final token =
                                ref.read(authControllerProvider).token;
                            if (token == null || token.isEmpty) return;
                            final eggs =
                                int.tryParse(eggsSet.text.trim()) ?? -1;
                            final chicks =
                                int.tryParse(chicksHatched.text.trim()) ?? -1;
                            if (henTag.trim().isEmpty ||
                                species.text.trim().isEmpty ||
                                eggSetDate.text.trim().isEmpty ||
                                eggs < 0 ||
                                chicks < 0) {
                              if (!ctx.mounted) return;
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                    content: Text(
                                        'Please provide valid poultry breeding data.')),
                              );
                              return;
                            }

                            setState(() => _saving = true);
                            try {
                              final dio = ref.read(dioProvider);
                              final body = {
                                'motherTagId': henTag.trim().toUpperCase(),
                                'fatherTagId': roosterTag.trim().toUpperCase(),
                                'species': species.text.trim(),
                                'eggSetDate': eggSetDate.text.trim(),
                                'hatchDate': hatchDate.text.trim(),
                                'eggsSet': eggs,
                                'chicksHatched': chicks,
                                'notes': notes.text.trim(),
                              };
                              if (isEdit) {
                                await dio.put(
                                    '/api/breeding/poultry/${current['id']}',
                                    data: body,
                                    options: Options(headers: {
                                      'Authorization': 'Bearer $token'
                                    }));
                              } else {
                                await dio.post('/api/breeding/poultry',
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
                    child: Text(isEdit ? 'Save Changes' : 'Create Batch'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    if (saved == true) await _load();
  }

  Future<void> _recordBirth(Map<String, dynamic> row) async {
    if (!_canWrite) return;
    final date = TextEditingController(
        text: DateTime.now().toIso8601String().substring(0, 10));
    final count = TextEditingController(text: '1');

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
              const Text('Record Birth',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              TextField(
                controller: date,
                readOnly: true,
                onTap: () => pickDateIntoController(ctx, date),
                decoration: dateInputDecoration('Actual birth date'),
              ),
              const SizedBox(height: 8),
              TextField(
                  controller: count,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Offspring count')),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () async {
                  final token = ref.read(authControllerProvider).token;
                  if (token == null || token.isEmpty) return;
                  final offspring = int.tryParse(count.text.trim()) ?? -1;
                  if (date.text.trim().isEmpty || offspring < 0) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(content: Text('Invalid birth data.')),
                    );
                    return;
                  }

                  try {
                    final dio = ref.read(dioProvider);
                    await dio.post(
                      '/api/breeding/${row['id']}/birth',
                      data: {
                        'actualBirthDate': date.text.trim(),
                        'offspringCount': offspring
                      },
                      options:
                          Options(headers: {'Authorization': 'Bearer $token'}),
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } on DioException catch (e) {
                    if (!ctx.mounted) return;
                    ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(_errorFromDio(e))));
                  }
                },
                child: const Text('Record'),
              ),
            ],
          ),
        ),
      ),
    );

    if (saved == true) await _load();
  }

  Future<void> _delete(
      {required Map<String, dynamic> row, required bool poultry}) async {
    if (!_canWrite) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Record'),
        content: const Text('Delete this breeding record?'),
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
        poultry
            ? '/api/breeding/poultry/${row['id']}'
            : '/api/breeding/${row['id']}',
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
      title: 'Breeding',
      activePath: '/breeding',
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
                  FilledButton.icon(
                      onPressed: _canWrite ? _openCreateSelector : null,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Breeding Record')),
                  const SizedBox(height: 10),
                  if (_error != null)
                    Text(_error!,
                        style: const TextStyle(color: AppTheme.danger)),
                  const Text('Mammal Breeding',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (_mammal.isEmpty)
                    const Card(
                        child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('No active mammal breeding records.'))),
                  ..._mammal.map((row) => Card(
                        child: ListTile(
                          title: Text(
                              '${row['mother']} / ${row['father']} • ${row['animal']}'),
                          subtitle: Text(
                              'Breed: ${row['breedDate']} | Expected: ${row['expected']} | On heat: ${row['onHeat']}'),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                  onPressed:
                                      _saving ? null : () => _recordBirth(row),
                                  icon: const Icon(Icons.child_care_outlined)),
                              IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _openMammalForm(current: row),
                                  icon: const Icon(Icons.edit_outlined)),
                              IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _delete(row: row, poultry: false),
                                  icon: const Icon(Icons.delete_outline)),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 12),
                  const Text('Poultry Breeding',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (_poultry.isEmpty)
                    const Card(
                        child: Padding(
                            padding: EdgeInsets.all(12),
                            child:
                                Text('No active poultry breeding batches.'))),
                  ..._poultry.map((row) => Card(
                        child: ListTile(
                          title: Text(
                              '${row['hen']} / ${row['rooster']} • ${row['species']}'),
                          subtitle: Text(
                              'Egg set: ${row['eggSetDate']} | Hatch: ${row['hatchDate']} | Eggs: ${row['eggsSet']}'),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _openPoultryForm(current: row),
                                  icon: const Icon(Icons.edit_outlined)),
                              IconButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _delete(row: row, poultry: true),
                                  icon: const Icon(Icons.delete_outline)),
                            ],
                          ),
                        ),
                      )),
                  const SizedBox(height: 12),
                  const Text('Recent Births',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  if (_births.isEmpty)
                    const Card(
                        child: Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('No recent birth records.'))),
                  ..._births.map((row) => Card(
                        child: ListTile(
                          title: Text('${row['mother']} • ${row['type']}'),
                          subtitle: Text(
                              'Date: ${row['date']} | Offspring: ${row['offspring']} | Health: ${row['health']}'),
                        ),
                      )),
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

  String _toIsoDate(String input) {
    final v = input.trim();
    if (v.isEmpty) return '';
    final slash = RegExp(r'^(\d{2})/(\d{2})/(\d{4})$').firstMatch(v);
    if (slash != null) {
      return '${slash.group(3)}-${slash.group(2)}-${slash.group(1)}';
    }
    if (RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v)) return v;
    return '';
  }

  String _errorFromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map && data['error'] != null) return data['error'].toString();
    return e.message ?? 'Request failed';
  }
}
