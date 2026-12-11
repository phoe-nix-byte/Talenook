import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import '../services/booknest_repository.dart';

class BookPreview extends StatelessWidget {
  const BookPreview({
    required this.book,
    required this.owned,
    required this.onAdd,
    super.key,
  });

  final Book book;
  final bool owned;
  final Future<void> Function(String status)? onAdd;

  static const _icons = {
    'Want to read': Icons.bookmark_add_outlined,
    'Reading': Icons.menu_book_outlined,
    'Read': Icons.check_circle_outline,
  };

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Book preview', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _cover(context),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(book.title,
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(
                        'Author: ${book.author.isEmpty ? 'Unknown author' : book.author}',
                      ),
                      if (book.year != null)
                        Text('First published: ${book.year}'),
                      if (book.pages > 0) Text('Pages: ${book.pages}'),
                      Text('Open Library ID: ${book.olid}'),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (owned)
              const Text('This book is already on your bookshelf.')
            else ...[
              const Text('Add this book to:'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BooknestRepository.statuses.map((status) {
                  return OutlinedButton.icon(
                    onPressed: onAdd == null ? null : () => onAdd!(status),
                    icon: Icon(_icons[status]),
                    label: Text(status),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cover(BuildContext context) {
    final placeholder = Container(
      width: 96,
      height: 142,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.menu_book_rounded, size: 38),
    );
    if (book.coverUrl.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        book.coverUrl,
        width: 96,
        height: 142,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}