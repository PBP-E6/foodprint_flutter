import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';
import '../data/custom_meal_repository.dart';
import '../data/meal_repo.dart';
import '../models/custom_meal.dart';

import 'package:foodprint_flutter/features/food_catalog/models/food_item.dart';

import '../models/meal_draft.dart';
import '../widgets/food_picker_sheet.dart';
import '../widgets/fp_button.dart';

class _RowState {
  FoodItem? food;
  final TextEditingController grams;
  _RowState({this.food, String grams = ''})
    : grams = TextEditingController(text: grams);
}

class CustomMealFormPage extends StatefulWidget {
  final int? mealId;
  const CustomMealFormPage({super.key, this.mealId});

  @override
  State<CustomMealFormPage> createState() => _CustomMealFormPageState();
}

class _CustomMealFormPageState extends State<CustomMealFormPage> {
  final _name = TextEditingController();
  final _desc = TextEditingController();
  final _image = TextEditingController();
  bool _isPublic = false;
  final List<_RowState> _rows = [_RowState()];
  List<FoodItem> _foods = [];
  List<String> _errors = [];
  bool _saving = false;
  late Future<void> _loadFuture;

  bool get _editing => widget.mealId != null;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  Future<void> _load() async {
    _foods = await mealRepo.fetchFoods();
    if (widget.mealId != null) {
      _fill(await mealRepo.fetchMeal(widget.mealId!));
    }
  }

  void _fill(CustomMeal m) {
    _name.text = m.name;
    _desc.text = m.description;
    _image.text = m.imageUrl;
    _isPublic = m.isPublic;
    for (final r in _rows) {
      r.grams.dispose();
    }
    _rows
      ..clear()
      ..addAll(
        m.items.map(
          (it) => _RowState(
            food: FoodItem(
              id: it.food,
              name: it.foodName,
              category: it.category,
              categoryLabel: it.category,
              carbonPerKg: it.carbonPerKg,
              description: '',
              imageUrl: '',
              source: 'manual',
            ),
            grams: '${it.quantityGrams}',
          ),
        ),
      );
    if (_rows.isEmpty) _rows.add(_RowState());
  }

  @override
  void dispose() {
    _name.dispose();
    _desc.dispose();
    _image.dispose();
    for (final r in _rows) {
      r.grams.dispose();
    }
    super.dispose();
  }

  double get _total {
    double total = 0;
    for (final r in _rows) {
      final grams = int.tryParse(r.grams.text) ?? 0;
      if (r.food != null && grams > 0) {
        total += grams / 1000 * r.food!.carbonPerKg;
      }
    }
    return total;
  }

  Future<void> _pickFood(_RowState r) async {
    final f = await pickFood(context, _foods);
    if (f != null && mounted) setState(() => r.food = f);
  }

