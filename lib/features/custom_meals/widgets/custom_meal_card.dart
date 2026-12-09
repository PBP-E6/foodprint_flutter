import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';
import '../models/custom_meal.dart';
import 'bowl_illustration.dart';
import 'fp_button.dart';

class LevelTag extends StatelessWidget {
  final String label;
  final Color color;

  const LevelTag({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isLow = label.toLowerCase() == 'rendah';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: isLow ? AppColors.input : color,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: FpText.body(
          14,
          color: isLow ? AppColors.bg : Colors.white,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class CustomMealCard extends StatelessWidget {
  final CustomMeal meal;
  final VoidCallback onView;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const CustomMealCard({
    super.key,
    required this.meal,
    required this.onView,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.box,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              height: 120,
              width: double.infinity,
              child: meal.imageUrl.isEmpty
                  ? const _PicPlaceholder()
                  : Image.network(
                      meal.imageUrl,
                      fit: BoxFit.cover,
                      webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                      errorBuilder: (context, error, stackTrace) {
                        debugPrint('IMAGE URL: ${meal.imageUrl}');
                        debugPrint('IMAGE ERROR: $error');

                        return const _PicPlaceholder();
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text(meal.name, style: FpText.title(22)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              LevelTag(
                label: meal.levelLabel,
                color: AppColors.level(meal.level),
              ),
              if (meal.isPublic)
                const LevelTag(label: 'Publik', color: AppColors.publik),
            ],
          ),
          const SizedBox(height: 8),
          _meta(
            'Total emisi : ',
            '${meal.totalEmission.toStringAsFixed(2)} kg CO₂e',
            bold: true,
          ),
          _meta('Isi : ', '${meal.itemCount} bahan (${meal.totalGrams} g)'),
          _meta(
            'Dibuat oleh : ',
            meal.owner ?? 'login untuk melihat',
            muted: meal.owner == null,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              FpButton('Lihat', compact: true, onPressed: onView),
              if (onEdit != null)
                FpButton(
                  'Edit',
                  style: FpButtonStyle.secondary,
                  compact: true,
                  onPressed: onEdit,
                ),
              if (onDelete != null)
                FpButton(
                  'Hapus',
                  style: FpButtonStyle.danger,
                  compact: true,
                  onPressed: onDelete,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _meta(
    String label,
    String value, {
    bool bold = false,
    bool muted = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text.rich(
      TextSpan(
        style: FpText.body(12, color: AppColors.mid),
        children: [
          TextSpan(text: label),
          TextSpan(
            text: value,
            style: FpText.body(
              12,
              color: muted ? AppColors.mid.withAlpha(150) : AppColors.bg,
              weight: bold ? FontWeight.w800 : FontWeight.w500,
            ).copyWith(fontStyle: muted ? FontStyle.italic : FontStyle.normal),
          ),
        ],
      ),
    ),
  );
}

class _PicPlaceholder extends StatelessWidget {
  const _PicPlaceholder();

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.secondary,
    alignment: Alignment.center,
    child: const BowlIllustration(size: 64),
  );
}
