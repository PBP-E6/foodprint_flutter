import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/utils/format.dart';
import '../models/food_item.dart';

class FoodCard extends StatelessWidget {
  const FoodCard({super.key, required this.item, this.onEdit, this.onDelete});

  final FoodItem item;

  /// Diisi hanya untuk admin. Kalau null, tombol tidak ditampilkan.
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  bool get _isAdmin => onEdit != null || onDelete != null;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.box,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // === Foto ===
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: item.imageUrl.isEmpty
                  ? _photoPlaceholder()
                  : Image.network(
                      item.imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _photoPlaceholder(),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // === Nama ===
          Text(
            item.name,
            style: const TextStyle(
              color: AppColors.ink,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),

          // === Badge kategori ===
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              item.categoryLabel,
              style: const TextStyle(color: AppColors.text, fontSize: 11),
            ),
          ),
          const SizedBox(height: 8),

          // === Deskripsi dan jejak karbon ===
          if (item.description.isNotEmpty)
            Text(
              'Description : ${item.description}',
              style: const TextStyle(color: AppColors.ink, fontSize: 12),
            ),
          Text(
            'Food print : ${formatCarbon(item.carbonPerKg)} kg CO₂e/kg',
            style: const TextStyle(color: AppColors.ink, fontSize: 12),
          ),
          if (item.source.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Sumber: ${item.source}',
                  style: TextStyle(
                    color: AppColors.ink.withValues(alpha: 0.7),
                    fontSize: 12,
                  ),
                ),
              ),

          // === Tombol admin ===
          if (_isAdmin) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                if (onEdit != null)
                  Expanded(
                    child: FilledButton(
                      style: _adminButtonStyle(),
                      onPressed: onEdit,
                      child: const Text('Edit'),
                    ),
                  ),
                if (onEdit != null && onDelete != null)
                  const SizedBox(width: 12),
                if (onDelete != null)
                  Expanded(
                    child: FilledButton(
                      style: _adminButtonStyle(),
                      onPressed: onDelete,
                      child: const Text('Hapus'),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _photoPlaceholder() => Container(
    color: AppColors.boxDark,
    alignment: Alignment.center,
    child: const Text(
      '[foto makanan]',
      style: TextStyle(color: AppColors.bg, fontSize: 12),
    ),
  );

  ButtonStyle _adminButtonStyle() => FilledButton.styleFrom(
    backgroundColor: AppColors.secondary,
    foregroundColor: AppColors.ink,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
  );
}
