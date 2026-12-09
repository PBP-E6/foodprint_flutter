import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../food_catalog/models/food_item.dart';
import '../../food_catalog/services/food_api.dart';
import '../models/consumption_log.dart';
import '../services/intake_api.dart';
import '../utils/intake_dates.dart';

/// Form tambah/edit catatan. Mengembalikan catatan yang tersimpan lewat Navigator.pop.
class IntakeFormPage extends StatefulWidget {
  const IntakeFormPage({
    super.key,
    required this.api,
    required this.foodApi,
    required this.date,
    this.log,
  });

  final IntakeApi api;
  final FoodApi foodApi;
  final DateTime date;

  /// Kosong berarti menambah catatan baru.
  final ConsumptionLog? log;

  @override
  State<IntakeFormPage> createState() => _IntakeFormPageState();
}

class _IntakeFormPageState extends State<IntakeFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _grams;
  late final TextEditingController _note;
  late Future<List<FoodItem>> _foodsFuture;

  int? _foodId;
  late String _meal;
  late DateTime _date;
  bool _saving = false;
  Map<String, List<String>> _serverErrors = {};

  bool get _isEdit => widget.log != null;

  @override
  void initState() {
    super.initState();
    final log = widget.log;
    _foodId = log?.foodId;
    _meal = log?.meal ?? 'sarapan';
    _date = log?.date ?? widget.date;
    _grams = TextEditingController(text: log == null ? '' : '${log.grams}');
    _note = TextEditingController(text: log?.note ?? '');
    _foodsFuture = _loadFoods();
  }

  @override
  void dispose() {
    _grams.dispose();
    _note.dispose();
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

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = DateUtils.dateOnly(picked));
  }

  Future<void> _submit() async {
    setState(() => _serverErrors = {});
    final formValid = _formKey.currentState!.validate();
    if (_foodId == null) {
      setState(
        () => _serverErrors = {
          'food': ['Pilih makanan dulu.'],
        },
      );
    }
    if (!formValid || _foodId == null) return;

    setState(() => _saving = true);
    final input = LogInput(
      foodId: _foodId!,
      grams: int.parse(_grams.text),
      meal: _meal,
      date: _date,
      note: _note.text.trim(),
    );
    try {
      final saved = _isEdit
          ? await widget.api.updateLog(widget.log!.id, input)
          : await widget.api.createLog(input);
      if (mounted) Navigator.pop(context, saved);
    } on IntakeValidationException catch (e) {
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
          _isEdit ? 'Edit catatan' : 'Tambah catatan',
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
          const _Label('Makanan'),
          DropdownMenu<int>(
            key: const Key('food-field'),
            initialSelection: _foodId,
            expandedInsets: EdgeInsets.zero,
            enableFilter: true,
            requestFocusOnTap: true,
            hintText: 'Cari makanan dari katalog',
            errorText: _serverError('food'),
            inputDecorationTheme: _fieldTheme,
            menuHeight: 320,
            dropdownMenuEntries: [
              for (final food in foods)
                DropdownMenuEntry(value: food.id, label: food.name),
            ],
            onSelected: (value) => setState(() => _foodId = value),
          ),
          const SizedBox(height: 16),
          const _Label('Porsi (gram)'),
          TextFormField(
            key: const Key('grams-field'),
            controller: _grams,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: const TextStyle(color: AppColors.bg),
            decoration: _decoration('150', _serverError('grams')),
            validator: (value) {
              if (value == null || value.isEmpty) return 'Isi porsinya dulu.';
              if (int.parse(value) < 1) return 'Porsi harus lebih dari 0 gram.';
              return null;
            },
          ),
          const SizedBox(height: 16),
          const _Label('Waktu makan'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in mealChoices.entries)
                ChoiceChip(
                  label: Text(entry.value),
                  selected: _meal == entry.key,
                  showCheckmark: false,
                  selectedColor: AppColors.box,
                  backgroundColor: AppColors.secondary,
                  labelStyle: TextStyle(
                    color: _meal == entry.key ? AppColors.bg : AppColors.ink,
                  ),
                  onSelected: (_) => setState(() => _meal = entry.key),
                ),
            ],
          ),
          if (_serverError('meal') != null) _ErrorText(_serverError('meal')!),
          const SizedBox(height: 16),
          const _Label('Tanggal'),
          OutlinedButton.icon(
            onPressed: _pickDate,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text,
              side: const BorderSide(color: AppColors.box),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              alignment: Alignment.centerLeft,
            ),
            icon: const Icon(Icons.calendar_today, size: 18),
            label: Text(formatLongDate(_date)),
          ),
          if (_serverError('date') != null) _ErrorText(_serverError('date')!),
          const SizedBox(height: 16),
          const _Label('Catatan (opsional)'),
          TextFormField(
            controller: _note,
            maxLength: 200,
            maxLines: 2,
            style: const TextStyle(color: AppColors.bg),
            decoration: _decoration(
              'Misalnya: beli di kantin kampus',
              _serverError('note'),
            ).copyWith(counterStyle: const TextStyle(color: AppColors.text)),
          ),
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
