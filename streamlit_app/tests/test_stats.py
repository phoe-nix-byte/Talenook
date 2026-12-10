from datetime import date, timedelta

from services.stats import compute_stats
from services.recommend import taste_profile


def make_book(**overrides):
    book = {
        "status": "Read", "pages": 300, "pages_read": 300,
        "rating": 4, "finished_on": None, "author": "Jane Austen",
    }
    book.update(overrides)
    return book


def test_counts_and_pages():
    books = [
        make_book(),
        make_book(status="Reading", pages=200, pages_read=50),
        make_book(status="Want to read", pages=100, pages_read=0),
    ]
    s = compute_stats(books, {})
    assert s["books_read"] == 1
    assert s["reading"] == 1
    assert s["pages"] == 350        # 300 finished + 50 in progress


def test_average_rating_and_distribution():
    s = compute_stats([make_book(rating=4), make_book(rating=5)], {})
    assert s["avg_rating"] == 4.5
    assert dict(s["rating_rows"])["5 ★"] == 1


def test_top_author():
    books = [make_book(author="Jane Austen, Other"), make_book()]
    assert compute_stats(books, {})["authors"][0] == ("Jane Austen", 2)


def test_streak_counts_consecutive_days():
    today = date.today()
    log = {
        today.isoformat(): 10,
        (today - timedelta(days=1)).isoformat(): 20,
        (today - timedelta(days=2)).isoformat(): 5,
    }
    assert compute_stats([make_book()], log)["streak"] == 3


def test_streak_stops_at_a_gap():
    today = date.today()
    log = {
        today.isoformat(): 10,
        (today - timedelta(days=2)).isoformat(): 5,
    }
    assert compute_stats([make_book()], log)["streak"] == 1


def test_pages_per_day_uses_last_30_days():
    log = {date.today().isoformat(): 300}
    assert compute_stats([make_book()], log)["pages_per_day"] == 10


def test_book_finished_today_shows_in_current_month():
    book = make_book(finished_on=date.today().isoformat())
    month = date.today().strftime("%b")
    assert compute_stats([book], {})["monthly"][-1] == (month, 1)


def test_taste_profile_keeps_rated_and_finished_books():
    books = [
        {"status": "Read", "rating": 5, "olid": "/works/OL1W", "title": "A"},
        {"status": "Read", "rating": 2, "olid": "/works/OL2W", "title": "B"},
        {"status": "Want to read", "rating": 0, "olid": "/works/OL3W", "title": "C"},
    ]
    assert taste_profile(books) == (
        ("/works/OL1W", "A", "", "Read", 5.0),
        ("/works/OL2W", "B", "", "Read", 2.0),
    )


def test_taste_profile_keeps_unrated_finished_books():
    books = [{"status": "Read", "rating": 0, "olid": "/works/OL1W", "title": "A"}]
    assert taste_profile(books) == (("/works/OL1W", "A", "", "Read", 0.0),)


def test_taste_profile_counts_not_for_me_and_skips_unrated_wishlist():
    books = [
        {"status": "Not for me", "rating": 0, "olid": "/works/OL1W", "title": "A", "author": "X"},
        {"status": "Want to read", "rating": 0, "olid": "/works/OL2W", "title": "B"},
    ]
    assert taste_profile(books) == (("/works/OL1W", "A", "X", "Not for me", 0.0),)