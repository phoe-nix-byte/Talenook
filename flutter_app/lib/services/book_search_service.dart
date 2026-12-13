import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/book.dart';

/// Searches Google Books first, and Open Library if Google fails or finds
/// nothing (same as the Streamlit app).
class BookSearchService {
  /// From supabase.env.json. Search still works without it, with a
  /// smaller daily limit.
  static const _googleKey = String.fromEnvironment('GOOGLE_BOOKS_API_KEY');

  Future<List<Book>> search(String query) async {
    try {
      final results = await _searchGoogle(query);
      if (results.isNotEmpty) return results;
    } catch (_) {
      // Quota used up or network problem: try Open Library instead.
    }
    return _searchOpenLibrary(query);
  }

  Future<List<Book>> _searchGoogle(String query) async {
    final uri = Uri.https('www.googleapis.com', '/books/v1/volumes', {
      'q': query,
      'maxResults': '20',
      'printType': 'books',
      if (_googleKey.isNotEmpty) 'key': _googleKey,
    });
    final data = await _getJson(uri);
    final items = data['items'] as List? ?? [];
    return [
      for (final item in items)
        if (item is Map<String, dynamic>) Book.fromGoogleBooks(item),
    ];
  }

  Future<List<Book>> _searchOpenLibrary(String query) async {
    final uri = Uri.https('openlibrary.org', '/search.json', {
      'q': query,
      'limit': '20',
      'fields': 'key,title,author_name,cover_i,number_of_pages_median,first_publish_year',
    });
    final data = await _getJson(uri);
    final docs = data['docs'] as List? ?? [];
    return [
      for (final doc in docs)
        if (doc is Map<String, dynamic>) Book.fromOpenLibrary(doc),
    ];
  }

  Future<Map<String, dynamic>> _getJson(Uri uri) async {
    final response = await http.get(uri).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw Exception('Search failed (${response.statusCode})');
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
