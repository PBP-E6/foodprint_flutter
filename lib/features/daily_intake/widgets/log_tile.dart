import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../models/consumption_log.dart';

/// Warna badge tingkat emisi, memakai warna level yang sama dengan modul lain.
Color levelColor(String level) {
  switch (level) {
    case 'Rendah':
      return AppColors.secondary;
    case 'Sedang':
      return AppColors.sedang;
    default:
      return AppColors.tinggi;
  }
}

/// Kartu satu catatan makan.
class LogTile extends StatelessWidget {
  const LogTile({super.key, required this.log, this.onEdit, this.onDelete});

  final ConsumptionLog log;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.box,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    log.foodName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.bg,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${log.grams} g · ${log.mealLabel}',
                    style: const TextStyle(color: AppColors.bg),
                  ),
                  if (log.note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      log.note,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.ink,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${log.emission.toStringAsFixed(2)} kg',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.bg,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: levelColor(log.level),
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Text(
                    log.level,
                    style: const TextStyle(color: AppColors.text, fontSize: 12),
                  ),
                ),
              ],
            ),
            if (onEdit != null || onDelete != null)
              PopupMenuButton<String>(
                tooltip: 'Pilihan',
                iconColor: AppColors.bg,
                onSelected: (value) =>
                    value == 'edit' ? onEdit?.call() : onDelete?.call(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Hapus')),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
