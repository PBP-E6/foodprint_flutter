import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';
import '../../../shared/widgets/app_bar.dart';
import '../data/custom_meal_repository.dart';
import '../data/meal_repo.dart';
import '../models/custom_meal.dart';
import '../widgets/custom_meal_card.dart';
import '../widgets/delete_meal_dialog.dart';
import '../widgets/fp_button.dart';
import '../widgets/fp_toast.dart';
import 'custom_meal_detail_page.dart';
import 'custom_meal_form_page.dart';

class CustomMealsPage extends StatefulWidget {
  const CustomMealsPage({super.key});

  @override
  State<CustomMealsPage> createState() => _CustomMealsPageState();
}

class _CustomMealsPageState extends State<CustomMealsPage> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  String _scope = 'all';
  String _level = '';
  late Future<List<CustomMeal>> _future;

  late final AuthService _auth;
  bool _wasLoggedIn = false;

  @override
  void initState() {
    super.initState();
    _auth = context.read<AuthService>();
    _wasLoggedIn = _auth.isLoggedIn;
    _auth.addListener(_onAuthChanged);
    _load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _auth.removeListener(_onAuthChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onAuthChanged() {
    final now = _auth.isLoggedIn;
    if (now == _wasLoggedIn) return;

    _wasLoggedIn = now;

    if (!now && _scope == 'mine') {
      _scope = 'all';
    }

    if (mounted) _reload();
  }

  void _load() {
    _future = mealRepo.fetchMeals(
      q: _searchCtrl.text.trim(),
      scope: _scope,
      level: _level,
    );
  }

  void _reload() => setState(_load);

  // Pencarian otomatis dengan debounce 400 ms.
  void _onSearchChanged(String value) {
    _debounce?.cancel();

    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      _reload();
    });
  }

  Future<void> _openForm([CustomMeal? meal]) async {
    // Sama dengan web: belum login diarahkan ke halaman login.
    if (!_auth.isLoggedIn) {
      openLogin(context);
      return;
    }

    final msg = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CustomMealFormPage(mealId: meal?.id),
      ),
    );

    if (msg != null && mounted) {
      fpToast(context, msg);
      _reload();
    }
  }

  Future<void> _openDetail(int id) async {
    final msg = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => CustomMealDetailPage(mealId: id),
      ),
    );

    if (!mounted) return;

    if (msg != null) fpToast(context, msg);
    _reload(); // Detail bisa mengubah atau menghapus paket.
  }

  Future<void> _delete(CustomMeal meal) async {
    if (!await confirmDeleteMeal(context, meal.name)) return;

    try {
      await mealRepo.deleteMeal(meal.id);

      if (!mounted) return;

      fpToast(context, 'Paket "${meal.name}" dihapus.');
      _reload();
    } catch (e) {
      if (mounted) {
        fpToast(context, mealErrorText(e), error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn = context.watch<AuthService>().isLoggedIn;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const FpAppBar(title: 'Custom Meals'),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: Text(
          'Tambah paket',
          style: FpText.body(13, weight: FontWeight.w800),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Racik paket makananmu dan lihat total jejak karbonnya.',
                style: FpText.body(13, color: Colors.white),
              ),
            ),
          ),

          // Kolom pencarian.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    textInputAction: TextInputAction.search,
                    onChanged: _onSearchChanged,
                    onSubmitted: (_) {
                      _debounce?.cancel();
                      _reload();
                    },
                    style: FpText.body(13),
                    decoration: InputDecoration(
                      hintText: 'Cari paket makanan...',
                      hintStyle: FpText.body(
                        13,
                        color: AppColors.muted,
                      ),
                      prefixIcon: const Icon(
                        Icons.search,
                        color: AppColors.muted,
                        size: 20,
                      ),
                      filled: true,
                      fillColor: AppColors.input,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FpButton(
                  'Cari',
                  style: FpButtonStyle.light,
                  onPressed: () {
                    _debounce?.cancel();
                    _reload();
                  },
                ),
              ],
            ),
          ),

          _chips(isLoggedIn),

          Expanded(
            child: FutureBuilder<List<CustomMeal>>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.box,
                    ),
                  );
                }

                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            mealErrorText(snap.error!),
                            textAlign: TextAlign.center,
                            style: FpText.body(
                              13,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 8),
                          FpButton(
                            'Coba lagi',
                            style: FpButtonStyle.light,
                            onPressed: _reload,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final meals = snap.data!;

                return RefreshIndicator(
                  color: AppColors.bg,
                  backgroundColor: AppColors.box,
                  onRefresh: () async {
                    _reload();
                    try {
                      await _future;
                    } catch (_) {}
                  },
                  child: meals.isEmpty
                      ? ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 80),
                            Center(
                              child: Text(
                                'Belum ada paket yang cocok.',
                                style: FpText.body(
                                  13,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            96,
                          ),
                          itemCount: meals.length,
                          itemBuilder: (_, i) {
                            final m = meals[i];

                            return CustomMealCard(
                              meal: m,
                              onView: () => _openDetail(m.id),
                              onEdit: m.isOwner
                                  ? () => _openForm(m)
                                  : null,
                              onDelete: m.isOwner
                                  ? () => _delete(m)
                                  : null,
                            );
                          },
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _chips(bool isLoggedIn) {
    Widget chip(
      String label,
      bool selected,
      VoidCallback onTap,
    ) =>
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(
            label: Text(label),
            selected: selected,
            showCheckmark: false,
            selectedColor: AppColors.box,
            backgroundColor: AppColors.secondary,
            labelStyle: FpText.body(
              12,
              weight: FontWeight.w800,
            ),
            side: BorderSide.none,
            shape: const StadiumBorder(),
            onSelected: (_) => onTap(),
          ),
        );

    return SizedBox(
      height: 56,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.all(16),
        children: [
          chip(
            'Semua',
            _scope == 'all' && _level.isEmpty,
            () {
              _scope = 'all';
              _level = '';
              _reload();
            },
          ),

          // Seperti di web: "Punyaku" hanya untuk user yang login.
          if (isLoggedIn)
            chip('Punyaku', _scope == 'mine', () {
              _scope = 'mine';
              _reload();
            }),

          chip('Publik', _scope == 'public', () {
            _scope = 'public';
            _reload();
          }),

          for (final l in const ['rendah', 'sedang', 'tinggi'])
            chip(
              '${l[0].toUpperCase()}${l.substring(1)}',
              _level == l,
              () {
                _level = _level == l ? '' : l;
                _reload();
              },
            ),
        ],
      ),
    );
  }
}
