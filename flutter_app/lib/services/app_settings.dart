import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';

/// App-wide settings. The whole app listens to these, so changing one
/// (e.g. in Profile > Settings) updates every screen right away.
class AppSettings {
  AppSettings._();

  /// Light or dark. Saved in your profile as 'light' / 'dark'.
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);

  /// 'en' or 'ko', the language the app shows right now.
  /// Starts as the phone's language until your profile loads.
  static final language = ValueNotifier<String>(phoneLanguage());

  /// 'ko' if the phone's first Korean/English language is Korean, else 'en'.
  static String phoneLanguage() {
    for (final locale in PlatformDispatcher.instance.locales) {
      if (locale.languageCode == 'ko') return 'ko';
      if (locale.languageCode == 'en') return 'en';
    }
    return 'en';
  }

  /// Turns a saved setting ('system', 'en', 'ko') into 'en' or 'ko'.
  static String resolveLanguage(String saved) =>
      saved == 'system' ? phoneLanguage() : saved;
}
