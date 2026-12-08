/// Supabase settings are supplied at build/run time; don't commit credentials.
/// Run with:
/// flutter run \\
///   --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \\
///   --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
class SupabaseConfig {
  static const url = String.fromEnvironment('SUPABASE_URL');
  static const publishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured => url.isNotEmpty && publishableKey.isNotEmpty;
}
