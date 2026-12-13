import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/book_search_service.dart';
import '../services/shelf_service.dart';

/// Search tab: type a title or author, then add a result to a shelf.
class SearchTab extends StatefulWidget {
  const SearchTab({super.key});

  @override
  State<SearchTab> createState() => _SearchTabState();
}

class _SearchTabState extends State<SearchTab> {
  final _search = BookSearchService();
  final _shelves = ShelfService();
  final _controller = TextEditingController();

  Timer? _debounce;
  List<Book> _results = [];
  Set<String> _onShelf = {};
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _shelves
        .shelvedBookIds()
        .then((ids) {
          if (mounted) setState(() => _onShelf = ids);
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Waits until you stop typing for a moment, then searches.
  void _onTyping(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => _run(text));
  }

  Future<void> _run(String text) async {
    final query = text.trim();
    if (query.length < 2) {
      setState(() => _results = []);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await _search.search(query);
      // Ignore old answers if you kept typing.
      if (!mounted || query != _controller.text.trim()) return;
      setState(() => _results = results);
    } catch (error) {
      if (mounted) setState(() => _error = 'Search failed: $error');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _chooseShelf(Book book) async {
    final shelf = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              title: Text(
                book.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: const Text('Add to shelf'),
            ),
            for (final shelf in ShelfService.shelves)
              if (shelf != 'Not for me')
                ListTile(
                  leading: const Icon(Icons.bookmark_add_outlined),
                  title: Text(shelf),
                  onTap: () => Navigator.pop(context, shelf),
                ),
          ],
        ),
      ),
    );
    if (shelf == null) return;

    try {
      final added = await _shelves.addBook(book, shelf);
      if (added) setState(() => _onShelf.add(book.id));
      _showMessage(
        added ? 'Added to $shelf.' : 'This book is already on a shelf.',
      );
    } catch (error) {
      _showMessage('Could not add the book: $error');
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
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: TextField(
            controller: _controller,
            onChanged: _onTyping,
            onSubmitted: _run,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.search),
              hintText: 'Search by title or author',
            ),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Padding(padding: const EdgeInsets.all(16), child: Text(_error!)),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            itemCount: _results.length,
            itemBuilder: (context, index) {
              final book = _results[index];
              final onShelf = _onShelf.contains(book.id);
              return Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(8),
                  leading: _Cover(url: book.coverUrl),
                  title: Text(book.title),
                  subtitle: Text(
                    [
                      if (book.author.isNotEmpty) book.author,
                      if (book.year != null) '${book.year}',
                    ].join(' · '),
                  ),
                  trailing: onShelf
                      ? const Icon(
                          Icons.check_circle,
                          semanticLabel: 'On a shelf',
                        )
                      : IconButton(
                          tooltip: 'Add to shelf',
                          icon: const Icon(Icons.add_circle_outline),
                          onPressed: () => _chooseShelf(book),
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Small book cover, or a book icon when there is no cover.
class _Cover extends StatelessWidget {
  const _Cover({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    const placeholder = SizedBox(
      width: 40,
      height: 60,
      child: Icon(Icons.menu_book_outlined),
    );
    if (url.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        url,
        width: 40,
        height: 60,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
