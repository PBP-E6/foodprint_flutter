import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/utils/format.dart';
import '../../food_catalog/models/food_item.dart';
import '../../food_catalog/services/food_api.dart';
import '../models/eco_alternative.dart';
import '../services/eco_api.dart';
import '../widgets/eco_card.dart';

/// Nilai pengganti "tidak memilih makanan" di dropdown (id asli selalu > 0).
const _noFood = 0;

/// Form buat/ubah topik. Mengembalikan topik yang tersimpan lewat Navigator.pop.
class EcoFormPage extends StatefulWidget {
  const EcoFormPage({
    super.key,
    required this.api,
    required this.foodApi,
    this.topic,
  });

  final EcoApi api;
  final FoodApi foodApi;

  /// Kosong berarti membuat topik baru.
  final EcoAlternative? topic;

  @override
  State<EcoFormPage> createState() => _EcoFormPageState();
}

class _EcoFormPageState extends State<EcoFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _content;
  late Future<List<FoodItem>> _foodsFuture;

  int _originalId = _noFood;
  int _alternativeId = _noFood;
  bool _saving = false;
  Map<String, List<String>> _serverErrors = {};

  bool get _isEdit => widget.topic != null;

  @override
  void initState() {
    super.initState();
    final topic = widget.topic;
    _title = TextEditingController(text: topic?.title ?? '');
    _content = TextEditingController(text: topic?.content ?? '');
    _originalId = topic?.originalFoodId ?? _noFood;
    _alternativeId = topic?.alternativeFoodId ?? _noFood;
    _foodsFuture = _loadFoods();
  }

  @override
  void dispose() {
    _title.dispose();
    _content.dispose();
    widget.foodApi.close();
    super.dispose();
  }

  /// Ambil seluruh katalog (dibagi per halaman oleh server) untuk pilihan makanan.
  Future<List<FoodItem>> _loadFoods() async {
    final foods = <FoodItem>[];
    var page = 1;
    while (true) {
      final result = await widget.foodApi.fetchFoods(page: page, pageSize: 50);
      foods.addAll(result.items);
      if (!result.hasNext) return foods;
      page++;
    }
  }

  String? _serverError(String field) => _serverErrors[field]?.first;

  /// Aturan makanan: boleh kosong keduanya (tips umum), tapi kalau salah satu
  /// diisi maka keduanya wajib diisi dan harus berbeda.
  Map<String, List<String>> _checkFoods() {
    final hasOriginal = _originalId != _noFood;
    final hasAlternative = _alternativeId != _noFood;
    if (hasOriginal && !hasAlternative) {
      return {
        'alternative_food': ['Pilih makanan penggantinya juga.'],
      };
    }
    if (!hasOriginal && hasAlternative) {
      return {
        'original_food': ['Pilih makanan asalnya juga.'],
      };
    }
    if (hasOriginal && _originalId == _alternativeId) {
      return {
        'alternative_food': ['Makanan pengganti harus berbeda.'],
      };
    }
    return {};
  }

  Future<void> _submit() async {
    final foodErrors = _checkFoods();
    setState(() => _serverErrors = foodErrors);
    final formValid = _formKey.currentState!.validate();
    if (!formValid || foodErrors.isNotEmpty) return;

    setState(() => _saving = true);
    final input = EcoInput(
      title: _title.text.trim(),
      content: _content.text.trim(),
      originalFoodId: _originalId == _noFood ? null : _originalId,
      alternativeFoodId: _alternativeId == _noFood ? null : _alternativeId,
    );
    try {
      final saved = _isEdit
          ? await widget.api.updateTopic(widget.topic!.id, input)
          : await widget.api.createTopic(input);
      if (mounted) Navigator.pop(context, saved);
    } on EcoValidationException catch (e) {
      if (mounted) setState(() => _serverErrors = e.fieldErrors);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(
          _isEdit ? 'Edit topik' : 'Buat topik',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
      ),
      body: FutureBuilder<List<FoodItem>>(
        future: _foodsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.box),
            );
          }
          if (snapshot.hasError) {
            final error = snapshot.error;
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    error is ApiException
                        ? error.message
                        : 'Gagal memuat daftar makanan.',
                    style: const TextStyle(color: AppColors.text),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() {
                      _foodsFuture = _loadFoods();
                    }),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }
          return _buildForm(snapshot.requireData);
        },
      ),
    );
  }

  Widget _buildForm(List<FoodItem> foods) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const _Label('Judul'),
          TextFormField(
            key: const Key('eco-title-field'),
            controller: _title,
            maxLength: 120,
            style: const TextStyle(color: AppColors.bg),
            decoration: _decoration(
              'Misalnya: Ganti daging sapi dengan tempe',
              _serverError('title'),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Isi judulnya dulu.';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          const _Label('Makanan asal (opsional)'),
          _foodDropdown(
            key: const Key('eco-original-field'),
            foods: foods,
            selected: _originalId,
            hint: 'Makanan yang ingin diganti',
            error: _serverError('original_food'),
            onSelected: (id) => setState(() => _originalId = id),
          ),
          const SizedBox(height: 16),
          const _Label('Makanan pengganti (opsional)'),
          _foodDropdown(
            key: const Key('eco-alternative-field'),
            foods: foods,
            selected: _alternativeId,
            hint: 'Pengganti yang lebih rendah karbon',
            error: _serverError('alternative_food'),
            onSelected: (id) => setState(() => _alternativeId = id),
          ),
          _buildPreview(foods),
          const SizedBox(height: 16),
          const _Label('Isi saran atau tips'),
          TextFormField(
            key: const Key('eco-content-field'),
            controller: _content,
            minLines: 4,
            maxLines: 8,
            maxLength: 2000,
            style: const TextStyle(color: AppColors.bg),
            decoration: _decoration(
              'Ceritakan kenapa pengganti ini cocok, rasa, atau cara masaknya.',
              _serverError('content'),
            ).copyWith(counterStyle: const TextStyle(color: AppColors.text)),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'Isi sarannya dulu.';
              }
              return null;
            },
          ),
          if (_serverError('non_field_errors') != null)
            _ErrorText(_serverError('non_field_errors')!),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _submit,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
          ),
        ],
      ),
    );
  }

  Widget _foodDropdown({
    required Key key,
    required List<FoodItem> foods,
    required int selected,
    required String hint,
    required String? error,
    required ValueChanged<int> onSelected,
  }) {
    return DropdownMenu<int>(
      key: key,
      // null supaya petunjuk (hint) tampil saat belum memilih makanan.
      initialSelection: selected == _noFood ? null : selected,
      expandedInsets: EdgeInsets.zero,
      enableFilter: true,
      requestFocusOnTap: true,
      hintText: hint,
      errorText: error,
      inputDecorationTheme: _fieldTheme,
      menuHeight: 320,
      dropdownMenuEntries: [
        const DropdownMenuEntry(value: _noFood, label: 'Tidak ada'),
        for (final food in foods)
          DropdownMenuEntry(value: food.id, label: food.name),
      ],
      onSelected: (value) => onSelected(value ?? _noFood),
    );
  }

  /// Pratinjau penghematan emisi jika kedua makanan sudah dipilih.
  Widget _buildPreview(List<FoodItem> foods) {
    FoodItem? find(int id) => foods.where((f) => f.id == id).firstOrNull;
    final original = find(_originalId);
    final alternative = find(_alternativeId);
    if (original == null || alternative == null || original.carbonPerKg <= 0) {
      return const SizedBox.shrink();
    }
    final saved = original.carbonPerKg - alternative.carbonPerKg;
    final percent = (saved / original.carbonPerKg * 100).round();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          SavedBadge(percent: percent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${formatCarbon(original.carbonPerKg)} → '
              '${formatCarbon(alternative.carbonPerKg)} kg CO₂e per kg',
              style: const TextStyle(color: AppColors.text, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  static const _fieldTheme = InputDecorationTheme(
    filled: true,
    fillColor: AppColors.text,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.all(Radius.circular(24)),
      borderSide: BorderSide.none,
    ),
  );

  InputDecoration _decoration(String hint, String? error) {
    return InputDecoration(
      hintText: hint,
      errorText: error,
      filled: true,
      fillColor: AppColors.text,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(24)),
        borderSide: BorderSide.none,
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(text, style: const TextStyle(color: Color(0xFFFFB59E))),
    );
  }
}
