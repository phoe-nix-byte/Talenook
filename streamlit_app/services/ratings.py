"""Public ratings (what other readers think) for the book page."""

import requests
import streamlit as st

from services import google_books
from services.book_search import HEADERS

OL_RATINGS_URL = "https://openlibrary.org{key}/ratings.json"


def _open_library(olid):
    r = requests.get(OL_RATINGS_URL.format(key=olid), headers=HEADERS, timeout=10)
    r.raise_for_status()
    summary = r.json().get("summary", {})
    if summary.get("count"):
        return round(summary["average"], 2), summary["count"]
    return None


@st.cache_data(ttl=24 * 3600, show_spinner=False)
def public_rating(olid, title, author):
    """{"average": 4.1, "count": 230, "source": "Google Books"} or None."""
    if google_books.is_google_id(olid):
        sources = [
            ("Google Books", lambda: _from_volume(olid)),
            ("Google Books", lambda: google_books.find_rating(title, author)),
        ]
    else:
        sources = [
            ("Open Library", lambda: _open_library(olid)),
            ("Google Books", lambda: google_books.find_rating(title, author)),
        ]

    for source, fetch in sources:
        try:
            found = fetch()
        except (requests.RequestException, ValueError, KeyError):
            continue
        if found:
            return {"average": found[0], "count": found[1], "source": source}
    return None


def _from_volume(olid):
    v = google_books.get_volume(olid)
    return (v["avg_rating"], v["ratings_count"]) if v["ratings_count"] else None
