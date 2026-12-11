import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/booknest_repository.dart';
import '../services/open_library_service.dart';
import '../widgets/book_preview.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    required this.repository,
    required this.refreshKey,
    required this.onShelfChanged,
    super.key,
  });

  final BooknestRepository repository;
  final int refreshKey;
  final VoidCallback onShelfChanged;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _service = OpenLibraryService();
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Book> _results = const [];
  Set<String> _owned = {};
  Book? _selected;
  bool _loading = false;
  bool _adding = false;
  String? _error;
  int _searchGeneration = 0;

  @override
  void initState() {
    super.initState();
    _loadOwned();
  }

  @override
  void didUpdateWidget(covariant SearchScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) _loadOwned();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadOwned() async {
    try {
      final books = await widget.repository.listBooks();
      if (mounted) {
        setState(() => _owned = books.map((b) => b.book.olid).toSet());
      }
    } catch (error) {
      if (mounted) setState(() => _error = 'Could not load your shelf: $error');
    }
  }

  void _searchChanged(String value) {
    _debounce?.cancel();
    _searchGeneration++;
    setState(() {
      _selected = null;
      _error = null;
      _results = const [];
    });
    final query = value.trim();
    if (query.length < 3) {
      setState(() => _loading = false);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(query));
  }

  Future<void> _search(String query) async {
    final requestGeneration = ++_searchGeneration;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await _service.search(query);
      if (!mounted || requestGeneration != _searchGeneration) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || requestGeneration != _searchGeneration) return;
      setState(() {
        _error = 'Book search failed: $error';
        _loading = false;
      });
    }
  }

  Future<void> _addBook(String status) async {
    final book = _selected;
    if (book == null || _adding) return;
    setState(() => _adding = true);
    try {
      final added = await widget.repository.addBook(book, status);
      if (!mounted) return;
      setState(() {
        _adding = false;
        if (added) _owned.add(book.olid);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            added
                ? 'Added "${book.title}" to $status.'
                : 'This book is already on your bookshelf.',
          ),
        ),
      );
      if (added) widget.onShelfChanged();
    } catch (error) {
      if (!mounted) return;
      setState(() => _adding = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Could not add book: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        TextField(
          controller: _controller,
          onChanged: _searchChanged,
          textInputAction: TextInputAction.search,
          onSubmitted: (query) {
            _debounce?.cancel();
            if (query.trim().length >= 3) _search(query.trim());
          },
          decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            hintText: 'Start typing a book title or author...',
            labelText: 'Search by title or author',
          ),
        ),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_controller.text.trim().length < 3 && _selected == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('Type at least 3 characters to search Open Library.'),
          ),
        if (!_loading &&
            _error == null &&
            _results.isEmpty &&
            _controller.text.trim().length >= 3 &&
            _selected == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('No books found for that search.'),
          ),
        if (_selected != null) ...[
          const SizedBox(height: 12),
          BookPreview(
            book: _selected!,
            owned: _owned.contains(_selected!.olid),
            onAdd: _adding ? null : _addBook,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _selected = null),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Back to results'),
            ),
          ),
        ] else
          ..._results.map(
            (book) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _SearchResultTile(
                book: book,
                owned: _owned.contains(book.olid),
                onTap: () => setState(() => _selected = book),
              ),
            ),
          ),
      ],
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  const _SearchResultTile({
    required this.book,
    required this.owned,
    required this.onTap,
  });

  final Book book;
  final bool owned;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: 66,
      height: 96,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.menu_book_outlined),
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              book.coverUrl.isEmpty
                  ? placeholder
                  : ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        book.coverUrl,
                        width: 66,
                        height: 96,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => placeholder,
                      ),
                    ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      book.title,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(book.author.isEmpty ? 'Unknown author' : book.author),
                    if (book.year != null || book.pages > 0)
                      Text(
                        [
                          if (book.year != null) '${book.year}',
                          if (book.pages > 0) '${book.pages} pages',
                        ].join(' · '),
                      ),
                    if (owned)
                      Text(
                        '✓ Already on your shelf',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.secondary,
                        ),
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
}
