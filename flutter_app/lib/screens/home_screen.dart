import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../services/app_settings.dart';
import '../services/profile_service.dart';
import '../widgets/talenook_app_bar.dart';
import 'bookshelf_tab.dart';
import 'for_you_tab.dart';
import 'profile_tab.dart';
import 'search_tab.dart';
import 'nearby_view.dart';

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
  static const _titles = [
    'My Bookshelf',
    'Search books',
    'For you',
    'Nearby',
    'Profile',
  ];

  int _tab = 0;

  /// One page history per tab.
  final _navigators = List.generate(5, (_) => GlobalKey<NavigatorState>());

  /// Tells My Bookshelf to go back to all shelves and reload, so books you
  /// just added in Search show up.
  final _bookshelfReset = ValueNotifier<int>(0);

  /// Ticks each time you open the For you tab.
  final _forYouOpened = ValueNotifier<int>(0);

  final _nearbyOpened = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    // Use the language and dark mode saved in your profile.
    ProfileService().applySavedSettings().catchError((_) {});
  }

  @override
  void dispose() {
    _bookshelfReset.dispose();
    _forYouOpened.dispose();
    _nearbyOpened.dispose();
    super.dispose();
  }

  void _selectTab(int index) {
    if (index == _tab) {
      // Tapped the tab you're on: back to its first page.
      _navigators[index].currentState?.popUntil((route) => route.isFirst);
    }
    if (index == 0) _bookshelfReset.value++;
    if (index == 2) _forYouOpened.value++;
    if (index == 3) _nearbyOpened.value++;
    setState(() => _tab = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BookshelfTab(reset: _bookshelfReset),
      const SearchTab(),
      ForYouTab(onRateBooks: () => _selectTab(0), opened: _forYouOpened),
      NearbyView(opened: _nearbyOpened),
      const ProfileTab(),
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
      bottomNavigationBar: ValueListenableBuilder<bool>(
        valueListenable: AppSettings.tabLabels,
        builder: (context, showLabels, _) => NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: _selectTab,
          labelBehavior: showLabels
              ? NavigationDestinationLabelBehavior.alwaysShow
              : NavigationDestinationLabelBehavior.alwaysHide,
          height: showLabels ? null : 64,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.auto_stories_outlined),
              selectedIcon: const Icon(Icons.auto_stories),
              label: tr(context, 'Bookshelf'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.search),
              label: tr(context, 'Search'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.auto_awesome_outlined),
              selectedIcon: const Icon(Icons.auto_awesome),
              label: tr(context, 'For you'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.map_outlined),
              selectedIcon: const Icon(Icons.map),
              label: tr(context, 'Nearby'),
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline),
              selectedIcon: const Icon(Icons.person),
              label: tr(context, 'Profile'),
            ),
          ],
        ),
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
            // Every tab's first page has the Talenook bar on top.
            appBar: const TalenookAppBar(),
            body: child,
          ),
        ),
      ),
    );
  }
}
