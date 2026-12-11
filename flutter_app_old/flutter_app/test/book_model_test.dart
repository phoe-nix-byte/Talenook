import 'package:flutter_test/flutter_test.dart';

import 'package:booknest/models/book.dart';

void main() {
  test('parses Open Library book metadata', () {
    final book = Book.fromOpenLibrary({
      'key': '/works/OL1W',
      'title': 'A Story',
      'author_name': ['Writer One', 'Writer Two', 'Writer Three'],
      'cover_i': 123,
      'number_of_pages_median': 240,
      'first_publish_year': 2020,
      'subject': ['Adventure'],
    });

    expect(book.olid, '/works/OL1W');
    expect(book.title, 'A Story');
    expect(book.author, 'Writer One, Writer Two');
    expect(book.coverUrl, 'https://covers.openlibrary.org/b/id/123-M.jpg');
    expect(book.pages, 240);
    expect(book.year, 2020);
    expect(book.subjects, ['Adventure']);
  });
}
