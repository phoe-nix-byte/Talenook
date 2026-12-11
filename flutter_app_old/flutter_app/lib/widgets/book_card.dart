import 'package:material_ui/material_ui.dart';

import '../models/book.dart';
import 'reading_progress.dart';
import 'star_rating.dart';

class BookCard extends StatelessWidget {
  const BookCard({
    required this.book,
    required this.onEdit,
    required this.onRemove,
    super.key,
  });

  final ShelfBook book;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _BookCover(url: book.book.coverUrl, width: 82, height: 122),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.book.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 3),
                  Text(book.book.author.isEmpty
                      ? 'Unknown author'
                      : book.book.author),
                  const SizedBox(height: 10),
                  if (book.status == 'Reading')
                    ReadingProgress(
                      pages: book.pages,
                      pagesRead: book.pagesRead,
                    )
                  else if (book.status == 'Read') ...[
                    StarRating(rating: book.rating, size: 20),
                    if (book.finishedOn != null)
                      Text(
                        'Finished ${_formatDate(book.finishedOn!)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                  ] else if (book.pages > 0)
                    Text(
                      '${book.pages} pages',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  if (book.notes.trim().isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      book.notes,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Update'),
                      ),
                      TextButton.icon(
                        onPressed: onRemove,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('Remove'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
}

class _BookCover extends StatelessWidget {
  const _BookCover({
    required this.url,
    required this.width,
    required this.height,
  });

  final String url;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.menu_book_rounded, size: 34),
    );
    if (url.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}