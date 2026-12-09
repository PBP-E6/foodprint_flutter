import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../models/eco_alternative.dart';
import '../utils/eco_format.dart';

/// Badge "Hemat 96%" untuk topik tukar makanan.
class SavedBadge extends StatelessWidget {
  const SavedBadge({super.key, required this.percent});

  final int percent;

  @override
  Widget build(BuildContext context) {
    // Pengganti yang justru lebih tinggi emisinya diberi warna peringatan.
    final saving = percent > 0;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: saving ? AppColors.secondary : AppColors.tinggi,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        saving ? 'Hemat $percent%' : 'Naik ${-percent}%',
        style: const TextStyle(
          color: AppColors.text,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Baris "Daging sapi -> Tempe" untuk topik tukar makanan.
class SwapLine extends StatelessWidget {
  const SwapLine({super.key, required this.topic});

  final EcoAlternative topic;

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.bg, fontWeight: FontWeight.w700);
    return Row(
      children: [
        Flexible(
          child: Text(
            topic.originalFoodName!,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Icon(Icons.arrow_forward, size: 16, color: AppColors.mid),
        ),
        Flexible(
          child: Text(
            topic.alternativeFoodName!,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
      ],
    );
  }
}

/// Kartu satu topik di daftar Eco-Alternatives.
class EcoCard extends StatelessWidget {
  const EcoCard({super.key, required this.topic, this.onTap});

  final EcoAlternative topic;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final percent = topic.savedPercent;
    return Card(
      color: AppColors.box,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      topic.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.bg,
                      ),
                    ),
                  ),
                  if (percent != null) ...[
                    const SizedBox(width: 8),
                    SavedBadge(percent: percent),
                  ],
                ],
              ),
              if (topic.isSwap) ...[
                const SizedBox(height: 6),
                SwapLine(topic: topic),
              ],
              if (topic.content.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  topic.content,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.ink, fontSize: 13),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${topic.author} · ${formatPostTime(topic.createdAt)}',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.mid,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  _Stat(
                    icon: topic.hasUpvoted
                        ? Icons.thumb_up
                        : Icons.thumb_up_outlined,
                    value: topic.upvoteCount,
                    label: 'upvote',
                  ),
                  const SizedBox(width: 12),
                  _Stat(
                    icon: Icons.chat_bubble_outline,
                    value: topic.replyCount,
                    label: 'balasan',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$value $label',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.bg),
          const SizedBox(width: 4),
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.bg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
