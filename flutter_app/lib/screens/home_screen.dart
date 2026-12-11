import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Temporary home screen: shows who is signed in. Shelves come later.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    final email = auth.currentUser?.email ?? '';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talenook'),
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: () => auth.signOut(),
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Signed in as $email',
          style: const TextStyle(fontSize: 18),
        ),
      ),
    );
  }
}
