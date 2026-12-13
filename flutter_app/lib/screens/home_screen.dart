import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bookshelf_tab.dart';
import 'search_tab.dart';

/// The main page after signing in: a bottom bar with four tabs.
///
/// Each tab has its own page history (its own Navigator), so a book page
/// opens inside the tab and the bottom bar stays visible. Tapping the tab
/// you're already on takes you back to that tab's first page.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _titles = ['My Bookshelf', 'Search', 'For you', 'Profile'];

  int _tab = 0;

  /// One page history per tab.
  final _navigators = List.generate(4, (_) => GlobalKey<NavigatorState>());

  /// Tells My Bookshelf to go back to all shelves and reload, so books you
  /// just added in Search show up.
  final _bookshelfReset = ValueNotifier<int>(0);

  @override
  void dispose() {
    _bookshelfReset.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _tab) {
      // Tapped the tab you're on: back to its first page.
      _navigators[index].currentState?.popUntil((route) => route.isFirst);
    }
    if (index == 0) _bookshelfReset.value++;
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BookshelfTab(reset: _bookshelfReset),
      const SearchTab(),
      const _ComingSoon(
        icon: Icons.auto_awesome,
        text: 'Picks for you will go here.',
      ),
      const _ProfileTab(),
    ];

    return Scaffold(
      // IndexedStack keeps each tab's state when you switch away and back.
      body: IndexedStack(
        index: _tab,
        children: [
          for (var i = 0; i < pages.length; i++)
            _TabNavigator(
              navigatorKey: _navigators[i],
              title: _titles[i],
              child: pages[i],
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _selectTab,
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

/// A tab's own page history. Its first page is the tab itself with a title
/// bar; pages like the book page are pushed on top of it.
class _TabNavigator extends StatelessWidget {
  const _TabNavigator({
    required this.navigatorKey,
    required this.title,
    required this.child,
  });

  final GlobalKey<NavigatorState> navigatorKey;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Makes Android's back button go back inside the tab first.
    return NavigatorPopHandler(
      onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
      child: Navigator(
        key: navigatorKey,
        onGenerateRoute: (_) => MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: child,
          ),
        ),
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
