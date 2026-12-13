import 'package:material_ui/material_ui.dart';

/// App-wide settings. The whole app listens to these, so changing one
/// (e.g. in Profile > Settings) updates every screen right away.
class AppSettings {
  AppSettings._();

  /// Light or dark. Saved in your profile as 'light' / 'dark'.
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

  /// 'en' or 'ko'. Saved in your profile.
  static final language = ValueNotifier<String>('en');
}
