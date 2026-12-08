import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config/supabase_config.dart';
import 'screens/auth_screen.dart';
import 'screens/bookself_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/recommendations_screen.dart';
import 'screens/search_screen.dart';
import 'services/booknest_repository.dart';
import 'theme/app_theme.dart';

class BooknestApp extends StatefulWidget {
  const BooknestApp({this.initializationError, super.key});

  final String? initializationError;

  @override
  State<BooknestApp> createState() => _BooknestAppState();
}

class _BooknestAppState extends State<BooknestApp> {
  ThemeMode _themeMode = ThemeMode.light;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Booknest',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: widget.initializationError != null
          ? _SetupScreen(message: 'Supabase initialization failed: ${widget.initializationError}')
          : !SupabaseConfig.isConfigured
              ? const _SetupScreen()
              : StreamBuilder<AuthState>(
                  stream: Supabase.instance.client.auth.onAuthStateChange,
                  builder: (context, snapshot) {
                    final session = snapshot.hasData
                        ? snapshot.data!.session
                        : Supabase.instance.client.auth.currentSession;
                    if (session == null) return const AuthScreen();
                    return _BooknestHome(
                      onToggleTheme: _toggleTheme,
                      isDark: _themeMode == ThemeMode.dark,
                    );
                  },
                ),
    );
  }

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    });
  }
}

class _BooknestHome extends StatefulWidget {
  const _BooknestHome({
    required this.onToggleTheme,
    required this.isDark,
  });

  final VoidCallback onToggleTheme;
  final bool isDark;

  @override
  State<_BooknestHome> createState() => _BooknestHomeState();
}

class _BooknestHomeState extends State<_BooknestHome> {
  static const _destinations = [
    NavigationDestination(
      icon: Icon(Icons.auto_stories_outlined),
      selectedIcon: Icon(Icons.auto_stories),
      label: 'My Bookshelf',
    ),
    NavigationDestination(
      icon: Icon(Icons.search),
      label: 'Search books',
    ),
    NavigationDestination(
      icon: Icon(Icons.auto_awesome_outlined),
      selectedIcon: Icon(Icons.auto_awesome),
      label: 'For you',
    ),
    NavigationDestination(
      icon: Icon(Icons.bar_chart_outlined),
      selectedIcon: Icon(Icons.bar_chart),
      label: 'Dashboard',
    ),
  ];

  final _visited = <int>{0};
  late final BooknestRepository _repository =
      BooknestRepository(Supabase.instance.client);
  int _selectedIndex = 0;
  int _refreshKey = 0;
  bool _signingOut = false;

  void _selectTab(int index) {
    setState(() {
      _selectedIndex = index;
      _visited.add(index);
    });
  }

  void _refreshShelf() => setState(() => _refreshKey++);

  Future<void> _signOut() async {
    if (_signingOut) return;
    setState(() => _signingOut = true);
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not sign out: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 820;
    final screens = [
      BookshelfScreen(
        key: const ValueKey('bookshelf'),
        repository: _repository,
        refreshKey: _refreshKey,
        onShelfChanged: _refreshShelf,
      ),
      SearchScreen(
        key: const ValueKey('search'),
        repository: _repository,
        refreshKey: _refreshKey,
        onShelfChanged: _refreshShelf,
      ),
      RecommendationsScreen(
        key: const ValueKey('recommendations'),
        repository: _repository,
        refreshKey: _refreshKey,
        onShelfChanged: _refreshShelf,
      ),
      DashboardScreen(
        key: const ValueKey('dashboard'),
        repository: _repository,
        refreshKey: _refreshKey,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/iconOnly_transparent.png',
              width: 34,
              height: 34,
              errorBuilder: (_, _, _) => const Icon(Icons.menu_book_rounded),
            ),
            const SizedBox(width: 8),
            Text(
              'Booknest',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: widget.isDark ? 'Switch to light mode' : 'Switch to dark mode',
            onPressed: widget.onToggleTheme,
            icon: Icon(widget.isDark ? Icons.light_mode : Icons.dark_mode),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: _signingOut ? null : _signOut,
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: _selectTab,
                  labelType: NavigationRailLabelType.all,
                  destinations: _destinations
                      .map((item) => NavigationRailDestination(
                            icon: item.icon,
                            selectedIcon: item.selectedIcon,
                            label: Text(item.label),
                          ))
                      .toList(),
                ),
                const VerticalDivider(width: 1),
                Expanded(child: _screenStack(screens)),
              ],
            )
          : _screenStack(screens),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: _selectTab,
              destinations: _destinations,
            ),
    );
  }

  Widget _screenStack(List<Widget> screens) {
    return IndexedStack(
      index: _selectedIndex,
      children: [
        for (var index = 0; index < screens.length; index++)
          _visited.contains(index) ? screens[index] : const SizedBox.shrink(),
      ],
    );
  }
}

class _SetupScreen extends StatelessWidget {
  const _SetupScreen({this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Set up Booknest',
                    style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 12),
                if (message != null) ...[
                  Text(message!),
                  const SizedBox(height: 12),
                ],
                const Text(
                  'Configure your Supabase project, then run the Flutter app with these build-time values:',
                ),
                const SizedBox(height: 12),
                const SelectableText(
                  'flutter run \\\n'
                  '  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \\\n'
                  '  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Run flutter_app/supabase/schema.sql in the Supabase SQL Editor before signing in.',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}