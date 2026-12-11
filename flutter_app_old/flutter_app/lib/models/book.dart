class Book {
  const Book({
    required this.olid,
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.pages,
    required this.year,
    this.subjects = const [],
  });

  final String olid;
  final String title;
  final String author;
  final String coverUrl;
  final int pages;
  final int? year;
  final List<String> subjects;

  factory Book.fromOpenLibrary(Map<String, dynamic> json) {
    final authors = json['author_name'];
    final coverId = json['cover_i'];
    final yearValue = json['first_publish_year'];

    return Book(
      olid: json['key']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Untitled',
      author: authors is List
          ? authors.take(2).join(', ')
          : (json['author']?.toString() ?? ''),
      coverUrl: coverId == null
          ? ''
          : 'https://covers.openlibrary.org/b/id/$coverId-M.jpg',
      pages: (json['number_of_pages_median'] as num?)?.toInt() ?? 0,
      year: (yearValue as num?)?.toInt(),
      subjects: json['subject'] is List
          ? (json['subject'] as List).map((value) => value.toString()).toList()
          : const [],
    );
  }
}

class ShelfBook {
  const ShelfBook({
    required this.id,
    required this.book,
    required this.status,
    required this.pages,
    required this.pagesRead,
    required this.rating,
    required this.notes,
    required this.addedOn,
    required this.startedOn,
    required this.finishedOn,
  });

  final int id;
  final Book book;
  final String status;
  final int pages;
  final int pagesRead;
  final int rating;
  final String notes;
  final DateTime? addedOn;
  final DateTime? startedOn;
  final DateTime? finishedOn;

  int get progressPercent =>
      pages <= 0 ? 0 : (pagesRead * 100 / pages).floor().clamp(0, 100);

  factory ShelfBook.fromSupabase(Map<String, dynamic> row) {
    final joinedBook = row['books'];
    if (joinedBook is! Map<String, dynamic>) {
      throw const FormatException('Shelf record is missing its book details.');
    }

    DateTime? parseDate(dynamic value) {
      if (value == null) return null;
      return DateTime.tryParse(value.toString());
    }

    return ShelfBook(
      id: (row['id'] as num).toInt(),
      book: Book(
        olid: joinedBook['olid']?.toString() ?? '',
        title: joinedBook['title']?.toString() ?? 'Untitled',
        author: joinedBook['author']?.toString() ?? '',
        coverUrl: joinedBook['cover_url']?.toString() ?? '',
        pages: (joinedBook['pages'] as num?)?.toInt() ?? 0,
        year: (joinedBook['year'] as num?)?.toInt(),
      ),
      status: row['status']?.toString() ?? 'Want to read',
      pages: (row['pages'] as num?)?.toInt() ?? 0,
      pagesRead: (row['pages_read'] as num?)?.toInt() ?? 0,
      rating: (row['rating'] as num?)?.toInt() ?? 0,
      notes: row['notes']?.toString() ?? '',
      addedOn: parseDate(row['added_on']),
      startedOn: parseDate(row['started_on']),
      finishedOn: parseDate(row['finished_on']),
    );
  }
}

class Recommendation {
  const Recommendation({required this.book, required this.reason});

  final Book book;
  final String reason;
}

class ReadingStats {
  const ReadingStats({
    required this.booksRead,
    required this.reading,
    required this.pages,
    required this.averageRating,
    required this.ratingCounts,
    required this.monthlyBooks,
    required this.authors,
    required this.dailyPages,
    required this.streak,
    required this.pagesPerDay,
    required this.yearPages,
  });

  final int booksRead;
  final int reading;
  final int pages;
  final double averageRating;
  final Map<int, int> ratingCounts;
  final List<({String label, int count})> monthlyBooks;
  final List<({String author, int count})> authors;
  final Map<DateTime, int> dailyPages;
  final int streak;
  final int pagesPerDay;
  final int yearPages;

  factory ReadingStats.fromBooks(
    List<ShelfBook> books,
    Map<String, int> pagesByDay, {
    DateTime? now,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final readBooks = books.where((book) => book.status == 'Read').toList();
    final readingBooks =
        books.where((book) => book.status == 'Reading').toList();
    final totalPages = readBooks.fold<int>(0, (total, book) => total + book.pages) +
        readingBooks.fold<int>(
          0,
          (total, book) =>
              total + (book.pages > 0 ? book.pagesRead.clamp(0, book.pages) : 0),
        );

    final rated = readBooks.where((book) => book.rating > 0).toList();
    final averageRating = rated.isEmpty
        ? 0.0
        : rated.fold<int>(0, (total, book) => total + book.rating) /
            rated.length;
    final ratingCounts = <int, int>{for (var rating = 1; rating <= 5; rating++) rating: 0};
    for (final book in rated) {
      ratingCounts[book.rating.clamp(1, 5)] =
          ratingCounts[book.rating.clamp(1, 5)]! + 1;
    }

    final monthlyCounts = <(int, int), int>{};
    for (final book in readBooks) {
      final finished = book.finishedOn;
      if (finished != null) {
        final key = (finished.year, finished.month);
        monthlyCounts[key] = (monthlyCounts[key] ?? 0) + 1;
      }
    }
    final currentMonth = today.year * 12 + today.month - 1;
    final monthLabels = const [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final monthlyBooks = List.generate(12, (index) {
      final absoluteMonth = currentMonth - (11 - index);
      final year = absoluteMonth ~/ 12;
      final month = absoluteMonth % 12 + 1;
      return (
        label: monthLabels[month - 1],
        count: monthlyCounts[(year, month)] ?? 0,
      );
    });

    final authorCounts = <String, int>{};
    for (final book in readBooks) {
      final author = book.book.author.split(',').first.trim();
      if (author.isNotEmpty) {
        authorCounts[author] = (authorCounts[author] ?? 0) + 1;
      }
    }
    final authors = authorCounts.entries
        .map((entry) => (author: entry.key, count: entry.value))
        .toList()
      ..sort((a, b) => b.count.compareTo(a.count));

    final dailyPages = <DateTime, int>{};
    for (final entry in pagesByDay.entries) {
      final day = DateTime.tryParse(entry.key);
      if (day != null) {
        final key = _dateOnly(day);
        dailyPages[key] = (dailyPages[key] ?? 0) + entry.value;
      }
    }
    dailyPages.updateAll((_, pages) => pages < 0 ? 0 : pages);

    var streak = 0;
    var streakDay = dailyPages[today] != null && dailyPages[today]! > 0
        ? today
        : today.subtract(const Duration(days: 1));
    while ((dailyPages[streakDay] ?? 0) > 0) {
      streak++;
      streakDay = streakDay.subtract(const Duration(days: 1));
    }

    final last30 = dailyPages.entries
        .where((entry) =>
            today.difference(entry.key).inDays >= 0 &&
            today.difference(entry.key).inDays < 30)
        .fold<int>(0, (total, entry) => total + entry.value);
    final yearPages = dailyPages.entries
        .where((entry) =>
            today.difference(entry.key).inDays >= 0 &&
            today.difference(entry.key).inDays < 365)
        .fold<int>(0, (total, entry) => total + entry.value);

    return ReadingStats(
      booksRead: readBooks.length,
      reading: readingBooks.length,
      pages: totalPages,
      averageRating: averageRating,
      ratingCounts: ratingCounts,
      monthlyBooks: monthlyBooks,
      authors: authors.take(5).toList(),
      dailyPages: dailyPages,
      streak: streak,
      pagesPerDay: (last30 / 30).round(),
      yearPages: yearPages,
    );
  }
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);
