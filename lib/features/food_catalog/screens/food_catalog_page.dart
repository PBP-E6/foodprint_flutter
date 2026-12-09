import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../models/food_item.dart';
import '../services/food_api.dart';
import '../services/food_admin_api.dart';
import '../widgets/food_card.dart';
import 'food_form_page.dart';

const int _pageSize = 12;

/// Halaman Food Catalog: cari (debounce 300 ms), filter kategori, pagination.
class FoodCatalogPage extends StatefulWidget {
  const FoodCatalogPage({super.key});

  @override
  State<FoodCatalogPage> createState() => _FoodCatalogPageState();
}

class _FoodCatalogPageState extends State<FoodCatalogPage> {
  final FoodApi _api = FoodApi();
  final TextEditingController _search = TextEditingController();
  Timer? _debounce;

  String _category = '';
  int _page = 1;

  late Future<FoodPage> _future;
  late final Future<List<FoodCategory>> _categoriesFuture;

  @override
  void initState() {
    super.initState();
    _future = _load();
    _categoriesFuture = _api.fetchCategories();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _api.close();
    super.dispose();
  }

  Future<FoodPage> _load() => _api.fetchFoods(
    query: _search.text.trim(),
    category: _category,
    page: _page,
    pageSize: _pageSize,
  );

  void _reload({bool resetPage = true}) {
    setState(() {
      if (resetPage) _page = 1;
      _future = _load();
    });
  }

  void _goTo(int page) {
    _page = page;
    _reload(resetPage: false);
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _reload);
  }

  Future<void> _onRefresh() async {
    _reload(resetPage: false);
    try {
      await _future;
    } on ApiException {
      // Kesalahan ditampilkan oleh FutureBuilder.
    }
  }

  Future<void> _confirmDelete(FoodItem item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bg,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: const Text(
          'Hapus Makanan?',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 22,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          '"${item.name}" akan dihapus permanen',
          style: const TextStyle(color: AppColors.text, fontSize: 13),
        ),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.text),
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Batal',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFFF5C5C),
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;

    try {
      await FoodAdminApi(context.read<AuthService>()).delete(item.id);
      _reload();
    } on FoodAdminException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStaff = context.watch<AuthService>().isStaff;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text(
          'Food Catalog',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
      ),
      floatingActionButton: isStaff
          ? FloatingActionButton.extended(
              backgroundColor: AppColors.box,
              foregroundColor: AppColors.ink,
              onPressed: () async {
                final saved = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const FoodFormPage()),
                );
                if (saved == true) _reload();
              },
              label: const Text('+ Tambah'),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              style: const TextStyle(color: AppColors.bg),
              decoration: InputDecoration(
                hintText: 'what kind of food you want to see?',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: AppColors.text,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(50),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          _buildCategoryChips(),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _onRefresh,
              child: FutureBuilder<FoodPage>(
                future: _future,
                builder: _buildBody,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return FutureBuilder<List<FoodCategory>>(
      future: _categoriesFuture,
      builder: (context, snapshot) {
        final categories = snapshot.data ?? const <FoodCategory>[];
        final all = [
          const FoodCategory(value: '', label: 'Semua'),
          ...categories,
        ];

        return SizedBox(
          height: 48,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: all.length,
            separatorBuilder: (context, index) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final category = all[index];
              final selected = category.value == _category;

              return ChoiceChip(
                label: Text(category.label),
                selected: selected,
                showCheckmark: false,
                selectedColor: AppColors.box,
                backgroundColor: AppColors.secondary,
                labelStyle: TextStyle(
                  color: selected ? AppColors.bg : AppColors.ink,
                ),
                onSelected: (_) {
                  _category = category.value;
                  _reload();
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, AsyncSnapshot<FoodPage> snapshot) {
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
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.box,
                foregroundColor: AppColors.bg,
              ),
              onPressed: () => _reload(resetPage: false),
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
    }

    final page = snapshot.requireData;

    if (page.items.isEmpty) {
      return _scrollable(
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'Tidak ada makanan yang cocok. '
            'Coba kata kunci lain atau pilih kategori Semua.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.text),
          ),
        ),
      );
    }

    final totalPages = (page.count / _pageSize).ceil();
    final pillStyle = FilledButton.styleFrom(
      backgroundColor: AppColors.box,
      foregroundColor: AppColors.bg,
    );

    final isStaff = context.watch<AuthService>().isStaff;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${page.count} makanan ditemukan',
          style: const TextStyle(color: AppColors.text),
        ),
        const SizedBox(height: 12),
        for (final item in page.items)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: FoodCard(
              item: item,
              onEdit: isStaff
                  ? () async {
                      final saved = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => FoodFormPage(item: item),
                        ),
                      );
                      if (saved == true) _reload();
                    }
                  : null,
              onDelete: isStaff ? () => _confirmDelete(item) : null,
            ),
          ),
        Row(
          children: [
            FilledButton(
              style: pillStyle,
              onPressed: _page > 1 ? () => _goTo(_page - 1) : null,
              child: const Text('Sebelumnya'),
            ),
            Expanded(
              child: Text(
                '$_page / $totalPages',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.text),
              ),
            ),
            FilledButton(
              style: pillStyle,
              onPressed: page.hasNext ? () => _goTo(_page + 1) : null,
              child: const Text('Berikutnya'),
            ),
          ],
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
