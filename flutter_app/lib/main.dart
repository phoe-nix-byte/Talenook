import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';

// These come from supabase.env.json when you run:
//   flutter run -d chrome --dart-define-from-file=supabase.env.json
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, publishableKey: supabaseKey);
  runApp(const TalenookApp());
}

class TalenookApp extends StatelessWidget {
  const TalenookApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talenook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF5B3A29),
        primary: const Color(0xFF5B3A29),
        surface: const Color(0xFFFAF6EF),
        onSurface: const Color(0xFF2B2A33),
        ),
        scaffoldBackgroundColor: const Color(0xFFFAF6EF),
      ),
      home: AuthGate(),
    );
  }
}

/// Shows the sign-in screen or the app, and switches automatically
/// whenever someone signs in or out.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return StreamBuilder<AuthState>(
      stream: auth.onAuthStateChange,
      builder: (context, snapshot) {
        // Supabase remembers the last sign-in, so returning users skip this.
        final session = snapshot.data?.session ?? auth.currentSession;
        return session == null ? const AuthScreen() : const HomeScreen();
      },
    );
  }
}
