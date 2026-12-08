import 'package:material_ui/material_ui.dart';

import '../models/food_item.dart';
import '../../../shared/theme/app_colors.dart';
import '../../../shared/utils/format.dart';

/// Kartu satu makanan (mengikuti desain kartu di situs web).
class FoodCard extends StatelessWidget {
  const FoodCard({super.key, required this.item});

  final FoodItem item;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.box,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _FoodPhoto(url: item.imageUrl),
            const SizedBox(height: 12),
            Text(
              item.name,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.bg,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(50),
              ),
              child: Text(
                item.categoryLabel,
                style: const TextStyle(color: AppColors.text, fontSize: 12),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Food print: ${formatCarbon(item.carbonPerKg)} kg CO₂e / kg',
              style: const TextStyle(
                color: AppColors.bg,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (item.description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                item.description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.bg),
              ),
            ],
            if (item.source == 'agribalyse') ...[
              const SizedBox(height: 4),
              const Text(
                'Sumber: Agribalyse (ADEME)',
                style: TextStyle(color: AppColors.bg, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FoodPhoto extends StatelessWidget {
  const _FoodPhoto({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    Widget placeholder() => const Center(
      child: Text('Belum ada foto', style: TextStyle(color: AppColors.bg)),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: 150,
        width: double.infinity,
        color: AppColors.boxDark,
        child: url.isEmpty
            ? placeholder()
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => placeholder(),
              ),
      ),
    );
  }
}
