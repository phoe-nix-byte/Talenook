import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../models/book_details.dart';
import '../models/shelf_book.dart';
import '../services/book_details_service.dart';
import '../services/shelf_service.dart';
import '../widgets/book_cover.dart';
import '../widgets/star_rating.dart';

/// Everything about one book, plus your shelf and rating for it.
/// Opened by tapping a book in Search or My Bookshelf.
class BookPage extends StatefulWidget {
  const BookPage({required this.book, super.key});

  final Book book;

  @override
  State<BookPage> createState() => _BookPageState();
}

class _BookPageState extends State<BookPage> {
  static const _icons = {
    'Want to read': '🔖',
    'Reading': '📖',
    'Read': '✅',
    'Not for me': '🚫',
  };

  final _shelves = ShelfService();
  late final Future<BookDetails> _details = BookDetailsService().load(
    widget.book,
  );

  ShelfBook? _entry; // your shelf entry, null = not on a shelf
  bool _loadingEntry = true;
  bool _busy = false;
  bool _showFullDescription = false;

  @override
  void initState() {
    super.initState();
    _loadEntry();
  }

  Future<void> _loadEntry() async {
    try {
      final entry = await _shelves.entryFor(widget.book);
      if (mounted) setState(() => _entry = entry);
    } catch (error) {
      _showMessage('Could not load your shelf: $error');
    } finally {
      if (mounted) setState(() => _loadingEntry = false);
    }
  }

  /// Runs a shelf change, then reloads your entry so the page is up to date.
  Future<void> _change(Future<void> Function() action, String done) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      await _loadEntry();
      _showMessage(done);
    } catch (error) {
      _showMessage('Something went wrong: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _setShelf(String shelf) {
    final entry = _entry;
    _change(
      () => entry == null
          ? _shelves.addBook(widget.book, shelf)
          : _shelves.moveBook(entry, shelf),
      entry == null ? 'Added to $shelf.' : 'Moved to $shelf.',
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.title, overflow: TextOverflow.ellipsis),
      ),
      body: FutureBuilder<BookDetails>(
        future: _details,
        builder: (context, snapshot) {
          // Show what we already know while the rest loads.
          final details = snapshot.data ?? const BookDetails();
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _header(details),
              if (snapshot.connectionState != ConnectionState.done)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: LinearProgressIndicator(),
                ),
              if (snapshot.hasError)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Some details could not be loaded.'),
                ),
              const SizedBox(height: 16),
              _yourShelf(),
              const SizedBox(height: 16),
              _facts(details),
              if (details.averageRating != null &&
                  details.ratingsCount > 0) ...[
                const SizedBox(height: 16),
                _readersRating(details),
              ],
              if (details.categories.isNotEmpty) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final category in details.categories)
                      Chip(label: Text(category)),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              _description(
                details,
                snapshot.connectionState == ConnectionState.done,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _header(BookDetails details) {
    final text = Theme.of(context).textTheme;
    final authors = details.authors.isNotEmpty
        ? details.authors.join(', ')
        : widget.book.author;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        BookCover(
          url: details.coverUrl ?? widget.book.coverUrl,
          width: 110,
          height: 165,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.book.title, style: text.headlineSmall),
              if (details.subtitle != null)
                Text(details.subtitle!, style: text.titleSmall),
              const SizedBox(height: 6),
              Text(
                authors.isEmpty ? 'Unknown author' : authors,
                style: text.titleMedium,
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Your shelf for this book: pick a shelf, rate it, or remove it.
  Widget _yourShelf() {
    if (_loadingEntry) return const SizedBox.shrink();
    final entry = _entry;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry == null ? 'Add to a shelf' : 'On your shelf',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final shelf in ShelfService.shelves)
                  ChoiceChip(
                    label: Text('${_icons[shelf] ?? ''} $shelf'),
                    selected: entry?.shelf == shelf,
                    onSelected: _busy || entry?.shelf == shelf
                        ? null
                        : (_) => _setShelf(shelf),
                  ),
              ],
            ),
            if (entry != null &&
                (entry.shelf == 'Read' || entry.shelf == 'Not for me')) ...[
              const SizedBox(height: 12),
              const Text('Your rating'),
              StarRating(
                rating: entry.rating,
                size: 32,
                onChanged: (value) => _change(
                  () => _shelves.rateBook(entry, value),
                  value == 0 ? 'Rating cleared.' : 'Rated $value ★.',
                ),
              ),
            ],
            if (entry != null)
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: _busy
                      ? null
                      : () => _change(
                          () => _shelves.removeBook(entry),
                          'Removed from your shelves.',
                        ),
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Remove'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Published, publisher, pages, language, ISBN: whatever is known.
  Widget _facts(BookDetails details) {
    final published =
        details.publishedDate ??
        (widget.book.year == null ? null : '${widget.book.year}');
    final pages =
        details.pages ?? (widget.book.pages > 0 ? widget.book.pages : null);
    final rows = <(String, String)>[
      if (published != null) ('Published', published),
      if (details.publisher != null) ('Publisher', details.publisher!),
      if (pages != null) ('Pages', '$pages'),
      if (details.language != null)
        ('Language', details.language!.toUpperCase()),
      if (details.isbn != null) ('ISBN', details.isbn!),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 100,
                  child: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(child: SelectableText(value)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _readersRating(BookDetails details) {
    final average = details.averageRating!;
    return Row(
      children: [
        StarRating(rating: (average * 2).round() / 2, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '${average.toStringAsFixed(1)} from ${details.ratingsCount} '
            'rating${details.ratingsCount == 1 ? '' : 's'} on ${details.ratingSource}',
          ),
        ),
      ],
    );
  }

  Widget _description(BookDetails details, bool loaded) {
    final description = details.description ?? widget.book.description ?? '';
    if (description.isEmpty) {
      return loaded
          ? const Text('No description available for this book.')
          : const SizedBox.shrink();
    }
    final long = description.length > 500;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('About this book', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 6),
        Text(
          description,
          maxLines: long && !_showFullDescription ? 8 : null,
          overflow: long && !_showFullDescription ? TextOverflow.fade : null,
        ),
        if (long)
          TextButton(
            onPressed: () =>
                setState(() => _showFullDescription = !_showFullDescription),
            child: Text(_showFullDescription ? 'Show less' : 'Show more'),
          ),
      ],
    );
  }
}
