import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/profile.dart';
import 'app_settings.dart';

/// Reads and saves the signed-in user's row in the profiles table.
/// Row Level Security makes sure this can only ever touch your own row.
class ProfileService {
  final _db = Supabase.instance.client;

  String get _userId => _db.auth.currentUser!.id;
  String get email => _db.auth.currentUser?.email ?? '';

  Future<Profile> load() async {
    final row = await _db.from('profiles').select().eq('id', _userId).single();
    return Profile.fromRow(row);
  }

  Future<Profile> save({
    String? displayName,
    int? readingGoal,
    String? language,
    String? theme,
    bool? tabLabels,
  }) async {
    final row = await _db
        .from('profiles')
        .update({
          'display_name': ?displayName?.trim(),
          'reading_goal': ?readingGoal,
          'language': ?language,
          'theme': ?theme,
          'tab_labels': ?tabLabels,
        })
        .eq('id', _userId)
        .select()
        .single();
    return Profile.fromRow(row);
  }

  /// Loads your saved language and dark mode and applies them to the app.
  Future<void> applySavedSettings() async {
    final profile = await load();
    applySettings(profile);
  }

  static void applySettings(Profile profile) {
    AppSettings.language.value = AppSettings.resolveLanguage(profile.language);
    AppSettings.themeMode.value = profile.theme == 'dark'
        ? ThemeMode.dark
        : ThemeMode.light;
    AppSettings.tabLabels.value = profile.tabLabels;
  }

  Future<void> signOut() async {
    await _db.auth.signOut();
    // Back to the defaults on the sign-in screen.
    AppSettings.language.value = AppSettings.phoneLanguage();
    AppSettings.themeMode.value = ThemeMode.light;
    AppSettings.tabLabels.value = true;
  }

  /// Permanently deletes the account and all its shelves (Apple requires this).
  Future<void> deleteAccount() async {
    await _db.rpc('delete_my_account');
    await _db.auth.signOut(scope: SignOutScope.local);
    AppSettings.language.value = AppSettings.phoneLanguage();
    AppSettings.themeMode.value = ThemeMode.light;
    AppSettings.tabLabels.value = true;
  }
}
