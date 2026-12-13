import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/book_note.dart';

/// Your notes for a book on your shelves (book_notes table).
class NoteService {
  final _db = Supabase.instance.client;

  /// Newest note first.
  Future<List<BookNote>> notesFor(int userBookId) async {
    final rows = await _db
        .from('book_notes')
        .select('id, body, page, created_at')
        .eq('user_book_id', userBookId)
        .order('created_at', ascending: false);
    return [for (final row in rows) BookNote.fromRow(row)];
  }

  Future<void> add(
    int userBookId,
    String body, {
    int? page,
    DateTime? createdAt,
  }) async {
    await _db.from('book_notes').insert({
      'user_book_id': userBookId,
      'body': body.trim(),
      'page': page,
      if (createdAt != null) 'created_at': createdAt.toUtc().toIso8601String(),
    });
  }

  Future<void> update(BookNote note, String body, {int? page}) async {
    await _db
        .from('book_notes')
        .update({
          'body': body.trim(),
          'page': page,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', note.id);
  }

  Future<void> delete(BookNote note) async {
    await _db.from('book_notes').delete().eq('id', note.id);
  }
}
