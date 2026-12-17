import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart' show debugPrint;

/// A book's embedding (384 numbers) and its genres.
class Embedded {
  const Embedded(this.vector, this.genres);

  final List<double> vector;
  final List<String> genres;
}

/// What to embed for one book.
class BookToEmbed {
  const BookToEmbed({
    required this.text,
    this.genres = const [],
    this.title = '',
    this.author = '',
    this.isbn,
  });

  final String text;
  final List<String> genres;

  /// Title, author and ISBN let the function find the book on Hardcover
  /// (better genres and moods). All optional.
  final String title;
  final String author;
  final String? isbn;
}

/// Turns books into embeddings with the `embed-books` Edge Function.
/// Books with similar text get similar numbers, so "how close are two
/// books" becomes simple maths. The function remembers every book it has
/// seen, so each book is only embedded once.
class EmbeddingService {
  static const _lookupBatch = 100;
  static const _embedBatch = 1; // the function embeds at most 20 per call

  /// The text that represents a book, same recipe as the Streamlit app:
  /// "Title. by Author. Genre, genre. Description".
  static String bookText({
    required String title,
    required String author,
    List<String> genres = const [],
    String? description,
  }) {
    final desc = description?.trim() ?? '';
    final parts = <String>[
      title,
      if (author.isNotEmpty) 'by $author',
      if (genres.isNotEmpty) genres.take(12).join(', '),
      if (desc.isNotEmpty) desc.length > 600 ? desc.substring(0, 600) : desc,
    ];
    return parts.where((p) => p.isNotEmpty).join('. ');
  }

  /// Books the function already knows (no text needed). Unknown ids are
  /// simply left out of the result.
  Future<Map<String, Embedded>> lookup(List<String> ids) async {
    final batches = _chunks(ids.map((id) => {'id': id}).toList(), _lookupBatch);
    final parts = await Future.wait(batches.map(_call));
    return {for (final part in parts) ...part};
  }

  /// Embeds books (uses the cache when the text hasn't changed).
  Future<Map<String, Embedded>> embed(Map<String, BookToEmbed> books) async {
    final items = [
      for (final e in books.entries)
        if (e.value.text.trim().isNotEmpty)
          {
            'id': e.key,
            'text': e.value.text,
            'genres': e.value.genres,
            'title': e.value.title,
            'author': e.value.author,
            if (e.value.isbn != null) 'isbn': e.value.isbn!,
          },
    ];
    final batches = _chunks(items, _embedBatch);
    final result = <String, Embedded>{};
    // 3 calls at a time, so the function doesn't run out of memory.
    for (var i = 0; i < batches.length; i += 3) {
      final parts = await Future.wait(
        batches.skip(i).take(3).map(
          (batch) => _call(batch).catchError((Object e) {
            debugPrint('embed-books failed: $e');
            return <String, Embedded>{};
          }),
        ),
      );
      for (final part in parts) {
        result.addAll(part);
      }
    }
    return result;
  }

  Future<Map<String, Embedded>> _call(List<Map<String, Object>> batch) async {
    final response = await Supabase.instance.client.functions.invoke(
      'embed-books',
      body: {'books': batch},
    );
    final data = response.data as Map;
    final vectors = (data['vectors'] as Map?) ?? {};
    final genres = (data['genres'] as Map?) ?? {};
    return {
      for (final e in vectors.entries)
        e.key.toString(): Embedded(
          [for (final n in e.value as List) (n as num).toDouble()],
          [for (final g in (genres[e.key] as List?) ?? []) g.toString()],
        ),
    };
  }

  static List<List<T>> _chunks<T>(List<T> items, int size) => [
    for (var i = 0; i < items.length; i += size)
      items.sublist(i, i + size > items.length ? items.length : i + size),
  ];
}
