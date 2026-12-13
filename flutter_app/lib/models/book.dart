/// A book from a search result (Google Books or Open Library).
class Book {
  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.pages,
    this.year,
    this.description,
  });

  /// `gb:<id>` for Google Books, `/works/OL…W` for Open Library.
  /// Saved in the books table's `olid` column.
  final String id;
  final String title;
  final String author;
  final String coverUrl;
  final int pages;
  final int? year;
  final String? description;

  factory Book.fromGoogleBooks(Map<String, dynamic> item) {
    final info = (item['volumeInfo'] as Map?) ?? {};
    final images = (info['imageLinks'] as Map?) ?? {};
    final authors = info['authors'];
    final date = info['publishedDate']?.toString() ?? '';
    return Book(
      id: 'gb:${item['id']}',
      title: info['title']?.toString() ?? 'Untitled',
      author: authors is List ? authors.take(2).join(', ') : '',
      coverUrl: (images['thumbnail'] ?? images['smallThumbnail'] ?? '')
          .toString()
          .replaceFirst('http://', 'https://'),
      pages: (info['pageCount'] as num?)?.toInt() ?? 0,
      year: date.length >= 4 ? int.tryParse(date.substring(0, 4)) : null,
      description: info['description']?.toString(),
    );
  }

  factory Book.fromOpenLibrary(Map<String, dynamic> doc) {
    final authors = doc['author_name'];
    final coverId = doc['cover_i'];
    return Book(
      id: doc['key']?.toString() ?? '',
      title: doc['title']?.toString() ?? 'Untitled',
      author: authors is List ? authors.take(2).join(', ') : '',
      coverUrl: coverId == null
          ? ''
          : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg',
      pages: (doc['number_of_pages_median'] as num?)?.toInt() ?? 0,
      year: (doc['first_publish_year'] as num?)?.toInt(),
    );
  }
}
