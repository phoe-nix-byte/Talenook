/// One note you saved for a book (a row of book_notes).
class BookNote {
  const BookNote({
    required this.id,
    required this.body,
    required this.createdAt,
    this.page,
  });

  final int id;
  final String body;

  /// Page the line is from, if you added one.
  final int? page;
  final DateTime createdAt;

  factory BookNote.fromRow(Map<String, dynamic> row) => BookNote(
    id: (row['id'] as num).toInt(),
    body: row['body']?.toString() ?? '',
    page: (row['page'] as num?)?.toInt(),
    createdAt: DateTime.parse(row['created_at'].toString()).toLocal(),
  );
}
