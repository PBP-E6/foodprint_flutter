import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

ThemeData buildAppTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: AppColors.bg,
        brightness: Brightness.light,
      ).copyWith(
        primary: AppColors.bg,
        onPrimary: AppColors.text,
        secondary: AppColors.secondary,
        surface: AppColors.box,
        onSurface: AppColors.ink,
      );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.bg,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.box,
      foregroundColor: AppColors.bg,
    ),
    cardTheme: const CardThemeData(color: AppColors.box),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.box,
        foregroundColor: AppColors.bg,
      ),
    ),
    textTheme: ThemeData.light().textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
  );
}
