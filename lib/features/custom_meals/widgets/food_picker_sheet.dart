import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';

import 'package:foodprint_flutter/features/food_catalog/models/food_item.dart';

Future<FoodItem?> pickFood(BuildContext context, List<FoodItem> foods) {
  return showModalBottomSheet<FoodItem>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.box,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _FoodPicker(foods: foods),
  );
}

class _FoodPicker extends StatefulWidget {
  final List<FoodItem> foods;
  const _FoodPicker({required this.foods});

  @override
  State<_FoodPicker> createState() => _FoodPickerState();
}

class _FoodPickerState extends State<_FoodPicker> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final needle = _q.trim().toLowerCase();
    final shown = needle.isEmpty
        ? widget.foods
        : widget.foods
              .where((f) => f.name.toLowerCase().contains(needle))
              .toList();

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.75,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          12 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Pilih bahan', style: FpText.title(22)),
            const SizedBox(height: 12),
            TextField(
              autofocus: false,
              style: FpText.body(13),
              onChanged: (v) => setState(() => _q = v),
              decoration: InputDecoration(
                hintText: 'Cari bahan...',
                hintStyle: FpText.body(13, color: AppColors.muted),
                prefixIcon: const Icon(
                  Icons.search,
                  color: AppColors.muted,
                  size: 20,
                ),
                filled: true,
                fillColor: AppColors.input,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 14),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(999),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: shown.isEmpty
                  ? Center(
                      child: Text(
                        'Bahan tidak ditemukan.',
                        style: FpText.body(13, color: AppColors.mid),
                      ),
                    )
                  : ListView.separated(
                      itemCount: shown.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: AppColors.bg.withAlpha(48)),
                      itemBuilder: (_, i) {
                        final f = shown[i];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            f.name,
                            style: FpText.body(14, weight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${f.categoryLabel} · ${f.carbonPerKg.toStringAsFixed(2)} kg CO₂e/kg',
                            style: FpText.body(11, color: AppColors.mid),
                          ),
                          onTap: () => Navigator.pop(context, f),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
