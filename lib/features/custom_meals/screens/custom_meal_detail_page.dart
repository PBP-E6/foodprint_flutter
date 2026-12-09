import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';
import '../../../shared/widgets/app_bar.dart';
import '../data/custom_meal_repository.dart';
import '../data/meal_repo.dart';
import '../models/custom_meal.dart';
import '../widgets/bowl_illustration.dart';
import '../widgets/custom_meal_card.dart' show LevelTag;
import '../widgets/delete_meal_dialog.dart';
import '../widgets/fp_button.dart';
import '../widgets/fp_toast.dart';
import 'custom_meal_form_page.dart';

class CustomMealDetailPage extends StatefulWidget {
  final int mealId;

  const CustomMealDetailPage({super.key, required this.mealId});

  @override
  State<CustomMealDetailPage> createState() =>
      _CustomMealDetailPageState();
}

class _CustomMealDetailPageState extends State<CustomMealDetailPage> {
  late Future<CustomMeal> _future;

  @override
  void initState() {
    super.initState();
    _future = mealRepo.fetchMeal(widget.mealId);
  }

  void _refresh() {
    setState(() {
      _future = mealRepo.fetchMeal(widget.mealId);
    });
  }

  Future<void> _edit(CustomMeal meal) async {
    final msg = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CustomMealFormPage(mealId: meal.id),
      ),
    );

    if (msg != null && mounted) {
      fpToast(context, msg);
      _refresh();
    }
  }

  Future<void> _toggle(CustomMeal meal) async {
    try {
      final isPublic = await mealRepo.setPublic(
        meal.id,
        !meal.isPublic,
      );

      if (!mounted) return;

      fpToast(
        context,
        isPublic
            ? 'Paket "${meal.name}" dibagikan ke publik.'
            : 'Paket "${meal.name}" dijadikan pribadi.',
      );

      _refresh();
    } catch (e) {
      if (mounted) {
        fpToast(context, mealErrorText(e), error: true);
      }
    }
  }

  Future<void> _delete(CustomMeal meal) async {
    if (!await confirmDeleteMeal(context, meal.name)) return;

    try {
      await mealRepo.deleteMeal(meal.id);

      if (!mounted) return;

      Navigator.pop(context, 'Paket "${meal.name}" dihapus.');
    } catch (e) {
      if (mounted) {
        fpToast(context, mealErrorText(e), error: true);
      }
    }
  }

  Widget _imagePlaceholder() {
    return Container(
      color: AppColors.secondary,
      alignment: Alignment.center,
      child: const BowlIllustration(size: 100),
    );
  }

  Widget _mealImage(CustomMeal meal) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: double.infinity,
        height: 260,
        child: meal.imageUrl.isEmpty
            ? _imagePlaceholder()
            : Image.network(
                meal.imageUrl,
                fit: BoxFit.cover,
                webHtmlElementStrategy:
                    WebHtmlElementStrategy.fallback,
                loadingBuilder: (context, child, loadingProgress) {
                  if (loadingProgress == null) return child;

                  return Container(
                    color: AppColors.secondary,
                    alignment: Alignment.center,
                    child: const CircularProgressIndicator(
                      color: AppColors.box,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  debugPrint('IMAGE URL: ${meal.imageUrl}');
                  debugPrint('IMAGE ERROR: $error');

                  return _imagePlaceholder();
                },
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: const FpAppBar(title: 'Detail Paket'),
      body: FutureBuilder<CustomMeal>(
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
                      onPressed: _refresh,
                    ),
                  ],
                ),
              ),
            );
          }

          return _content(snap.data!);
        },
      ),
    );
  }

  Widget _content(CustomMeal m) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          m.name,
          style: FpText.title(36, color: Colors.white),
        ),

        const SizedBox(height: 8),

        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              'Oleh ${m.owner ?? 'login untuk melihat'}',
              style: FpText.body(13, color: Colors.white),
            ),
            LevelTag(
              label: m.levelLabel,
              color: AppColors.level(m.level),
            ),
            if (m.isPublic)
              const LevelTag(
                label: 'Publik',
                color: AppColors.publik,
              ),
          ],
        ),

        if (m.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              m.description,
              style: FpText.body(13, color: Colors.white),
            ),
          ),

        // Gambar makanan full-width.
        const SizedBox(height: 20),
        _mealImage(m),

        const SizedBox(height: 16),

        // Statistik paket.
        Row(
          children: [
            _stat(
              m.totalEmission.toStringAsFixed(2),
              'kg CO₂e total',
            ),
            const SizedBox(width: 10),
            _stat(
              '${m.totalGrams}',
              'gram total',
            ),
            const SizedBox(width: 10),
            _stat(
              '${m.itemCount}',
              'bahan',
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Isi paket.
        _itemsPanel(m),

        // Tombol khusus pemilik.
        if (m.isOwner) ...[
          const SizedBox(height: 16),

          FpButton(
            'Edit paket',
            style: FpButtonStyle.light,
            onPressed: () => _edit(m),
          ),

          const SizedBox(height: 10),

          Row(
            children: [
              Expanded(
                child: FpButton(
                  m.isPublic
                      ? 'Jadikan pribadi'
                      : 'Bagikan ke publik',
                  style: FpButtonStyle.secondary,
                  onPressed: () => _toggle(m),
                ),
              ),
              const SizedBox(width: 10),
              FpButton(
                'Hapus',
                style: FpButtonStyle.danger,
                onPressed: () => _delete(m),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        decoration: BoxDecoration(
          color: AppColors.mid,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: FpText.title(26, color: Colors.white),
            ),
            Text(
              label,
              style: FpText.body(11, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  Widget _itemsPanel(CustomMeal m) {
    final isLoggedIn = context.watch<AuthService>().isLoggedIn;
    final locked = m.items.isEmpty && !isLoggedIn;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.box,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Isi paket',
            style: FpText.title(20),
          ),

          const SizedBox(height: 6),

          if (locked) ...[
            Text(
              'Daftar bahan hanya bisa dilihat setelah login.',
              style: FpText.body(
                13,
                color: AppColors.mid,
              ),
            ),
            const SizedBox(height: 4),
            InkWell(
              onTap: () => openLogin(context),
              child: Text(
                'Login sekarang',
                style: FpText.body(
                  13,
                  weight: FontWeight.w800,
                ),
              ),
            ),
          ] else if (m.items.isEmpty)
            Text(
              'Belum ada bahan.',
              style: FpText.body(
                13,
                color: AppColors.mid,
              ),
            )
          else
            for (final it in m.items) ...[
              Divider(
                height: 1,
                color: AppColors.bg.withAlpha(64),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            it.foodName,
                            style: FpText.body(
                              14,
                              weight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            it.categoryLabel,
                            style: FpText.body(
                              11,
                              color: AppColors.mid,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${it.quantityGrams} g',
                          style: FpText.body(
                            13,
                            weight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${it.emissionKg.toStringAsFixed(3)} kg CO₂e',
                          style: FpText.body(
                            11,
                            color: AppColors.mid,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }
}
