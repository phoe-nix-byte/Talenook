import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';

/// App-wide settings. The whole app listens to these, so changing one
/// (e.g. in Profile > Settings) updates every screen right away.
class AppSettings {
  AppSettings._();

  /// false = English-only release (US + Canada). Set true to bring Korean back.
  static const koreanEnabled = false;

  /// Light or dark. Saved in your profile as 'light' / 'dark'.
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

  static final tabLabels = ValueNotifier<bool>(true);

  /// 'en' or 'ko', the language the app shows right now.
  static final language = ValueNotifier<String>(phoneLanguage());

  static String phoneLanguage() {
    if (!koreanEnabled) return 'en';
    for (final locale in PlatformDispatcher.instance.locales) {
      if (locale.languageCode == 'ko') return 'ko';
      if (locale.languageCode == 'en') return 'en';
    }
    return 'en';
  }

  /// Turns a saved setting ('system', 'en', 'ko') into 'en' or 'ko'.
  static String resolveLanguage(String saved) {
    if (!koreanEnabled) return 'en';
    return saved == 'system' ? phoneLanguage() : saved;
  }
}