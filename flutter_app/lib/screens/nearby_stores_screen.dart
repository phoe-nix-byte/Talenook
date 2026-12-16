import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';
import 'nearby_view.dart';

/// Bookstores near you for one book, opened from "Find it in a store
/// nearby" on a book page. Chains get a "Check stock" button for it.
class NearbyStoresScreen extends StatelessWidget {
  const NearbyStoresScreen({
    required this.title,
    required this.author,
    this.isbn,
    super.key,
  });

  final String title;
  final String author;
  final String? isbn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr(context, 'Bookstores near you'))),
      body: NearbyView(title: title, author: author, isbn: isbn),
    );
  }
}
