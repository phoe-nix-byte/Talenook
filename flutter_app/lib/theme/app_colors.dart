import 'package:material_ui/material_ui.dart';

/// Talenook's colors. Change a color here and the whole app follows.
/// Same palette as the Streamlit app (.streamlit/config.toml).
class AppColors {
  AppColors._();

  /// Buttons, links, app bar title, selected items.
  static const primary = Color(0xFF5B3A29);

  /// Page background.
  static const background = Color(0xFFFAF6EF);

  /// Cards, text fields, app bar, other raised surfaces.
  static const surface = Color(0xFFF1E9DA);

  /// Main text color.
  static const text = Color(0xFF2B2A33);

  /// Text and icons drawn on top of [primary] (e.g. a filled button's label).
  static const onPrimary = Color(0xFFFFFFFF);
}
