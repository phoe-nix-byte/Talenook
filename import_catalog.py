"""One-time (re-runnable) import: fills the catalog with popular books.

Run:  python3 import_catalog.py
"""

import time

import requests

from services import db
from services.book_search import fetch_remote

SUBJECTS = [
    "fantasy", "science fiction", "romance", "mystery", "thriller",
    "historical fiction", "horror", "young adult", "classics", "literary fiction",
    "biography", "memoir", "history", "science", "psychology",
    "self help", "business", "philosophy", "poetry", "graphic novels",
]
PAGES_PER_SUBJECT = 3  # 100 books per page


def main():
    db.init_db()

    for subject in SUBJECTS:
        for page in range(1, PAGES_PER_SUBJECT + 1):
            query = f'subject:"{subject}" language:eng'
            try:
                try:
                    books = fetch_remote(query, 100, page, sort="want_to_read")
                except requests.HTTPError:
                    books = fetch_remote(query, 100, page)  # sort not accepted
            except requests.RequestException as e:
                print(f"  skipped {subject} p{page}: {e}")
                continue

            # keep only books that have a cover and an author
            books = [b for b in books if b["cover_url"] and b["author"]]
            added = db.catalog_insert_many(books)
            print(f"{subject:<20} page {page}: +{added} new")
            time.sleep(1)  # be polite to the API

    print(f"\nCatalog now has {db.catalog_count()} books.")


if __name__ == "__main__":
    main()