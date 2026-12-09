import 'package:material_ui/material_ui.dart';

import '../../../shared/theme/app_colors.dart';
import '../../../shared/theme/app_text.dart';

enum FpButtonStyle { dark, secondary, light, danger }

class FpButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final FpButtonStyle style;
  final bool compact;
  final bool loading;

  const FpButton(
    this.label, {
    super.key,
    this.onPressed,
    this.style = FpButtonStyle.dark,
    this.compact = false,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (style) {
      FpButtonStyle.dark => (AppColors.bg, AppColors.box),
      FpButtonStyle.secondary => (AppColors.secondary, AppColors.bg),
      FpButtonStyle.light => (AppColors.box, AppColors.bg),
      FpButtonStyle.danger => (AppColors.tinggi, Colors.white),
    };

    return FilledButton(
      onPressed: loading ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: bg.withAlpha(150),
        shape: const StadiumBorder(),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 14 : 22,
          vertical: compact ? 7 : 12,
        ),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: loading
          ? SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: fg),
            )
          : Text(
              label,
              style: FpText.body(
                compact ? 11 : 13,
                color: fg,
                weight: FontWeight.w800,
              ),
            ),
    );
  }
}
