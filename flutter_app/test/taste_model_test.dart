// ignore_for_file: avoid_print

import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:booknest/services/taste_model.dart';

/// Fake "embeddings": random 384-number vectors where the first number
/// secretly decides how much you like a book.
List<double> fakeVector(Random random, double liking) {
  final v = [for (var i = 0; i < 384; i++) random.nextDouble() * 0.2 - 0.1];
  v[0] = liking;
  final n = sqrt(v.fold(0.0, (s, x) => s + x * x));
  return [for (final x in v) x / n];
}

void main() {
  final random = Random(1);

  // 20 rated books: thrillers by "Ann Lee" you loved, sci-fi you didn't.
  final shelf = [
    for (var i = 0; i < 10; i++)
      TasteBook(
        id: 'loved$i',
        title: 'Loved thriller $i',
        author: 'Ann Lee',
        shelf: 'Read',
        rating: 4.5 + (i.isEven ? 0.5 : 0),
        genres: const ['Fiction', 'Thrillers'],
        vector: fakeVector(random, 1),
      ),
    for (var i = 0; i < 10; i++)
      TasteBook(
        id: 'meh$i',
        title: 'Meh sci-fi $i',
        author: 'Bo Park',
        shelf: 'Read',
        rating: 1.5 + (i.isEven ? 0.5 : 0),
        genres: const ['Fiction', 'Science Fiction'],
        vector: fakeVector(random, -1),
      ),
  ];

  test('learns a useful rating model from 20 ratings', () {
    final model = TasteModel.learn(shelf)!;
    expect(model.ratedCount, 20);
    expect(model.usefulModel, isNotNull);
    print(
      'Rating model: leave-one-out error '
      '${model.ratingModel!.looError.toStringAsFixed(2)}★ '
      '(guessing your average: '
      '${model.ratingModel!.baselineError.toStringAsFixed(2)}★)',
    );
  });

  test('ranks a loved author + genre above a disliked one', () {
    final model = TasteModel.learn(shelf)!;
    final ranked = model.rank([
      Candidate(
        id: 'new-scifi',
        author: 'Bo Park',
        genres: const ['Science Fiction'],
        vector: fakeVector(random, -1),
      ),
      Candidate(
        id: 'new-thriller',
        author: 'Ann Lee',
        genres: const ['Thrillers'],
        vector: fakeVector(random, 1),
      ),
    ]);
    for (final s in ranked) {
      print(
        '${s.candidate.id}: total ${s.total.toStringAsFixed(2)}, '
        'predicted ${s.predicted?.toStringAsFixed(1)}★, '
        'author ${s.authorScore.toStringAsFixed(1)}, '
        'genre ${s.genreScore.toStringAsFixed(1)}, '
        'because you liked "${s.because}"',
      );
    }
    expect(ranked.first.candidate.id, 'new-thriller');
    expect(ranked.first.predicted!, greaterThan(4));
    expect(ranked.first.authorScore, 1);
    expect(ranked.first.genreScore, 1);
    expect(ranked.last.authorScore, -1);
  });

  test('with only 2 ratings it still ranks by similarity', () {
    final model = TasteModel.learn(shelf.take(2).toList())!;
    expect(model.usefulModel, isNull);
    final ranked = model.rank([
      Candidate(
        id: 'far',
        author: 'X',
        genres: const [],
        vector: fakeVector(random, -1),
      ),
      Candidate(
        id: 'close',
        author: 'Y',
        genres: const [],
        vector: fakeVector(random, 1),
      ),
    ]);
    expect(ranked.first.candidate.id, 'close');
  });
}
