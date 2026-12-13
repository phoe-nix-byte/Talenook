import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Builds the app's look from [AppColors]. Usually you only need to edit
/// app_colors.dart; change this file to restyle widgets (shapes, fonts...).
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final colors =
        ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.primary,
          onPrimary: AppColors.onPrimary,
          surface: AppColors.background,
          onSurface: AppColors.text,
          surfaceContainerHighest: AppColors.surface,
        );

    return ThemeData(
      colorScheme: colors,
      scaffoldBackgroundColor: AppColors.background,
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.primary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(color: AppColors.surface, elevation: 0),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: AppColors.onPrimary,
          minimumSize: const Size.fromHeight(48),
        ),
      ),
    );
  }
}
