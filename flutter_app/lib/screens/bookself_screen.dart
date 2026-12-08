import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/booknest_repository.dart';
import '../widgets/book_card.dart';
import '../widgets/star_rating.dart';

class BookshelfScreen extends StatefulWidget {
  const BookshelfScreen({
    required this.repository,
    required this.refreshKey,
    required this.onShelfChanged,
    super.key,
  });

  final BooknestRepository repository;
  final int refreshKey;
  final VoidCallback onShelfChanged;

  @override
  State<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends State<BookshelfScreen> {
  List<ShelfBook> _books = const [];
  bool _loading = true;
  String? _error;
  String? _openShelf;
  String _query = '';

  static const _icons = {'Want to read': '🔖', 'Reading': '📖', 'Read': '✅'};
  static const _emptyText = {
    'Want to read':
        'Nothing here yet. Use Search books to find your next book.',
    'Reading': "You're not reading anything right now.",
    'Read': 'Finished books will show up here.',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant BookshelfScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final books = await widget.repository.listBooks();
      if (!mounted) return;
      setState(() {
        _books = books;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  List<ShelfBook> get _matchingBooks {
    final normalized = _query.trim().toLowerCase();
    return _books.where((book) {
      final matchesShelf = _openShelf == null || book.status == _openShelf;
      final matchesText =
          normalized.isEmpty ||
          book.book.title.toLowerCase().contains(normalized) ||
          book.book.author.toLowerCase().contains(normalized);
      return matchesShelf && matchesText;
    }).toList();
  }

  Future<void> _editBook(ShelfBook book) async {
    final pagesController = TextEditingController(text: '${book.pages}');
    final readController = TextEditingController(text: '${book.pagesRead}');
    final notesController = TextEditingController(text: book.notes);
    var status = book.status;
    var rating = book.rating;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(book.book.title),
          content: SizedBox(
            width: 440,
            child: Form(
              key: formKey,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: status,
                      decoration: const InputDecoration(labelText: 'Shelf'),
                      items: BooknestRepository.statuses
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) {
                          setDialogState(() => status = value);
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: pagesController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Total pages',
                      ),
                      validator: _validateNonNegativeInt,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: readController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Currently on page',
                      ),
                      validator: (value) {
                        final error = _validateNonNegativeInt(value);
                        if (error != null) return error;
                        final pages = int.parse(pagesController.text);
                        final pagesRead = int.parse(value!);
                        if (pages > 0 && pagesRead > pages) {
                          return 'Page read cannot exceed total pages.';
                        }
                        return null;
                      },
                    ),
                    if (status == 'Read') ...[
                      const SizedBox(height: 16),
                      const Text('Your rating'),
                      const SizedBox(height: 4),
                      StarRating(
                        rating: rating,
                        onChanged: (value) =>
                            setDialogState(() => rating = value),
                        size: 30,
                      ),
                    ],
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: notesController,
                      minLines: 2,
                      maxLines: 5,
                      decoration: const InputDecoration(labelText: 'Notes'),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                try {
                  await widget.repository.updateBook(
                    book,
                    status: status,
                    pages: int.parse(pagesController.text),
                    pagesRead: int.parse(readController.text),
                    rating: rating,
                    notes: notesController.text,
                  );
                  if (!dialogContext.mounted) return;
                  Navigator.pop(dialogContext);
                  widget.onShelfChanged();
                  _showMessage('Book updated.');
                } catch (error) {
                  if (dialogContext.mounted) {
                    _showMessage('Could not update book: $error');
                  }
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    pagesController.dispose();
    readController.dispose();
    notesController.dispose();
  }

  String? _validateNonNegativeInt(String? value) {
    final parsed = int.tryParse(value ?? '');
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative number.';
    }
    return null;
  }

  Future<void> _removeBook(ShelfBook book) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove book?'),
        content: Text('Remove "${book.book.title}" from your bookshelf?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await widget.repository.deleteBook(book.id);
      widget.onShelfChanged();
      _showMessage('Book removed.');
    } catch (error) {
      _showMessage('Could not remove book: $error');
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
    final matches = _matchingBooks;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          TextField(
            onChanged: (value) => setState(() => _query = value),
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search books on your shelves',
            ),
          ),
          if (_loading && _books.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            _errorPanel()
          else if (_openShelf != null) ...[
            const SizedBox(height: 20),
            TextButton.icon(
              onPressed: () => setState(() => _openShelf = null),
              icon: const Icon(Icons.arrow_back),
              label: const Text('All shelves'),
              style: TextButton.styleFrom(alignment: Alignment.centerLeft),
            ),
            Text(
              '${_icons[_openShelf]} $_openShelf',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 12),
            if (matches.isEmpty)
              _empty(_emptyText[_openShelf]!)
            else
              ...matches.map(_bookCard),
          ] else if (_query.trim().isNotEmpty) ...[
            const SizedBox(height: 18),
            if (matches.isEmpty)
              _empty('No books on your shelves match that.')
            else ...[
              Text('${matches.length} on your shelves'),
              const SizedBox(height: 10),
              ...matches.map(_bookCard),
            ],
          ] else if (_books.isEmpty) ...[
            const SizedBox(height: 40),
            _empty(
              'Your bookshelf is empty. Search for a book to get started.',
            ),
          ] else ...[
            if (_books.any((book) => book.status == 'Reading')) ...[
              _sectionTitle('Currently reading'),
              ..._books
                  .where((book) => book.status == 'Reading')
                  .map(_bookCard),
            ],
            _sectionTitle('Shelves'),
            ...BooknestRepository.statuses.map(_shelfRow),
          ],
        ],
      ),
    );
  }

  Widget _errorPanel() => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        const Icon(Icons.error_outline, size: 36),
        const SizedBox(height: 8),
        Text(
          'Could not load your bookshelf.\n$_error',
          textAlign: TextAlign.center,
        ),
        TextButton(onPressed: _load, child: const Text('Try again')),
      ],
    ),
  );

  Widget _empty(String message) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 26),
    child: Text(message, textAlign: TextAlign.center),
  );

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(letterSpacing: 1.1, fontWeight: FontWeight.w700),
    ),
  );

  Widget _bookCard(ShelfBook book) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: BookCard(
      book: book,
      onEdit: () => _editBook(book),
      onRemove: () => _removeBook(book),
    ),
  );

  Widget _shelfRow(String status) {
    final items = _books.where((book) => book.status == status).toList();
    final covers = items.take(3).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => setState(() => _openShelf = status),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                SizedBox(
                  width: 88,
                  height: 82,
                  child: Stack(
                    children: [
                      if (covers.isEmpty)
                        Positioned(left: 6, child: _coverPlaceholder(context))
                      else
                        ...covers.indexed.map(
                          (entry) => Positioned(
                            left: entry.$1 * 18,
                            child: _cover(context, entry.$2.book.coverUrl),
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
                        '${_icons[status]} $status',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${items.length} book${items.length == 1 ? '' : 's'}',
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
      ),
    );
  }

  Widget _cover(BuildContext context, String url) {
    final placeholder = _coverPlaceholder(context);
    if (url.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        url,
        width: 52,
        height: 78,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }

  Widget _coverPlaceholder(BuildContext context) => Container(
    width: 52,
    height: 78,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(6),
    ),
    child: const Icon(Icons.menu_book_outlined),
  );
}
