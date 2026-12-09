import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../models/consumption_log.dart';

/// Ringkasan satu hari: total emisi, jumlah makanan, dan penyumbang terbesar.
class IntakeSummaryCard extends StatelessWidget {
  const IntakeSummaryCard({super.key, required this.logs});

  final List<ConsumptionLog> logs;

  @override
  Widget build(BuildContext context) {
    final total = logs.fold<double>(0, (sum, log) => sum + log.emission);
    final top = logs.isEmpty
        ? null
        : logs.reduce((a, b) => b.emission > a.emission ? b : a);
    // Hindari pembagian dengan nol kalau semua emisi 0
    final topPercent = top == null || total == 0
        ? 0
        : (top.emission / total * 100).round();

    return Card(
      color: AppColors.box,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Total emisi',
              style: TextStyle(
                color: AppColors.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: total.toStringAsFixed(2),
                    style: const TextStyle(
                      fontSize: 40,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const TextSpan(
                    text: ' kg CO₂e',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
              style: const TextStyle(color: AppColors.bg),
            ),
            Text(
              '${logs.length} makanan tercatat',
              style: const TextStyle(color: AppColors.bg),
            ),
            if (top != null) ...[
              const Divider(height: 28, color: AppColors.secondary),
              const Text(
                'Penyumbang terbesar',
                style: TextStyle(
                  color: AppColors.secondary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                top.foodName,
                style: const TextStyle(
                  color: AppColors.bg,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(50),
                      child: LinearProgressIndicator(
                        value: topPercent / 100,
                        minHeight: 8,
                        color: AppColors.bg,
                        backgroundColor: AppColors.boxDark,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '$topPercent% dari total',
                    style: const TextStyle(
                      color: AppColors.bg,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
