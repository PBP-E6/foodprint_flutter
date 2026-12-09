import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class FpText {
  FpText._();

  static TextStyle title(double size, {Color color = AppColors.bg}) =>
      GoogleFonts.leagueSpartan(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
        height: 1.15,
      );

  static TextStyle body(
    double size, {
    Color color = AppColors.bg,
    FontWeight weight = FontWeight.w500,
  }) => GoogleFonts.manrope(fontSize: size, fontWeight: weight, color: color);
}
