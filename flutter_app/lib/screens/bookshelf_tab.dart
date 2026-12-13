import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import '../l10n/tr.dart';

import '../models/shelf_book.dart';
import '../services/shelf_service.dart';
import '../widgets/book_cover.dart';
import '../widgets/shelf_add_bar.dart';
import '../widgets/star_rating.dart';
import 'book_page.dart';

/// My Bookshelf tab: your five shelves. Tap a shelf to see its books;
/// use the ⋮ menu on a book to move it to another shelf or remove it.
class BookshelfTab extends StatefulWidget {
  const BookshelfTab({required this.reset, super.key});

  /// Changes when you tap the My Bookshelf tab: go back to all shelves and reload.
  final ValueListenable<int> reset;

  @override
  State<BookshelfTab> createState() => _BookshelfTabState();
}

class _BookshelfTabState extends State<BookshelfTab> {
  static const _icons = {
    'Want to read': '🔖',
    'Reading': '📖',
    'Read': '✅',
    'Not for me': '🚫',
  };

  final _service = ShelfService();
  List<ShelfBook> _books = [];
  String? _openShelf; // null = show all shelves
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    widget.reset.addListener(_onReset);
    _load();
  }

  @override
  void dispose() {
    widget.reset.removeListener(_onReset);
    super.dispose();
  }

  void _onReset() {
    setState(() => _openShelf = null);
    _load();
  }

  /// Opens the book page, then reloads in case you changed the shelf there.
  Future<void> _openBook(ShelfBook item) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => BookPage(book: item.book)));
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final books = await _service.myBooks();
      if (mounted) setState(() => _books = books);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _move(ShelfBook item, String shelf) async {
    try {
      await _service.moveBook(item, shelf);
      if (!mounted) return;
      _showMessage(
        trf(context, 'Moved to {shelf}.', {'shelf': tr(context, shelf)}),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Could not move the book:')} $error');
    }
  }

  Future<void> _rate(ShelfBook item, double rating) async {
    try {
      await _service.rateBook(item, rating);
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Could not save the rating:')} $error');
    }
  }

  Future<void> _remove(ShelfBook item) async {
    try {
      await _service.removeBook(item);
      if (!mounted) return;
      _showMessage(
        trf(context, 'Removed "{title}".', {'title': item.book.title}),
      );
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Could not remove the book:')} $error');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${tr(context, 'Could not load your bookshelf.')}\n$_error',
              textAlign: TextAlign.center,
            ),
            TextButton(onPressed: _load, child: Text(tr(context, 'Try again'))),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: _openShelf == null ? _allShelves() : _oneShelf(_openShelf!),
    );
  }

  /// The five shelves with a few covers and a count.
  Widget _allShelves() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_books.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Text(
              tr(
                context,
                'Your bookshelf is empty. Use Search to add your first book.',
              ),
            ),
          ),
        for (final shelf in ShelfService.shelves)
          Builder(
            builder: (context) {
              final books = _books.where((b) => b.shelf == shelf).toList();
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  title: Text('${_icons[shelf]} ${tr(context, shelf)}'),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: books.isEmpty
                        ? Text(tr(context, 'No books yet'))
                        : Row(
                            children: [
                              for (final item in books.take(4))
                                Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: BookCover(url: item.book.coverUrl),
                                ),
                              if (books.length > 4)
                                Text('+${books.length - 4}'),
                            ],
                          ),
                  ),
                  trailing: Text('${books.length}'),
                  onTap: () => setState(() => _openShelf = shelf),
                ),
              );
            },
          ),
      ],
    );
  }

  /// The books on one shelf.
  Widget _oneShelf(String shelf) {
    final books = _books.where((b) => b.shelf == shelf).toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() => _openShelf = null),
            icon: const Icon(Icons.arrow_back),
            label: Text(tr(context, 'All shelves')),
          ),
        ),
        Text(
          '${_icons[shelf]} ${tr(context, shelf)}',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 12),
        ShelfAddBar(shelf: shelf, onAdded: _load),
        const SizedBox(height: 12),
        if (books.isEmpty) Text(tr(context, 'No books on this shelf yet.')),
        for (final item in books)
          Card(
            child: ListTile(
              contentPadding: const EdgeInsets.all(8),
              onTap: () => _openBook(item),
              leading: BookCover(url: item.book.coverUrl),
              title: Text(item.book.title),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.book.author),
                  // Rate books you finished or decided against.
                  if (shelf == 'Read' || shelf == 'Not for me')
                    StarRating(
                      rating: item.rating,
                      onChanged: (value) => _rate(item, value),
                    ),
                ],
              ),
              trailing: PopupMenuButton<String>(
                tooltip: tr(context, 'Move or remove'),
                onSelected: (choice) =>
                    choice == 'remove' ? _remove(item) : _move(item, choice),
                itemBuilder: (context) => [
                  for (final other in ShelfService.shelves)
                    if (other != shelf)
                      PopupMenuItem(
                        value: other,
                        child: Text(
                          trf(context, 'Move to {shelf}', {
                            'shelf': '${_icons[other]} ${tr(context, other)}',
                          }),
                        ),
                      ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text(tr(context, 'Remove')),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
