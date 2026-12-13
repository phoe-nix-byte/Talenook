/// Everything we can find about one book, for the book page.
/// Any field can be missing: Google Books and Open Library don't have
/// every detail for every book.
class BookDetails {
  const BookDetails({
    this.subtitle,
    this.authors = const [],
    this.publisher,
    this.publishedDate,
    this.pages,
    this.categories = const [],
    this.language,
    this.isbn,
    this.description,
    this.averageRating,
    this.ratingsCount = 0,
    this.ratingSource,
    this.coverUrl,
    this.link,
  });

  final String? subtitle;
  final List<String> authors;
  final String? publisher;

  /// As given by the source: "2015", "2015-03" or "2015-03-12".
  final String? publishedDate;
  final int? pages;
  final List<String> categories;
  final String? language;
  final String? isbn;
  final String? description;

  /// What other readers think (out of 5).
  final double? averageRating;
  final int ratingsCount;

  /// "Google Books" or "Open Library".
  final String? ratingSource;

  /// A bigger cover than the one in search results, when available.
  final String? coverUrl;

  /// The book's page on Google Books or Open Library.
  final String? link;
}
