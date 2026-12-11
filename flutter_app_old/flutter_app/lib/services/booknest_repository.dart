import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/book.dart';

class BooknestRepository {
  BooknestRepository(this._client);

  static const statuses = ['Want to read', 'Reading', 'Read'];

  final SupabaseClient _client;

  String get _userId {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw StateError('Sign in before accessing your bookshelf.');
    }
    return userId;
  }

  Future<List<ShelfBook>> listBooks() async {
    final rows = await _client
        .from('user_books')
        .select(
          'id, user_id, book_id, status, pages, pages_read, rating, notes, '
          'added_on, started_on, finished_on, '
          'books!inner(olid, title, author, cover_url, pages, year)',
        )
        .eq('user_id', _userId)
        .order('added_on', ascending: false);
    return rows
        .map((row) => ShelfBook.fromSupabase(row))
        .toList(growable: false);
  }

  Future<Map<String, int>> readingByDay() async {
    final rows = await _client
        .from('reading_logs')
        .select('day, pages')
        .eq('user_id', _userId);
    final totals = <String, int>{};
    for (final row in rows) {
      final day = row['day'].toString();
      totals[day] = (totals[day] ?? 0) + (row['pages'] as num).toInt();
    }
    totals.updateAll((_, pages) => pages < 0 ? 0 : pages);
    return totals;
  }

  Future<bool> addBook(Book book, String status) async {
    if (!statuses.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unknown shelf status.');
    }
    final existingCatalogBook = await _client
        .from('books')
        .select('id')
        .eq('olid', book.olid)
        .maybeSingle();

    final catalogBook = existingCatalogBook ??
        await _client
            .from('books')
            .insert({
              'olid': book.olid,
              'title': book.title,
              'author': book.author,
              'cover_url': book.coverUrl,
              'pages': book.pages,
              'year': book.year,
            })
            .select('id')
            .single();
    final bookId = (catalogBook['id'] as num).toInt();
    final alreadyOnShelf = await _client
        .from('user_books')
        .select('id')
        .eq('user_id', _userId)
        .eq('book_id', bookId)
        .maybeSingle();
    if (alreadyOnShelf != null) return false;

    final today = DateTime.now().toIso8601String().substring(0, 10);
    await _client.from('user_books').insert({
      'user_id': _userId,
      'book_id': bookId,
      'status': status,
      'pages': book.pages,
      'pages_read': status == 'Read' ? book.pages : 0,
      'rating': 0,
      'notes': '',
      'added_on': today,
      'started_on': status == 'Want to read' ? null : today,
      'finished_on': status == 'Read' ? today : null,
    });
    return true;
  }

  Future<void> updateBook(
    ShelfBook book, {
    required String status,
    required int pages,
    required int pagesRead,
    required int rating,
    required String notes,
  }) async {
    if (!statuses.contains(status)) {
      throw ArgumentError.value(status, 'status', 'Unknown shelf status.');
    }
    final safePages = pages < 0 ? 0 : pages;
    var safePagesRead = pagesRead.clamp(0, safePages);
    if (status == 'Read' && safePages > 0) safePagesRead = safePages;
    if (status == 'Want to read') safePagesRead = 0;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    final startedOn = status == 'Want to read'
        ? null
        : book.startedOn?.toIso8601String().substring(0, 10) ?? today;
    final finishedOn = status == 'Read'
        ? book.finishedOn?.toIso8601String().substring(0, 10) ?? today
        : null;

    await _client.from('user_books').update({
      'status': status,
      'pages': safePages,
      'pages_read': safePagesRead,
      'rating': rating.clamp(0, 5),
      'notes': notes,
      'started_on': startedOn,
      'finished_on': finishedOn,
    }).eq('id', book.id).eq('user_id', _userId);

    final delta = safePagesRead - book.pagesRead;
    if (delta != 0) {
      await _client.from('reading_logs').insert({
        'user_id': _userId,
        'user_book_id': book.id,
        'day': today,
        'pages': delta,
      });
    }
  }

  Future<void> deleteBook(int shelfId) async {
    await _client
        .from('user_books')
        .delete()
        .eq('id', shelfId)
        .eq('user_id', _userId);
  }
}
