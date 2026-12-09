import 'dart:async';

import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../auth/login_page.dart';
import '../../food_catalog/services/food_api.dart' show ApiException, FoodApi;
import '../models/eco_alternative.dart';
import '../services/eco_api.dart';
import '../widgets/eco_card.dart';
import 'eco_detail_page.dart';
import 'eco_form_page.dart';

/// Halaman forum Eco-Alternatives: saran makanan pengganti yang lebih rendah
/// karbon. Bisa dibaca tamu, sama seperti halaman web-nya.
class EcoAlternativesPage extends StatelessWidget {
  const EcoAlternativesPage({super.key, this.client});

  /// Bisa diganti saat testing; kosong berarti memakai http.Client biasa.
  final http.Client? client;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Eco-Alternatives',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
      ),
      body: _EcoListView(client: client),
    );
  }
}

class _EcoListView extends StatefulWidget {
  const _EcoListView({this.client});

  final http.Client? client;

  @override
  State<_EcoListView> createState() => _EcoListViewState();
}

class _EcoListViewState extends State<_EcoListView> {
  late final AuthService _auth;
  late final EcoApi _api;
  final _search = TextEditingController();
  Timer? _debounce;

  String _query = '';
  String _sort = 'latest';

  // Future dibuat di initState/_reload, bukan di build(), supaya server
  // tidak dipanggil ulang setiap widget digambar ulang.
  late Future<List<EcoAlternative>> _future;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthService>();
    _api = EcoApi(_auth, client: widget.client);
    _future = _api.fetchTopics(query: _query, sort: _sort);
    // Muat ulang saat login/logout supaya status upvote dan hak edit
    // mengikuti user yang aktif. State (dan klien HTTP) tetap sama, jadi
    // halaman detail yang sedang terbuka tidak ikut terputus.
    _auth.addListener(_reload);
  }

  @override
  void dispose() {
    _auth.removeListener(_reload);
    _debounce?.cancel();
    _search.dispose();
    _api.close();
    super.dispose();
  }

  void _reload() {
    // Pakai kurung kurawal: callback setState tidak boleh mengembalikan Future
    setState(() {
      _future = _api.fetchTopics(query: _query, sort: _sort);
    });
  }

  /// Tunggu user berhenti mengetik sebentar sebelum memanggil server.
  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      final query = value.trim();
      if (query == _query) return;
      _query = query;
      _reload();
    });
  }

  void _changeSort(String sort) {
    if (sort == _sort) return;
    _sort = sort;
    _reload();
  }

  /// Buka detail topik; daftar dimuat ulang saat kembali karena jumlah
  /// upvote atau balasan mungkin berubah.
  Future<void> _openDetail(EcoAlternative topic) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => EcoDetailPage(
          api: _api,
          topicId: topic.id,
          client: widget.client,
        ),
      ),
    );
    if (mounted) _reload();
  }

  /// Tamu diarahkan ke login dulu; yang sudah login langsung ke form.
  Future<void> _openCreate() async {
    if (!_auth.isLoggedIn) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const LoginPage()),
      );
      return;
    }
    final created = await Navigator.push<EcoAlternative>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EcoFormPage(api: _api, foodApi: FoodApi(client: widget.client)),
      ),
    );
    if (created == null || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Topik berhasil dibuat')));
    // Tampilkan dari yang terbaru supaya topik baru langsung terlihat.
    _search.clear();
    _query = '';
    _sort = 'latest';
    _reload();
  }

  Future<void> _onRefresh() async {
    _reload();
    try {
      await _future;
    } on ApiException {
      // Kesalahan ditampilkan oleh FutureBuilder, bukan di sini.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openCreate,
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
        icon: const Icon(Icons.add),
        label: const Text('Buat topik'),
      ),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: FutureBuilder<List<EcoAlternative>>(
                future: _future,
                builder: _buildBody,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Bagikan dan temukan saran makanan pengganti yang lebih rendah karbon.',
            style: TextStyle(color: AppColors.text),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('eco-search'),
            controller: _search,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: AppColors.bg),
            decoration: const InputDecoration(
              hintText: 'Cari topik atau makanan',
              prefixIcon: Icon(Icons.search, color: AppColors.bg),
              filled: true,
              fillColor: AppColors.text,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(24)),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final entry in ecoSortChoices.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _sort == entry.key,
                  showCheckmark: false,
                  selectedColor: AppColors.box,
                  backgroundColor: AppColors.secondary,
                  labelStyle: TextStyle(
                    color: _sort == entry.key ? AppColors.bg : AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => _changeSort(entry.key),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<List<EcoAlternative>> snapshot,
  ) {
    if (snapshot.connectionState != ConnectionState.done) {
      return _scrollable(const CircularProgressIndicator(color: AppColors.box));
    }

    if (snapshot.hasError) {
      final error = snapshot.error;
      final message = error is ApiException
          ? error.message
          : 'Terjadi kesalahan tak terduga.';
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

    final topics = snapshot.requireData;
    if (topics.isEmpty) {
      return _scrollable(
        Text(
          _query.isEmpty
              ? 'Belum ada topik. Jadilah yang pertama berbagi saran!'
              : 'Tidak ada topik yang cocok dengan "$_query".',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.text),
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      // Ruang bawah supaya kartu terakhir tidak tertutup tombol mengambang
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: topics.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) => EcoCard(
        topic: topics[index],
        onTap: () => _openDetail(topics[index]),
      ),
    );
  }

  /// Membungkus pesan agar RefreshIndicator tetap bisa ditarik.
  Widget _scrollable(Widget child) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(
          height: 280,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: child,
            ),
          ),
        ),
      ],
    );
  }
}
