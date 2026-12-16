import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/community.dart';

/// Readers' notes and Share your thoughts (see community.sql).
/// Other readers' names and ids never reach the app.
class CommunityService {
  final _db = Supabase.instance.client;

  // ----- Readers' notes ------------------------------------------------------

  /// Is "Share my notes for this book" on?
  Future<bool> sharesNotes(int userBookId) async {
    final row = await _db
        .from('user_books')
        .select('share_notes')
        .eq('id', userBookId)
        .single();
    return row['share_notes'] == true;
  }

  Future<void> setShareNotes(int userBookId, bool share) async {
    await _db
        .from('user_books')
        .update({'share_notes': share})
        .eq('id', userBookId);
  }

  /// Other readers' shared notes, by page. Empty until you finish the book.
  Future<List<ReaderNote>> readersNotes(int userBookId) async {
    final rows = await _db.rpc(
      'readers_notes',
      params: {'p_user_book_id': userBookId},
    );
    return [
      for (final row in rows as List)
        ReaderNote.fromRow(row as Map<String, dynamic>),
    ];
  }

  Future<void> reportNote(ReaderNote note) async {
    await _db.rpc('report_note', params: {'p_note_id': note.id});
  }

  Future<void> hideNoteWriter(ReaderNote note) async {
    await _db.rpc('hide_reader', params: {'p_note_id': note.id});
  }

  // ----- Share your thoughts -------------------------------------------------

  /// Other readers' comments, newest first.
  Future<List<BookComment>> comments(int userBookId) async {
    final rows = await _db.rpc(
      'book_comments_for',
      params: {'p_user_book_id': userBookId},
    );
    return [
      for (final row in rows as List)
        BookComment.fromRow(row as Map<String, dynamic>),
    ];
  }

  Future<MyComment?> myComment(int userBookId) async {
    final row = await _db
        .from('book_comments')
        .select('id, body, spoiler')
        .eq('user_book_id', userBookId)
        .maybeSingle();
    return row == null ? null : MyComment.fromRow(row);
  }

  Future<void> saveComment(
    int userBookId,
    MyComment? existing,
    String body, {
    required bool spoiler,
  }) async {
    if (existing == null) {
      await _db.from('book_comments').insert({
        'user_book_id': userBookId,
        'body': body.trim(),
        'spoiler': spoiler,
      });
    } else {
      await _db
          .from('book_comments')
          .update({
            'body': body.trim(),
            'spoiler': spoiler,
            'updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', existing.id);
    }
  }

  Future<void> deleteComment(MyComment comment) async {
    await _db.from('book_comments').delete().eq('id', comment.id);
  }

  Future<void> reportComment(BookComment comment) async {
    await _db.rpc('report_comment', params: {'p_comment_id': comment.id});
  }

  Future<void> markSpoiler(BookComment comment) async {
    await _db.rpc('mark_spoiler', params: {'p_comment_id': comment.id});
  }

  Future<void> hideCommentWriter(BookComment comment) async {
    await _db.rpc('hide_reader', params: {'p_comment_id': comment.id});
  }
}