  Future<void> _submit() async {
    final errors = <String>[];
    if (_name.text.trim().isEmpty) errors.add('Nama paket tidak boleh kosong.');

    final items = <MealDraftItem>[];
    final seen = <int>{};
    for (var i = 0; i < _rows.length; i++) {
      final r = _rows[i];
      final grams = int.tryParse(r.grams.text.trim());
      if (r.food == null && grams == null) continue; 
      if (r.food == null) {
        errors.add('Bahan ${i + 1}: pilih bahan makanan.');
        continue;
      }
      if (grams == null || grams < 1 || grams > 5000) {
        errors.add('Bahan ${i + 1}: jumlah harus 1 sampai 5000 gram.');
        continue;
      }
      if (!seen.add(r.food!.id)) {
        errors.add(
          'Bahan "${r.food!.name}" dipakai dua kali. Gabungkan jadi satu baris.',
        );
        continue;
      }
      items.add(MealDraftItem(r.food!.id, grams));
    }
    if (items.isEmpty && errors.isEmpty) {
      errors.add('Pilih minimal satu bahan.');
    }

    if (errors.isNotEmpty) {
      setState(() => _errors = errors);
      return;
    }

    setState(() {
      _errors = [];
      _saving = true;
    });
    try {
      final msg = await mealRepo.saveMeal(
        MealDraft(
          name: _name.text,
          description: _desc.text,
          imageUrl: _image.text,
          isPublic: _isPublic,
          items: items,
        ),
        id: widget.mealId,
      );
      if (!mounted) return;
      Navigator.pop(context, msg);
    } on MealValidationException catch (e) {
      if (mounted) setState(() => _errors = e.messages);
    } catch (e) {
      if (mounted) setState(() => _errors = [mealErrorText(e)]);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _dec(String hint, {double radius = 999}) => InputDecoration(
    hintText: hint,
    hintStyle: FpText.body(13, color: AppColors.muted),
    filled: true,
    fillColor: AppColors.input,
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(radius),
      borderSide: BorderSide.none,
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: FpText.body(13, weight: FontWeight.w800)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.box,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: FutureBuilder<void>(
              future: _loadFuture,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(
                    child: CircularProgressIndicator(color: AppColors.bg),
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
                            style: FpText.body(13),
                          ),
                          const SizedBox(height: 8),
                          FpButton(
                            'Coba lagi',
                            onPressed: () =>
                                setState(() => _loadFuture = _load()),
                          ),
                          const SizedBox(height: 8),
                          FpButton(
                            'Tutup',
                            style: FpButtonStyle.secondary,
                            onPressed: () => Navigator.pop(context),
                          ),
                        ],
                      ),
                    ),
                  );
                }
                return _form();
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _form() {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _editing ? 'Edit paket' : 'Tambah paket',
                style: FpText.title(26),
              ),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    color: AppColors.bg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.box,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (_errors.isNotEmpty) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.tinggi,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final e in _errors)
                    Text('• $e', style: FpText.body(12, color: Colors.white)),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],
          _label('Nama paket'),
          TextField(
            controller: _name,
            maxLength: 100,
            style: FpText.body(13),
            decoration: _dec('Contoh: Sarapan Hemat Karbon')
                .copyWith(counterText: ''),
          ),
          const SizedBox(height: 14),
          _label('Deskripsi'),
          TextField(
            controller: _desc,
            maxLines: 3,
            style: FpText.body(13),
            decoration: _dec('Ceritakan isi paket ini...', radius: 20),
          ),
          const SizedBox(height: 14),
          _label('Link gambar (opsional)'),
          TextField(
            controller: _image,
            keyboardType: TextInputType.url,
            style: FpText.body(13),
            decoration: _dec('https://contoh.com/foto-makanan.jpg'),
          ),
          const SizedBox(height: 14),
          _label('Isi paket'),
          for (var i = 0; i < _rows.length; i++) _ingredientRow(i),
          FpButton(
            '+ Tambah bahan',
            style: FpButtonStyle.secondary,
            compact: true,
            onPressed: () => setState(() => _rows.add(_RowState())),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.mid,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total emisi',
                  style: FpText.body(13, color: Colors.white),
                ),
                Text(
                  '${_total.toStringAsFixed(3)} kg CO₂e',
                  style: FpText.title(22, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: Checkbox(
                  value: _isPublic,
                  onChanged: (v) => setState(() => _isPublic = v ?? false),
                  activeColor: AppColors.bg,
                  checkColor: AppColors.box,
                  side: const BorderSide(color: AppColors.bg, width: 2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Bagikan ke user lain',
                style: FpText.body(13, weight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FpButton('Simpan', loading: _saving, onPressed: _submit),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FpButton(
                  'Batal',
                  style: FpButtonStyle.secondary,
                  onPressed: _saving ? null : () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _ingredientRow(int i) {
    final r = _rows[i];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => _pickFood(r),
              child: Container(
                height: 44,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppColors.input,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.food?.name ?? 'Pilih bahan...',
                        overflow: TextOverflow.ellipsis,
                        style: FpText.body(
                          13,
                          color: r.food == null
                              ? AppColors.muted
                              : AppColors.bg,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.keyboard_arrow_down,
                      color: AppColors.muted,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            height: 44,
            child: TextField(
              controller: r.grams,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              textAlign: TextAlign.center,
              style: FpText.body(13),
              decoration: _dec('gram'),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => setState(() {
              _rows.removeAt(i).grams.dispose();
              if (_rows.isEmpty) _rows.add(_RowState());
            }),
            child: Container(
              width: 30,
              height: 30,
              decoration: const BoxDecoration(
                color: AppColors.secondary,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, size: 14, color: AppColors.bg),
            ),
          ),
        ],
      ),
    );
  }
}
