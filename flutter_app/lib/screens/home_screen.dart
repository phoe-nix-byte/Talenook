import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bookshelf_tab.dart';
import 'search_tab.dart';

/// The main page after signing in: a bottom bar with four tabs.
/// Each tab is a placeholder for now; we'll fill them in one by one.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  /// Goes up each time you open My Bookshelf, so it reloads and shows
  /// books you just added in Search.
  int _bookshelfVersion = 0;

  static const _titles = ['My Bookshelf', 'Search', 'For you', 'Profile'];

  @override
  Widget build(BuildContext context) {
    final pages = [
      BookshelfTab(key: ValueKey(_bookshelfVersion)),
      const SearchTab(),
      const _ComingSoon(
        icon: Icons.auto_awesome,
        text: 'Picks for you will go here.',
      ),
      const _ProfileTab(),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(_titles[_tab])),
      // IndexedStack keeps each tab's state when you switch away and back.
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) => setState(() {
          if (index == 0 && _tab != 0) _bookshelfVersion++;
          _tab = index;
        }),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.auto_stories_outlined),
            selectedIcon: Icon(Icons.auto_stories),
            label: 'My Bookshelf',
          ),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(
            icon: Icon(Icons.auto_awesome_outlined),
            selectedIcon: Icon(Icons.auto_awesome),
            label: 'For you',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

/// Temporary content for tabs we haven't built yet.
class _ComingSoon extends StatelessWidget {
  const _ComingSoon({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(text),
        ],
      ),
    );
  }
}

/// Simple profile tab for now: who is signed in, and sign out.
class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final auth = Supabase.instance.client.auth;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.email_outlined),
            title: const Text('Signed in as'),
            subtitle: Text(auth.currentUser?.email ?? ''),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () => auth.signOut(),
          ),
        ),
      ],
    );
  }
}
