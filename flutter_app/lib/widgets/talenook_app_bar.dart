import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import '../services/app_settings.dart';
import '../services/profile_service.dart';

/// The top bar: Talenook logo and name, a dark mode button and sign out.
class TalenookAppBar extends StatelessWidget implements PreferredSizeWidget {
  const TalenookAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  Future<void> _toggleDarkMode() async {
    final dark = AppSettings.themeMode.value != ThemeMode.dark;
    AppSettings.themeMode.value = dark ? ThemeMode.dark : ThemeMode.light;
    try {
      // Remember it in your profile too.
      await ProfileService().save(theme: dark ? 'dark' : 'light');
    } catch (_) {
      // Still switches for now, even if saving fails.
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AppBar(
      // Logo on the left on iPhone too (iOS centers titles by default).
      automaticallyImplyActions: false,
      centerTitle: false,
      titleSpacing: 16,
      title: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/talenook/iconOnly_transparent.png',
            width: 34,
            height: 34,
            // Falls back to a book icon if the logo file is missing.
            errorBuilder: (_, _, _) => const Icon(Icons.menu_book_rounded),
          ),
          const SizedBox(width: 8),
          Text(
            'Talenook',
            style: TextStyle(
              color: colors.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: tr(context, 'Dark mode'),
          icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
          onPressed: _toggleDarkMode,
        ),
        IconButton(
          tooltip: tr(context, 'Sign out'),
          icon: const Icon(Icons.logout),
          onPressed: () => ProfileService().signOut(),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
