import 'package:material_ui/material_ui.dart';

import '../models/book.dart';

class RecommendationCard extends StatelessWidget {
  const RecommendationCard({
    required this.recommendation,
    required this.onAdd,
    super.key,
  });

  final Recommendation recommendation;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final book = recommendation.book;
    final placeholder = Container(
      width: 82,
      height: 122,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Icon(Icons.menu_book_rounded, size: 34),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            book.coverUrl.isEmpty
                ? placeholder
                : ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      book.coverUrl,
                      width: 82,
                      height: 122,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => placeholder,
                    ),
                  ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(book.author.isEmpty ? 'Unknown author' : book.author),
                  const SizedBox(height: 8),
                  Text('Similar to: ${recommendation.reason}'),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: onAdd,
                    icon: const Icon(Icons.add),
                    label: const Text('Want to read'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}