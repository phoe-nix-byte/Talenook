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
  String _query = ''; // text in "Search books on your shelves"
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

  /// The main page: search your shelves, Currently reading, then Shelves.
  Widget _allShelves() {
    final query = _query.trim().toLowerCase();
    final reading = _books.where((b) => b.shelf == 'Reading').toList();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          onChanged: (value) => setState(() => _query = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: tr(context, 'Search books on your shelves'),
          ),
        ),
        if (query.isNotEmpty)
          ..._searchResults(query)
        else ...[
          if (_books.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 24),
              child: Text(
                tr(
                  context,
                  'Your bookshelf is empty. Use Search to add your first book.',
                ),
              ),
            ),
          if (reading.isNotEmpty) ...[
            _sectionTitle(tr(context, 'Currently reading')),
            for (final item in reading)
              _ReadingCard(
                key: ValueKey('${item.id}:${item.pagesRead}'),
                item: item,
                onOpen: () => _openBook(item),
                onSave: (page) => _saveProgress(item, page),
                onRemove: () => _remove(item),
              ),
          ],
          _sectionTitle(tr(context, 'Shelves')),
          for (final shelf in ShelfService.shelves) _shelfCard(shelf),
        ],
      ],
    );
  }

  Widget _sectionTitle(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(letterSpacing: 1.2, fontWeight: FontWeight.w700),
    ),
  );

  /// Books on any shelf whose title or author matches what you typed.
  List<Widget> _searchResults(String query) {
    final matches = _books
        .where(
          (b) =>
              b.book.title.toLowerCase().contains(query) ||
              b.book.author.toLowerCase().contains(query),
        )
        .toList();
    if (matches.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.only(top: 24),
          child: Text(tr(context, 'No books on your shelves match that.')),
        ),
      ];
    }
    return [
      const SizedBox(height: 12),
      for (final item in matches)
        Card(
          child: ListTile(
            onTap: () => _openBook(item),
            leading: BookCover(url: item.book.coverUrl),
            title: Text(item.book.title),
            subtitle: Text(
              '${item.book.author} · ${_icons[item.shelf] ?? ''} ${tr(context, item.shelf)}',
            ),
          ),
        ),
    ];
  }

  /// One shelf: overlapping covers, name, count and an arrow.
  Widget _shelfCard(String shelf) {
    final books = _books.where((b) => b.shelf == shelf).toList();
    final covers = books.take(3).toList();
    final count = books.length;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _openShelf = shelf),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              SizedBox(
                width: 90,
                height: 78,
                child: Stack(
                  children: [
                    if (covers.isEmpty)
                      const BookCover(url: '', width: 52, height: 78)
                    else
                      for (var i = 0; i < covers.length; i++)
                        Positioned(
                          left: i * 18.0,
                          child: BookCover(
                            url: covers[i].book.coverUrl,
                            width: 52,
                            height: 78,
                          ),
                        ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_icons[shelf]} ${tr(context, shelf)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      trf(context, count == 1 ? '{n} book' : '{n} books', {
                        'n': '$count',
                      }),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProgress(ShelfBook item, int page) async {
    try {
      await _service.updateProgress(item, page);
      if (!mounted) return;
      _showMessage(tr(context, 'Progress saved.'));
      await _load();
    } catch (error) {
      if (!mounted) return;
      _showMessage('${tr(context, 'Could not save your progress:')} $error');
    }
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

/// A book you're reading: cover, progress bar, and Update / Remove.
/// Update opens a small "Current page" box right in the card.
class _ReadingCard extends StatefulWidget {
  const _ReadingCard({
    required this.item,
    required this.onOpen,
    required this.onSave,
    required this.onRemove,
    super.key,
  });

  final ShelfBook item;
  final VoidCallback onOpen;
  final ValueChanged<int> onSave;
  final VoidCallback onRemove;

  @override
  State<_ReadingCard> createState() => _ReadingCardState();
}

class _ReadingCardState extends State<_ReadingCard> {
  bool _editing = false;
  late final _page = TextEditingController(text: '${widget.item.pagesRead}');

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _save() {
    final page = int.tryParse(_page.text.trim());
    if (page == null || page < 0) return;
    widget.onSave(page);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final pages = item.book.pages;
    final read = item.pagesRead;
    final percent = pages > 0 ? (read * 100 / pages).floor().clamp(0, 100) : 0;
    final text = Theme.of(context).textTheme;

    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      // One light color for the whole card, including while editing.
      color: colors.surfaceContainerHighest,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onOpen,
        // No grey overlay when the card is touched, hovered or focused.
        hoverColor: Colors.transparent,
        highlightColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BookCover(url: item.book.coverUrl, width: 80, height: 120),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.book.title,
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(item.book.author),
                    const SizedBox(height: 10),
                    if (pages > 0) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: percent / 100,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        trf(
                          context,
                          '{read} / {pages} pages · {percent}% complete · {left} remaining',
                          {
                            'read': '$read',
                            'pages': '$pages',
                            'percent': '$percent',
                            'left': '${(pages - read).clamp(0, pages)}',
                          },
                        ),
                        style: text.bodySmall,
                      ),
                    ] else
                      Text(
                        trf(context, 'On page {read}', {'read': '$read'}),
                        style: text.bodySmall,
                      ),
                    if (_editing)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _page,
                                autofocus: true,
                                keyboardType: TextInputType.number,
                                decoration: InputDecoration(
                                  labelText: tr(context, 'Current page'),
                                  isDense: true,
                                  // The page background color, so the box
                                  // stands out on the card.
                                  filled: true,
                                  fillColor: colors.surface,
                                ),
                                onSubmitted: (_) => _save(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(64, 44),
                              ),
                              onPressed: _save,
                              child: Text(tr(context, 'Save')),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton.icon(
                          onPressed: () => setState(() => _editing = !_editing),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: Text(
                            tr(context, _editing ? 'Cancel' : 'Update'),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: widget.onRemove,
                          icon: const Icon(Icons.delete_outline, size: 18),
                          label: Text(tr(context, 'Remove')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
