import 'package:flutter_test/flutter_test.dart';

import 'package:booknest/models/book.dart';

ShelfBook makeBook({
  String status = 'Read',
  int pages = 300,
  int pagesRead = 300,
  int rating = 4,
  String author = 'Jane Austen',
  DateTime? finishedOn,
}) {
  return ShelfBook(
    id: 1,
    book: Book(
      olid: '/works/OL1W',
      title: 'Pride and Prejudice',
      author: author,
      coverUrl: '',
      pages: pages,
      year: null,
    ),
    status: status,
    pages: pages,
    pagesRead: pagesRead,
    rating: rating,
    notes: '',
    addedOn: null,
    startedOn: null,
    finishedOn: finishedOn,
  );
}

void main() {
  test('counts finished and in-progress pages separately', () {
    final stats = ReadingStats.fromBooks([
      makeBook(),
      makeBook(status: 'Reading', pages: 200, pagesRead: 50),
      makeBook(status: 'Want to read', pages: 100, pagesRead: 0),
    ], const {});

    expect(stats.booksRead, 1);
    expect(stats.reading, 1);
    expect(stats.pages, 350);
  });

  test('computes average rating, author counts, and monthly finishes', () {
    final today = DateTime(2026, 12, 8);
    final stats = ReadingStats.fromBooks(
      [
        makeBook(finishedOn: today),
        makeBook(
          rating: 5,
          author: 'Jane Austen, Another Author',
          finishedOn: today,
        ),
      ],
      const {},
      now: today,
    );

    expect(stats.averageRating, 4.5);
    expect(stats.ratingCounts[5], 1);
    expect(stats.authors.first.author, 'Jane Austen');
    expect(stats.authors.first.count, 2);
    expect(stats.monthlyBooks.last.count, 2);
  });

  test('counts a reading streak through yesterday and stops at a gap', () {
    final today = DateTime(2026, 12, 8);
    final stats = ReadingStats.fromBooks(
      [makeBook()],
      {'2026-12-07': 20, '2026-12-06': 10, '2026-12-04': 8},
      now: today,
    );

    expect(stats.streak, 2);
    expect(stats.pagesPerDay, 1);
  });
}
