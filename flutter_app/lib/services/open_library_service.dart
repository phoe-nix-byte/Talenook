import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import '../models/book.dart';

class OpenLibraryService {
  OpenLibraryService({http.Client? client}) : _client = client ?? http.Client();

  static const _searchUri = 'https://openlibrary.org/search.json';
  static const _workUri = 'https://openlibrary.org';
  static const _headers = {'User-Agent': 'Booknest/1.0 (book discovery app)'};
  static const _searchFields =
      'key,title,author_name,cover_i,number_of_pages_median,first_publish_year';
  static const _recommendationFields =
      'key,title,author_name,cover_i,number_of_pages_median,first_publish_year,subject';
  static const _ignoredSubjects = {
    'fiction',
    'accessible book',
    'protected daisy',
    'in library',
    'large type books',
    'open library staff picks',
    'general',
  };
  static const _stopWords = {
    'a',
    'an',
    'and',
    'are',
    'as',
    'at',
    'be',
    'by',
    'for',
    'from',
    'in',
    'is',
    'it',
    'of',
    'on',
    'or',
    'that',
    'the',
    'this',
    'to',
    'with',
  };

  final http.Client _client;

  Future<List<Book>> search(String query, {int limit = 20}) async {
    final response = await _client
        .get(
          Uri.parse(_searchUri).replace(
            queryParameters: {
              'q': query,
              'limit': '$limit',
              'fields': _searchFields,
            },
          ),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Open Library search failed (${response.statusCode}).',
      );
    }
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final docs = payload['docs'] as List? ?? const [];
    return docs
        .whereType<Map<String, dynamic>>()
        .map(Book.fromOpenLibrary)
        .where((book) => book.olid.isNotEmpty)
        .toList(growable: false);
  }

  Future<List<Recommendation>> recommend(List<ShelfBook> shelf) async {
    final finished = shelf
        .where((book) => book.status == 'Read' || book.status == 'Reading')
        .toList();
    var liked = finished.where((book) => book.rating >= 4).toList();
    if (liked.isEmpty) {
      liked = finished.where((book) => book.rating == 0).toList();
    }
    if (liked.isEmpty) return const [];

    final likedSubjects = <ShelfBook, List<String>>{};
    for (final book in liked) {
      likedSubjects[book] = await _fetchSubjects(book.book.olid);
    }
    final usableLiked = likedSubjects.entries
        .where((entry) => _document(entry.value).isNotEmpty)
        .toList();
    if (usableLiked.isEmpty) return const [];

    final subjectWeights = <String, double>{};
    for (final entry in usableLiked) {
      final weight = (entry.key.rating == 0 ? 3 : entry.key.rating).toDouble();
      for (final subject in entry.value.take(15)) {
        if (_isUsable(subject)) {
          final cleanSubject = subject.trim();
          subjectWeights[cleanSubject] =
              (subjectWeights[cleanSubject] ?? 0) + weight;
        }
      }
    }
    final topSubjects = subjectWeights.keys.toList()
      ..sort((a, b) => subjectWeights[b]!.compareTo(subjectWeights[a]!));
    final likedIds = usableLiked.map((entry) => entry.key.book.olid).toSet();
    final candidates = <String, Book>{};

    for (final subject in topSubjects.take(3)) {
      final results = await _searchSubject(subject);
      for (final book in results) {
        if (book.coverUrl.isNotEmpty &&
            !likedIds.contains(book.olid) &&
            !candidates.containsKey(book.olid) &&
            _document(book.subjects).isNotEmpty) {
          candidates[book.olid] = book;
        }
      }
    }
    if (candidates.isEmpty) return const [];

    final candidateBooks = candidates.values.toList();
    final likedDocuments = usableLiked
        .map((entry) => _document(entry.value))
        .toList();
    final allDocuments = [
      ...likedDocuments,
      ...candidateBooks.map((book) => _document(book.subjects)),
    ];
    final vectors = _tfidfVectors(allDocuments);
    final ranked = <({int index, double score, int likedIndex})>[];
    for (
      var candidateIndex = 0;
      candidateIndex < candidateBooks.length;
      candidateIndex++
    ) {
      var bestScore = 0.0;
      var bestLikedIndex = 0;
      for (var likedIndex = 0; likedIndex < usableLiked.length; likedIndex++) {
        final rating = usableLiked[likedIndex].key.rating == 0
            ? 3.0
            : usableLiked[likedIndex].key.rating.toDouble();
        final score =
            _cosine(
              vectors[usableLiked.length + candidateIndex],
              vectors[likedIndex],
            ) *
            rating /
            5;
        if (score > bestScore) {
          bestScore = score;
          bestLikedIndex = likedIndex;
        }
      }
      if (bestScore > 0) {
        ranked.add((
          index: candidateIndex,
          score: bestScore,
          likedIndex: bestLikedIndex,
        ));
      }
    }
    ranked.sort((a, b) => b.score.compareTo(a.score));
    return ranked
        .take(12)
        .map((rank) {
          return Recommendation(
            book: candidateBooks[rank.index],
            reason: usableLiked[rank.likedIndex].key.book.title,
          );
        })
        .toList(growable: false);
  }

  Future<List<String>> _fetchSubjects(String olid) async {
    final uri = Uri.parse('$_workUri$olid.json');
    final response = await _client
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Could not load book subjects (${response.statusCode}).',
      );
    }
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    return (payload['subjects'] as List? ?? const [])
        .map((value) => value.toString())
        .toList(growable: false);
  }

  Future<List<Book>> _searchSubject(String subject) async {
    final response = await _client
        .get(
          Uri.parse(_searchUri).replace(
            queryParameters: {
              'q': 'subject:"$subject"',
              'limit': '30',
              'fields': _recommendationFields,
              'sort': 'rating',
            },
          ),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'Could not load recommendations (${response.statusCode}).',
      );
    }
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final docs = payload['docs'] as List? ?? const [];
    return docs
        .whereType<Map<String, dynamic>>()
        .map(Book.fromOpenLibrary)
        .where((book) => book.olid.isNotEmpty)
        .toList(growable: false);
  }

  bool _isUsable(String value) {
    final subject = value.trim();
    return !_ignoredSubjects.contains(subject.toLowerCase()) &&
        !subject.contains(':') &&
        !subject.contains('"') &&
        subject.length <= 40;
  }

  String _document(List<String> subjects) =>
      subjects.where(_isUsable).map((value) => value.trim()).join(' ');

  List<Map<String, double>> _tfidfVectors(List<String> documents) {
    final tokenized = documents.map(_tokens).toList();
    final documentFrequency = <String, int>{};
    for (final tokens in tokenized) {
      for (final token in tokens.keys) {
        documentFrequency[token] = (documentFrequency[token] ?? 0) + 1;
      }
    }

    return tokenized
        .map((tokens) {
          final vector = <String, double>{};
          var magnitudeSquared = 0.0;
          for (final entry in tokens.entries) {
            final idf =
                math.log(
                  (documents.length + 1) /
                      ((documentFrequency[entry.key] ?? 0) + 1),
                ) +
                1;
            final weight = (1 + math.log(entry.value)) * idf;
            vector[entry.key] = weight;
            magnitudeSquared += weight * weight;
          }
          final magnitude = math.sqrt(magnitudeSquared);
          if (magnitude > 0) {
            vector.updateAll((_, value) => value / magnitude);
          }
          return vector;
        })
        .toList(growable: false);
  }

  Map<String, int> _tokens(String document) {
    final result = <String, int>{};
    for (final match in RegExp(
      r'[a-z0-9]+',
    ).allMatches(document.toLowerCase())) {
      final token = match.group(0)!;
      if (token.length > 1 && !_stopWords.contains(token)) {
        result[token] = (result[token] ?? 0) + 1;
      }
    }
    return result;
  }

  double _cosine(Map<String, double> first, Map<String, double> second) {
    var score = 0.0;
    for (final entry in first.entries) {
      score += entry.value * (second[entry.key] ?? 0);
    }
    return score;
  }
}
