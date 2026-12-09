import 'package:material_ui/material_ui.dart';

class AppColors {
  AppColors._();

  // Warna utama
  static const Color bg = Color(0xFF31582B);
  static const Color text = Color(0xFFFAF9F5);
  static const Color box = Color(0xFFEAF29D);
  static const Color boxDark = Color(0xFFD9E57A);
  static const Color secondary = Color(0xFF94AB5A);
  static const Color ink = Color(0xFF1F3A1B);

  // Warna tambahan Custom Meals
  static const Color mid = Color(0xFF4E7A2E);
  static const Color input = Color(0xFFFAFAF4);
  static const Color muted = Color(0xFF7A7A72);

  // Warna untuk level dan status
  static const Color sedang = Color(0xFFC48A2A);
  static const Color tinggi = Color(0xFFB03A2E);
  static const Color publik = Color(0xFF7A7390);

  static Color level(String level) => switch (level) {
    'rendah' => Colors.white,
    'sedang' => sedang,
    _ => tinggi,
  };
}
