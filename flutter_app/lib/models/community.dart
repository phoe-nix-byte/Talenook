/// A note another reader shared. No name, no date: just the words and page.
class ReaderNote {
  const ReaderNote({required this.id, required this.body, this.page});

  final int id;
  final String body;
  final int? page;

  factory ReaderNote.fromRow(Map<String, dynamic> row) => ReaderNote(
    id: (row['id'] as num).toInt(),
    body: row['body']?.toString() ?? '',
    page: (row['page'] as num?)?.toInt(),
  );
}

/// Another reader's thoughts on a book, with their stars (0 = not rated).
class BookComment {
  const BookComment({
    required this.id,
    required this.body,
    required this.rating,
    required this.reading,
    required this.spoiler,
  });

  final int id;
  final String body;
  final double rating;

  /// The writer was still reading the book (shown as a "Reading" tag).
  final bool reading;

  /// True = blurred until you tap it.
  final bool spoiler;

  factory BookComment.fromRow(Map<String, dynamic> row) => BookComment(
    id: (row['id'] as num).toInt(),
    body: row['body']?.toString() ?? '',
    rating: (row['rating'] as num?)?.toDouble() ?? 0,
    reading: row['reading'] == true,
    spoiler: row['spoiler'] == true,
  );
}

/// Your own comment on a book.
class MyComment {
  const MyComment({
    required this.id,
    required this.body,
    required this.spoiler,
  });

  final int id;
  final String body;
  final bool spoiler;

  factory MyComment.fromRow(Map<String, dynamic> row) => MyComment(
    id: (row['id'] as num).toInt(),
    body: row['body']?.toString() ?? '',
    spoiler: row['spoiler'] == true,
  );
}

/// Words that often give the story away. Used to gently ask
/// "Does this have spoilers?" before posting. Not a block, just a nudge.
final _spoilerWords = RegExp(
  r"\b(ending|ended|ends|the end|dies|died|death|dead|kill(s|ed|er)?|murder(er|ed)?|twist|turns out|reveal(s|ed)?|epilogue|last (chapter|page)|final (chapter|page)|in the end|betray(s|ed)?)\b",
  caseSensitive: false,
);

bool mightSpoil(String text) => _spoilerWords.hasMatch(text);
