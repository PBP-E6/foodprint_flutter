import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../api/auth_service.dart';
import '../../../shared/theme/app_colors.dart';
import '../models/food_item.dart';
import '../services/food_admin_api.dart';
import '../services/food_api.dart';

class FoodFormPage extends StatefulWidget {
  const FoodFormPage({super.key, this.item});

  /// null = tambah, ada = edit.
  final FoodItem? item;

  @override
  State<FoodFormPage> createState() => _FoodFormPageState();
}

class _FoodFormPageState extends State<FoodFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final FoodAdminApi _admin;
  final FoodApi _catalog = FoodApi();

  late final TextEditingController _name;
  late final TextEditingController _carbon;
  late final TextEditingController _imageUrl;
  late final TextEditingController _description;
  final _search = TextEditingController();

  List<FoodCategory> _categories = [];
  String? _category;
  List<AgribalyseResult> _results = [];
  String? _agribalyseRef; // terisi kalau tombol "Pakai" dipakai
  bool _loadingCategories = true;
  bool _searching = false;
  bool _saving = false;

  bool get _isEdit => widget.item != null;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _admin = FoodAdminApi(context.read<AuthService>());
    _name = TextEditingController(text: item?.name ?? '');
    _description = TextEditingController(text: item?.description ?? '');
    _carbon = TextEditingController(
      text: item == null ? '' : item.carbonPerKg.toString(),
    );
    _imageUrl = TextEditingController(text: item?.imageUrl ?? '');
    _category = item?.category;
    _loadCategories();
  }

  @override
  void dispose() {
    _name.dispose();
    _carbon.dispose();
    _imageUrl.dispose();
    _search.dispose();
    _description.dispose();
    _catalog.close();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _loadCategories() async {
    try {
      final data = await _catalog.fetchCategories();
      if (!mounted) return;
      setState(() {
        _categories = data;
        _category ??= data.isNotEmpty ? data.first.value : null;
        _loadingCategories = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loadingCategories = false);
      _toast(e.message);
    }
  }

  Future<void> _searchAgribalyse() async {
    final q = _search.text.trim();
    if (q.length < 2) {
      _toast('Ketik minimal 2 huruf.');
      return;
    }
    setState(() => _searching = true);
    try {
      final data = await _admin.searchAgribalyse(q);
      if (!mounted) return;
      setState(() => _results = data);
      if (data.isEmpty) _toast('Tidak ada hasil.');
    } on FoodAdminException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _useResult(AgribalyseResult r) {
    if (r.alreadyImported) {
      _toast('Data ini sudah pernah diimpor.');
      return;
    }
    setState(() {
      _carbon.text = r.carbonPerKg.toString();
      _agribalyseRef = r.nameFr;
      _results = [];
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      'category': _category,
      'carbon_per_kg': _carbon.text.trim().replaceAll(',', '.'),
      'image_url': _imageUrl.text.trim(),
      'description': _description.text.trim(),
      if (_agribalyseRef != null) ...{
        'source': 'agribalyse', // ASUMSI: nilai enum FoodItem.Source.AGRIBALYSE
        'source_ref': _agribalyseRef,
      },
    };

    try {
      if (_isEdit) {
        await _admin.update(widget.item!.id, payload);
      } else {
        await _admin.create(payload);
      }
      if (!mounted) return;
      Navigator.pop(context, true); // true = katalog perlu dimuat ulang
    } on FoodAdminException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  InputDecoration _decoration(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: Colors.black45),
    errorStyle: const TextStyle(color: AppColors.box),
    filled: true,
    fillColor: AppColors.text,
    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(24),
      borderSide: BorderSide.none,
    ),
  );

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
    child: Text(
      text,
      style: const TextStyle(color: AppColors.text, fontSize: 12),
    ),
  );

  Widget _agribalyseBox() => Container(
    margin: const EdgeInsets.all(8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.box,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Isi emisi dari Agribalyse (opsional)',
          style: TextStyle(color: AppColors.ink, fontSize: 12),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: TextField(
                style: const TextStyle(color: AppColors.ink),
                controller: _search,
                decoration: _decoration('nama Prancis, mis. epinard'),
                onSubmitted: (_) => _searchAgribalyse(),
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: AppColors.ink,
              ),
              onPressed: _searching ? null : _searchAgribalyse,
              child: Text(_searching ? '...' : 'Cari'),
            ),
          ],
        ),
        for (final r in _results)
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.only(left: 16, right: 4),
            decoration: BoxDecoration(
              color: AppColors.boxDark,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${r.nameFr}, ${r.carbonPerKg}'
                    '${r.alreadyImported ? ' (sudah ada)' : ''}',
                    style: const TextStyle(color: AppColors.ink),
                  ),
                ),
                TextButton(
                  onPressed: () => _useResult(r),
                  child: const Text('Pakai'),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    // Pemeriksaan UI saja; izin sebenarnya tetap diputuskan server.
    if (!context.watch<AuthService>().isStaff) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tambah Makanan')),
        body: const Center(
          child: Text(
            'Hanya admin yang dapat mengelola makanan.',
            style: TextStyle(color: AppColors.text),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Makanan' : 'Tambah Makanan')),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _agribalyseBox(),

              // === Nama ===
              _label('Nama (bahasa Indonesia)'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextFormField(
                  controller: _name,
                  decoration: _decoration('Nama makanan'),
                  style: const TextStyle(color: AppColors.ink),
                  validator: (String? value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama tidak boleh kosong!';
                    }
                    return null;
                  },
                ),
              ),

              // === Kategori ===
              _label('Kategori'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: _loadingCategories
                    ? const LinearProgressIndicator()
                    : DropdownButtonFormField<String>(
                        decoration: _decoration('Pilih kategori'),
                        initialValue: _category,
                        style: const TextStyle(color: AppColors.ink),
                        dropdownColor: AppColors.box,
                        iconEnabledColor: AppColors.ink,
                        borderRadius: BorderRadius.circular(16),
                        items: _categories
                            .map(
                              (c) => DropdownMenuItem(
                                value: c.value,
                                child: Text(
                                  c.label,
                                  style: const TextStyle(color: AppColors.ink),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (String? v) => setState(() => _category = v),
                        validator: (String? v) =>
                            v == null ? 'Pilih kategori!' : null,
                      ),
              ),

              // === Emisi ===
              _label('Emisi (kg CO₂e per kg)'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextFormField(
                  style: const TextStyle(color: AppColors.ink),
                  controller: _carbon,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: _decoration('Contoh: 2.37'),
                  validator: (String? value) {
                    final parsed = double.tryParse(
                      (value ?? '').trim().replaceAll(',', '.'),
                    );
                    if (parsed == null) return 'Isi dengan angka!';
                    if (parsed < 0) return 'Emisi tidak boleh negatif!';
                    return null;
                  },
                ),
              ),
              // Keterangan sumber emisi dari Agribalyse
              if (_agribalyseRef != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
                  child: Text(
                    'Sumber: Agribalyse ($_agribalyseRef)',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 11,
                    ),
                  ),
                ),

              // === URL gambar ===
              _label('URL gambar (opsional)'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextFormField(
                  style: const TextStyle(color: AppColors.ink),
                  controller: _imageUrl,
                  keyboardType: TextInputType.url,
                  decoration: _decoration('https://...'),
                  validator: (String? value) {
                    final v = (value ?? '').trim();
                    if (v.isEmpty) return null;
                    final uri = Uri.tryParse(v);
                    if (uri == null ||
                        !(uri.scheme == 'http' || uri.scheme == 'https')) {
                      return 'URL harus diawali http:// atau https://';
                    }
                    return null;
                  },
                ),
              ),

              // === Deskripsi ===
              _label('Deskripsi (opsional)'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: TextFormField(
                  controller: _description,
                  maxLines: 4,
                  style: const TextStyle(color: AppColors.ink),
                  decoration: _decoration('Deskripsi singkat makanan').copyWith(
                    // sudut pil terlalu bulat untuk kotak multi-baris
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(20),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              // === Tombol Simpan ===
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
