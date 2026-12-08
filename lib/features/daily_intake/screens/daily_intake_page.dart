import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../auth/login_page.dart';
import '../../food_catalog/services/food_api.dart' show ApiException, FoodApi;
import '../models/consumption_log.dart';
import '../services/intake_api.dart';
import '../utils/intake_dates.dart';
import '../widgets/log_tile.dart';
import 'intake_form_page.dart';

/// Halaman Daily Intake Tracker: catatan makan milik user per tanggal.
class DailyIntakePage extends StatelessWidget {
  const DailyIntakePage({super.key, this.client});

  /// Bisa diganti saat testing; kosong berarti memakai http.Client biasa.
  final http.Client? client;

  @override
  Widget build(BuildContext context) {
    final loggedIn = context.watch<AuthService>().isLoggedIn;
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Daily Intake Tracker',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
      ),
      // Catatan bersifat pribadi, jadi yang belum login diajak login dulu
      body: loggedIn ? _IntakeView(client: client) : const _LoginPrompt(),
    );
  }
}

class _LoginPrompt extends StatelessWidget {
  const _LoginPrompt();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.edit_note, size: 56, color: AppColors.box),
            const SizedBox(height: 12),
            const Text(
              'Login dulu untuk mencatat makananmu dan melihat emisi karbonnya.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const LoginPage()),
              ),
              child: const Text('Login'),
            ),
          ],
        ),
      ),
    );
  }
}

class _IntakeView extends StatefulWidget {
  const _IntakeView({this.client});

  final http.Client? client;

  @override
  State<_IntakeView> createState() => _IntakeViewState();
}

class _IntakeViewState extends State<_IntakeView> {
  late final IntakeApi _api;
  DateTime _date = DateUtils.dateOnly(DateTime.now());

  // Future dibuat di initState/_reload, bukan di build(), supaya server
  // tidak dipanggil ulang setiap widget digambar ulang.
  late Future<List<ConsumptionLog>> _future;

  @override
  void initState() {
    super.initState();
    _api = IntakeApi(context.read<AuthService>(), client: widget.client);
    _future = _api.fetchLogs(_date);
  }

  @override
  void dispose() {
    _api.close();
    super.dispose();
  }

  void _reload() {
    // Pakai kurung kurawal: callback setState tidak boleh mengembalikan Future
    setState(() {
      _future = _api.fetchLogs(_date);
    });
  }

  void _changeDate(DateTime date) {
    _date = DateUtils.dateOnly(date);
    _reload();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) _changeDate(picked);
  }

  Future<void> _onRefresh() async {
    _reload();
    try {
      await _future;
    } on ApiException {
      // Kesalahan ditampilkan oleh FutureBuilder, bukan di sini.
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Buka form tambah (log kosong) atau edit, lalu muat ulang daftar.
  Future<void> _openForm([ConsumptionLog? log]) async {
    final saved = await Navigator.push<ConsumptionLog>(
      context,
      MaterialPageRoute(
        builder: (_) => IntakeFormPage(
          api: _api,
          foodApi: FoodApi(client: widget.client),
          date: _date,
          log: log,
        ),
      ),
    );
    if (saved == null || !mounted) return;
    _showMessage(log == null ? 'Catatan berhasil ditambahkan' : 'Catatan berhasil diperbarui');
    // Pindah ke tanggal catatan yang disimpan supaya langsung terlihat
    _changeDate(saved.date);
  }

  Future<void> _confirmDelete(ConsumptionLog log) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Hapus ${log.foodName}?'),
        content: const Text('Catatan yang sudah dihapus tidak bisa dikembalikan.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFFB9472A)),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _api.deleteLog(log.id);
      if (!mounted) return;
      _showMessage('Catatan berhasil dihapus');
      _reload();
    } on ApiException catch (e) {
      if (mounted) _showMessage(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openForm,
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
        icon: const Icon(Icons.add),
        label: const Text('Tambah catatan'),
      ),
      body: Column(
        children: [
          _buildDateBar(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: FutureBuilder<List<ConsumptionLog>>(
                future: _future,
                builder: _buildBody,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Hari sebelumnya',
            color: AppColors.box,
            icon: const Icon(Icons.chevron_left),
            onPressed: () => _changeDate(_date.subtract(const Duration(days: 1))),
          ),
          Expanded(
            child: TextButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today, size: 18, color: AppColors.box),
              label: Text(
                formatLongDate(_date),
                style: const TextStyle(
                  color: AppColors.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Hari berikutnya',
            color: AppColors.box,
            icon: const Icon(Icons.chevron_right),
            onPressed: () => _changeDate(_date.add(const Duration(days: 1))),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, AsyncSnapshot<List<ConsumptionLog>> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return _scrollable(const CircularProgressIndicator(color: AppColors.box));
    }

    if (snapshot.hasError) {
      final error = snapshot.error;
      final message =
          error is ApiException ? error.message : 'Terjadi kesalahan tak terduga.';
      return _scrollable(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.text),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: _reload, child: const Text('Coba lagi')),
          ],
        ),
      );
    }

    final logs = snapshot.requireData;
    final total = logs.fold<double>(0, (sum, log) => sum + log.emission);
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      // Ruang bawah supaya kartu terakhir tidak tertutup tombol Tambah
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _SummaryCard(total: total, count: logs.length),
        const SizedBox(height: 16),
        if (logs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 32, horizontal: 24),
            child: Text(
              'Belum ada catatan makan di tanggal ini.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.text),
            ),
          ),
        for (final log in logs)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LogTile(
              log: log,
              onEdit: () => _openForm(log),
              onDelete: () => _confirmDelete(log),
            ),
          ),
      ],
    );
  }

  /// Membungkus pesan agar RefreshIndicator tetap bisa ditarik.
  Widget _scrollable(Widget child) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [SizedBox(height: 320, child: Center(child: child))],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.total, required this.count});

  final double total;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.box,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Total emisi',
              style: TextStyle(color: AppColors.secondary, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: total.toStringAsFixed(2),
                    style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900),
                  ),
                  const TextSpan(
                    text: ' kg CO₂e',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              style: const TextStyle(color: AppColors.bg),
            ),
            Text(
              '$count makanan tercatat',
              style: const TextStyle(color: AppColors.bg),
            ),
          ],
        ),
      ),
    );
  }
}
