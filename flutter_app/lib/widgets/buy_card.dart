import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/tr.dart';
import '../screens/nearby_stores_screen.dart';

/// "Get this book" card on the book page: buttons that open the book on
/// online stores, plus "Find it nearby" for bookstores on a map.
/// Stores follow the phone's region: Canada gets Amazon.ca and Indigo,
/// everyone else gets the US stores.
class BuyCard extends StatelessWidget {
  const BuyCard({
    required this.title,
    required this.author,
    this.isbn,
    super.key,
  });

  final String title;
  final String author;
  final String? isbn;

  /// ISBN finds the exact edition; title + author is the fallback.
  String get _query {
    final code = isbn?.replaceAll(RegExp(r'[^0-9Xx]'), '') ?? '';
    if (code.length == 10 || code.length == 13) return code;
    return '$title $author'.trim();
  }

  /// Kindle editions have their own ISBN, so search ebooks by title.
  String get _titleQuery => '$title $author'.trim();

  List<(String, IconData, Uri)> _stores() {
    final canada =
        WidgetsBinding.instance.platformDispatcher.locale.countryCode == 'CA';
    final amazon = canada ? 'www.amazon.ca' : 'www.amazon.com';
    final q = Uri.encodeQueryComponent(_query);
    final t = Uri.encodeQueryComponent(_titleQuery);
    return [
      (
        'Amazon',
        Icons.shopping_cart_outlined,
        Uri.parse('https://$amazon/s?k=$q&i=stripbooks'),
      ),
      (
        'Kindle',
        Icons.tablet_android_outlined,
        Uri.parse('https://$amazon/s?k=$t&i=digital-text'),
      ),
      if (canada)
        (
          'Indigo',
          Icons.storefront_outlined,
          Uri.parse('https://www.indigo.ca/en-ca/search?q=$q'),
        )
      else ...[
        (
          'Barnes & Noble',
          Icons.storefront_outlined,
          Uri.parse(
            'https://www.barnesandnoble.com/s/${Uri.encodeComponent(_query)}',
          ),
        ),
        (
          'Bookshop.org',
          Icons.storefront_outlined,
          Uri.parse('https://bookshop.org/search?keywords=$q'),
        ),
      ],
    ];
  }

  Future<void> _open(BuildContext context, Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(tr(context, 'Could not open the store.'))),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(context, 'Get this book'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (name, icon, url) in _stores())
                  ActionChip(
                    avatar: Icon(icon, size: 18),
                    label: Text(name),
                    onPressed: () => _open(context, url),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NearbyStoresScreen(
                    title: title,
                    author: author,
                    isbn: isbn,
                  ),
                ),
              ),
              icon: const Icon(Icons.map_outlined),
              label: Text(tr(context, 'Find it in a store nearby')),
            ),
          ],
        ),
      ),
    );
  }
}
