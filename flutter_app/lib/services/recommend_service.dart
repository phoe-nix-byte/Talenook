import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';
import '../models/book_details.dart';
import '../models/shelf_book.dart';
import 'book_details_service.dart';
import 'shelf_service.dart';

/// One row on the For you tab, e.g. "More by Min Jin Lee".
class RecRow {
  const RecRow({required this.kind, required this.name, required this.books});

  /// 'author' or 'subject' (used to pick the row title).
  final String kind;

  /// The author or subject this row is about.
  final String name;
  final List<Book> books;
}

/// For you, version 1: learns which authors and subjects you like from
/// your ratings, then finds more books by them on Google Books.
///
/// How a book on your shelf counts ("weight"):
///   rated 5 → +2.5, rated 4 → +1.5, rated 3 → +0.5, rated 2 or less → minus,
///   finished or reading without a rating → +1, Not for me → -1.5.
/// Authors and subjects with the most weight get a row.
/// (Version 2 will add book embeddings, like the Streamlit app.)
class RecommendService {
  static const _googleKey = String.fromEnvironment('GOOGLE_BOOKS_API_KEY');

  final _shelves = ShelfService();
  final _details = BookDetailsService();

  static double weight(ShelfBook item) {
    if (item.shelf == 'Not for me') {
      return item.rating > 0 ? item.rating - 3 : -1.5;
    }
    if (item.shelf != 'Read' && item.shelf != 'Reading') return 0;
    return item.rating > 0 ? item.rating - 2.5 : 1;
  }

  Future<List<RecRow>> forYou() async {
    final mine = await _shelves.myBooks();
    final liked = mine.where((b) => weight(b) > 0).toList()
      ..sort((a, b) => weight(b).compareTo(weight(a)));
    if (liked.isEmpty) return [];

    // Skip anything already on your shelves (same id or same title+author).
    final seen = <String>{
      for (final b in mine) ...[b.book.id, _key(b.book)],
    };

    // ---- Favourite authors ----
    final authorScore = <String, double>{};
    for (final item in mine) {
      final author = item.book.author.split(',').first.trim();
      if (author.isEmpty) continue;
      authorScore[author] = (authorScore[author] ?? 0) + weight(item);
    }
    final topAuthors = _top(authorScore, 2);

    // ---- Favourite subjects (from your 5 best-liked books) ----
    final subjectScore = <String, double>{};
    final detailsList = await Future.wait(
      liked
          .take(5)
          .map(
            (b) => _details.load(b.book).catchError((_) => const BookDetails()),
          ),
    );
    for (var i = 0; i < detailsList.length; i++) {
      for (final subject in detailsList[i].categories.take(4)) {
        if (_usableSubject(subject)) {
          subjectScore[subject] =
              (subjectScore[subject] ?? 0) + weight(liked[i]);
        }
      }
    }
    final topSubjects = _top(subjectScore, 2);

    // ---- Search Google Books for each row at the same time ----
    final queries = [
      for (final a in topAuthors) ('author', a, 'inauthor:"$a"'),
      for (final s in topSubjects) ('subject', s, 'subject:"$s"'),
    ];
    final results = await Future.wait(
      queries.map((q) => _google(q.$3).catchError((_) => <Book>[])),
    );

    final rows = <RecRow>[];
    for (var i = 0; i < queries.length; i++) {
      final books = <Book>[];
      for (final book in results[i]) {
        if (book.coverUrl.isEmpty) continue; // rows look best with covers
        if (seen.add(book.id) && seen.add(_key(book))) books.add(book);
        if (books.length == 12) break;
      }
      if (books.length >= 2) {
        rows.add(
          RecRow(kind: queries[i].$1, name: queries[i].$2, books: books),
        );
      }
    }
    return rows;
  }

  Future<List<Book>> _google(String query) async {
    final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
      'q': query,
      'maxResults': '30',
      'printType': 'books',
      'orderBy': 'relevance',
      if (_googleKey.isNotEmpty) 'key': _googleKey,
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return [];
    final items = (jsonDecode(response.body)['items'] as List?) ?? [];
    return [
      for (final item in items)
        if (item is Map<String, dynamic>) Book.fromGoogleBooks(item),
    ];
  }

  static List<String> _top(Map<String, double> scores, int n) {
    final positive = scores.entries.where((e) => e.value > 0).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return positive.take(n).map((e) => e.key).toList();
  }

  /// Same book in another edition: compare simplified title + first author.
  static String _key(Book book) {
    final title = book.title.toLowerCase().split(RegExp(r'[:(]')).first;
    final author = book.author.split(',').first.toLowerCase();
    return '${title.replaceAll(RegExp(r'[^a-z0-9가-힣]'), '')}|${author.trim()}';
  }

  /// Subjects that say nothing about taste.
  static bool _usableSubject(String s) {
    const skip = {
      'fiction',
      'general',
      'accessible book',
      'in library',
      'large type books',
    };
    return !skip.contains(s.toLowerCase()) &&
        !s.contains(':') &&
        s.length <= 40;
  }
}
