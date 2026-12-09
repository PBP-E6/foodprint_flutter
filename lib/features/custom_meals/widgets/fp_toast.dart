import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';

void fpToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: error ? AppColors.tinggi : AppColors.box,
        content: Text(
          message,
          style: FpText.body(
            13,
            color: error ? Colors.white : AppColors.bg,
            weight: FontWeight.w700,
          ),
        ),
      ),
    );
}
