import 'package:material_ui/material_ui.dart';

/// A book cover image, or a book icon when there is no cover.
class BookCover extends StatelessWidget {
  const BookCover({
    required this.url,
    this.width = 40,
    this.height = 60,
    super.key,
  });

  final String url;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(4),
      ),
      child: const Icon(Icons.menu_book_outlined),
    );
    if (url.isEmpty) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Image.network(
        url,
        width: width,
        height: height,
        fit: BoxFit.cover,
        // In Chrome, Google Books covers only load as a plain web image
        // (their server blocks Flutter's normal way of loading images).
        webHtmlElementStrategy: WebHtmlElementStrategy.prefer,
        errorBuilder: (_, _, _) => placeholder,
      ),
    );
  }
}
