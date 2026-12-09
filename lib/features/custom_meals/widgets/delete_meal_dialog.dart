import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';
import 'fp_button.dart';

Future<bool> confirmDeleteMeal(BuildContext context, String name) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.box,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 40),
                  child: Text('Hapus paket?', style: FpText.title(24)),
                ),
                const SizedBox(height: 10),
                Text.rich(
                  TextSpan(
                    style: FpText.body(13, color: AppColors.mid),
                    children: [
                      const TextSpan(text: 'Paket '),
                      TextSpan(
                        text: name,
                        style: FpText.body(13, weight: FontWeight.w800),
                      ),
                      const TextSpan(
                        text: ' akan dihapus permanen beserta isinya.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    FpButton(
                      'Ya, hapus',
                      style: FpButtonStyle.danger,
                      onPressed: () => Navigator.pop(ctx, true),
                    ),
                    const SizedBox(width: 10),
                    FpButton(
                      'Batal',
                      style: FpButtonStyle.secondary,
                      onPressed: () => Navigator.pop(ctx, false),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: 16,
            right: 16,
            child: GestureDetector(
              onTap: () => Navigator.pop(ctx, false),
              child: Container(
                width: 30,
                height: 30,
                decoration: const BoxDecoration(
                  color: AppColors.bg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: AppColors.box),
              ),
            ),
          ),
        ],
      ),
    ),
  );
  return ok ?? false;
}
