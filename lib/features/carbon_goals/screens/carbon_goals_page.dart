import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../auth/login_page.dart';
import '../../daily_intake/screens/daily_intake_page.dart';
import '../services/carbon_goals_api.dart';

class CarbonGoalsPage extends StatefulWidget {
  const CarbonGoalsPage({super.key});

  @override
  State<CarbonGoalsPage> createState() => _CarbonGoalsPageState();
}

class _CarbonGoalsPageState extends State<CarbonGoalsPage> {
  final _api = CarbonGoalsApi();
  final _form = GlobalKey<FormState>();
  Future<Map<String, dynamic>>? _summary;
  String _target = '';
  String? _error;
  bool _editing = false;
  bool _busy = false;

  void _load(Map<String, String> headers) {
    setState(() {
      _summary = _api.fetchSummary(headers);
    });
  }

  Future<void> _save(Map<String, String> headers) async {
    if (!_form.currentState!.validate()) return;
    _form.currentState!.save();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final summary = await _api.saveGoal(headers, _target);
      if (mounted) {
        setState(() {
          _editing = false;
          _summary = Future.value(summary);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete(Map<String, String> headers) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus target emisi ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus target'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _api.deleteGoal(headers);
      if (mounted) {
        setState(() {
          _summary = _api.fetchSummary(headers);
        });
      }
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    if (!auth.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('Target Emisi Karbon')),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(
              'Kenali jejak karbon dari makananmu.',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            const Text(
              'Tetapkan batas emisi harian, lalu pantau emisi dari makanan yang kamu catat. Masuk untuk menyimpan target dan melihat progres pribadimu.',
            ),
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const LoginPage()),
                ),
                child: const Text('Masuk'),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cara kerja target emisi',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(color: AppColors.ink),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      '1. Tentukan batas emisi makanan per hari dalam kg CO₂e.\n'
                      '2. Catat makananmu di Daily Intake Tracker.\n'
                      '3. Lihat total emisi hari ini dibandingkan targetmu.',
                      style: TextStyle(color: AppColors.ink),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const DailyIntakePage(),
                        ),
                      ),
                      child: const Text('Lihat Daily Intake Tracker'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    _summary ??= _api.fetchSummary(auth.authHeaders);
    return Scaffold(
      appBar: AppBar(title: const Text('Target Emisi Karbon')),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _summary,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(snapshot.error.toString()),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => _load(auth.authHeaders),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final data = snapshot.requireData;
          final goal = data['goal'] as Map<String, dynamic>?;
          final emissions = double.parse(data['daily_emissions'].toString());
          final hasIntakeToday = data['has_intake_today'] == true;
          final target = goal == null
              ? null
              : double.parse(goal['target_emissions'].toString());
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Target Emisi Karbon',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 4),
              const Text('Pantau emisi makanan harianmu dalam kg CO₂e.'),
              const SizedBox(height: 20),
              if (_error != null) ...[
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 12),
              ],
              if (_editing)
                _goalForm(goal, auth.authHeaders)
              else if (goal == null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Belum ada target emisi. Tetapkan batas harian untuk mulai memantau progresmu.',
                      style: TextStyle(color: AppColors.ink),
                    ),
                  ),
                )
              else
                _goalCard(
                  goal,
                  emissions,
                  target!,
                  hasIntakeToday,
                  auth.authHeaders,
                ),
              const SizedBox(height: 12),
              if (!_editing)
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _editing = true;
                            _error = null;
                          }),
                    child: Text(
                      goal == null ? '+ Tetapkan target' : 'Ubah target',
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _goalCard(
    Map<String, dynamic> goal,
    double emissions,
    double target,
    bool hasIntakeToday,
    Map<String, String> headers,
  ) {
    final date = DateTime.parse(goal['created_at'].toString()).toLocal();
    final status = emissions > target
        ? 'Target emisi harian terlampaui.'
        : emissions == target
        ? 'Target emisi harian tercapai.'
        : 'Kamu masih dalam batas target harian.';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Batas harian: ${goal['target_emissions']} kg CO₂e',
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: 4),
            Text(
              'Dibuat ${date.day}/${date.month}/${date.year}',
              style: TextStyle(color: AppColors.ink),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _editing = true;
                          _error = null;
                        }),
                  child: const Text('Ubah target'),
                ),
                TextButton(
                  onPressed: _busy ? null : () => _delete(headers),
                  child: const Text('Hapus target'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!hasIntakeToday)
              const Text(
                'Belum ada konsumsi yang dicatat hari ini.',
                style: TextStyle(color: AppColors.ink),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${emissions.toStringAsFixed(2)} kg CO₂e hari ini',
                    style: const TextStyle(color: AppColors.ink),
                  ),
                  Text(
                    'dari ${goal['target_emissions']} kg CO₂e',
                    style: const TextStyle(color: AppColors.ink),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (emissions / target).clamp(0.0, 1.0),
                color: emissions > target ? AppColors.tinggi : AppColors.mid,
                backgroundColor: AppColors.secondary,
              ),
              const SizedBox(height: 8),
              Text(
                status,
                style: TextStyle(
                  color: emissions > target
                      ? AppColors.tinggi
                      : emissions == target
                      ? AppColors.sedang
                      : AppColors.mid,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _goalForm(Map<String, dynamic>? goal, Map<String, String> headers) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${goal == null ? 'Tetapkan' : 'Ubah'} target emisi harian',
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: AppColors.ink),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: ValueKey(goal?['id'] ?? 'no-goal'),
                initialValue: goal?['target_emissions']?.toString() ?? '',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Batas emisi harian (kg CO₂e)',
                  helperText:
                      'Tentukan batas maksimal emisi makananmu per hari.',
                  filled: true,
                  fillColor: AppColors.input,
                  labelStyle: const TextStyle(color: AppColors.ink),
                  helperStyle: const TextStyle(color: AppColors.muted),
                ),
                style: const TextStyle(color: AppColors.ink),
                onSaved: (value) => _target = value!.trim(),
                validator: (value) {
                  final input = value?.trim() ?? '';
                  if (input.isEmpty) return 'Target emisi wajib diisi.';
                  final amount = double.tryParse(input);
                  if (amount == null) return 'Masukkan angka yang valid.';
                  if (amount < 0.01) {
                    return 'Target harus minimal 0,01 kg CO₂e.';
                  }
                  if (!RegExp(r'^\d{1,6}(\.\d{1,2})?$').hasMatch(input)) {
                    return input.contains('.') &&
                            input.split('.').last.length > 2
                        ? 'Gunakan maksimal 2 angka di belakang koma.'
                        : 'Bagian bilangan bulat maksimal terdiri dari 6 digit.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                children: [
                  FilledButton(
                    onPressed: _busy ? null : () => _save(headers),
                    child: Text(_busy ? 'Menyimpan…' : 'Simpan target'),
                  ),
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => setState(() {
                            _editing = false;
                            _error = null;
                          }),
                    child: const Text('Batal'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
