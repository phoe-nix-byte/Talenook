import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const _lightBackground = Color(0xFFFAF6EF);
  static const _lightSurface = Color(0xFFFFFDF8);
  static const _darkBackground = Color(0xFF1C1A17);
  static const _darkSurface = Color(0xFF2A2621);

  static ThemeData light() => _buildTheme(
        brightness: Brightness.light,
        background: _lightBackground,
        surface: _lightSurface,
        ink: const Color(0xFF2B2A33),
        muted: const Color(0xFF7A7566),
        primary: const Color(0xFF5B3A29),
        accent: const Color(0xFFC9822B),
        track: const Color(0xFFE8E0D0),
      );

  static ThemeData dark() => _buildTheme(
        brightness: Brightness.dark,
        background: _darkBackground,
        surface: _darkSurface,
        ink: const Color(0xFFEFE8DC),
        muted: const Color(0xFFA79F90),
        primary: const Color(0xFFD9A77C),
        accent: const Color(0xFFD9A77C),
        track: const Color(0xFF3A352E),
      );

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color ink,
    required Color muted,
    required Color primary,
    required Color accent,
    required Color track,
  }) {
    final scheme = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      surface: surface,
      primary: primary,
      secondary: accent,
      onSurface: ink,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: track),
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: muted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: track),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: track),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: brightness == Brightness.light
              ? Colors.white
              : const Color(0xFF1C1A17),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: accent.withValues(alpha: 0.18),
        labelTextStyle: WidgetStatePropertyAll(TextStyle(color: muted)),
      ),
      dividerColor: track,
      progressIndicatorTheme: ProgressIndicatorThemeData(color: accent),
    );
  }
}