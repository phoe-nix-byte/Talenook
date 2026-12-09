"""Google Books search.

The API key is read from .streamlit/secrets.toml (GOOGLE_BOOKS_API_KEY).
Without a key Google Books shares a tiny public quota that is often used
up, so the app falls back to Open Library when Google fails.
"""

import html
import os
import re

import requests

VOLUMES_URL = "https://www.googleapis.com/books/v1/volumes"
ID_PREFIX = "gb:"  # Google books are stored in the catalog as "gb:<volume id>"


def api_key():
    """Key from Streamlit secrets, or the GOOGLE_BOOKS_API_KEY env variable."""
    try:
        import streamlit as st
        key = st.secrets.get("GOOGLE_BOOKS_API_KEY", "")
    except Exception:  # no secrets.toml, or not running inside Streamlit
        key = ""
    return key or os.environ.get("GOOGLE_BOOKS_API_KEY", "")


def is_google_id(book_id):
    return bool(book_id) and book_id.startswith(ID_PREFIX)


def _params(**extra):
    key = api_key()
    return {**extra, "key": key} if key else extra


def _cover(info):
    links = info.get("imageLinks") or {}
    url = links.get("thumbnail") or links.get("smallThumbnail") or ""
    return url.replace("http://", "https://", 1)


def _year(info):
    date = info.get("publishedDate") or ""
    return int(date[:4]) if date[:4].isdigit() else None


def clean_html(text):
    """Google descriptions can contain <p>, <br>, <b> etc."""
    text = re.sub(r"<\s*(br|/p)\s*/?>", "\n\n", text or "", flags=re.I)
    text = re.sub(r"<[^>]+>", "", text)
    text = html.unescape(text)
    return re.sub(r"\n{3,}", "\n\n", text).strip()


def parse(item):
    """One Google Books volume -> the same book dict the rest of the app uses."""
    info = item.get("volumeInfo", {})
    return {
        "olid": ID_PREFIX + item["id"],
        "title": info.get("title", "Untitled"),
        "author": ", ".join(info.get("authors", [])[:2]),
        "cover_url": _cover(info),
        "pages": info.get("pageCount") or 0,
        "year": _year(info),
        "description": clean_html(info.get("description")),
        "avg_rating": info.get("averageRating"),
        "ratings_count": info.get("ratingsCount") or 0, 
    }


def search(query, limit=20):
    params = _params(q=query, maxResults=min(limit, 40), printType="books")
    r = requests.get(VOLUMES_URL, params=params, timeout=10)
    r.raise_for_status()
    return [parse(i) for i in r.json().get("items", []) if i.get("id")]


def get_volume(book_id):
    """Full details for one book (book_id is "gb:<volume id>")."""
    volume_id = book_id[len(ID_PREFIX):]
    r = requests.get(f"{VOLUMES_URL}/{volume_id}", params=_params(), timeout=10)
    r.raise_for_status()
    return parse(r.json())


def find_description(title, author):
    """Description for a book we only know by title/author (Open Library books)."""
    if not title:
        return ""
    q = f'intitle:"{title}"'
    if author:
        q += f' inauthor:"{author.split(",")[0].strip()}"'
    params = _params(q=q, maxResults=5, printType="books")
    r = requests.get(VOLUMES_URL, params=params, timeout=10)
    r.raise_for_status()
    for item in r.json().get("items", []):
        desc = item.get("volumeInfo", {}).get("description")
        if desc:
            return clean_html(desc)
    return ""

def find_rating(title, author):
    """(average, count) from the best Google match by title/author, or None."""
    if not title:
        return None
    q = f'intitle:"{title}"'
    if author:
        q += f' inauthor:"{author.split(",")[0].strip()}"'
    params = _params(q=q, maxResults=5, printType="books")
    r = requests.get(VOLUMES_URL, params=params, timeout=10)
    r.raise_for_status()
    for item in r.json().get("items", []):
        info = item.get("volumeInfo", {})
        if info.get("ratingsCount"):
            return info["averageRating"], info["ratingsCount"]
    return None
