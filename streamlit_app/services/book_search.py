"""Search the local catalog first; top it up from Open Library when needed."""

import requests

from services import db, google_books

SEARCH_URL = "https://openlibrary.org/search.json"
HEADERS = {"User-Agent": "MyBookshelfApp (replace-with-your-email@example.com)"}
FIELDS = "key,title,author_name,cover_i,number_of_pages_median,first_publish_year"


def _parse(doc):
    cover = doc.get("cover_i")
    return {
        "olid": doc.get("key"),
        "title": doc.get("title", "Untitled"),
        "author": ", ".join(doc.get("author_name", [])[:2]),
        "cover_url": (
            f"https://covers.openlibrary.org/b/id/{cover}-M.jpg" if cover else ""
        ),
        "pages": doc.get("number_of_pages_median") or 0,
        "year": doc.get("first_publish_year"),
    }


def fetch_remote(query, limit=100, page=1, sort=None):
    params = {"q": query, "limit": limit, "page": page, "fields": FIELDS}
    if sort:
        params["sort"] = sort
    r = requests.get(SEARCH_URL, params=params, headers=HEADERS, timeout=20)
    r.raise_for_status()
    return [_parse(d) for d in r.json().get("docs", []) if d.get("key")]

def fetch_online(query, limit=20):
    """Google Books first; Open Library if Google fails or finds nothing."""
    try:
        books = google_books.search(query, limit)
        if books:
            return books
    except (requests.RequestException, ValueError):
        pass  # no key / quota used up / offline: try Open Library
    return fetch_remote(query, limit=limit)

def search_books(query, limit=12):
    """Local catalog first (instant). If it has few matches, fetch more
    online, save them to the catalog, and search again."""
    results = db.search_catalog(query, limit)
    if len(results) >= 5:
        return results

    try:
        db.catalog_insert_many(fetch_online(query))
    except requests.RequestException:
        pass  # offline: just use what we already have

    return db.search_catalog(query, limit)

def deep_search(query, limit=40):
    """Enter pressed: always ask Google/Open Library for more, then return up to `limit`."""
    try:
        db.catalog_insert_many(fetch_online(query, limit=limit))
    except requests.RequestException:
        pass
    return db.search_catalog(query, limit)