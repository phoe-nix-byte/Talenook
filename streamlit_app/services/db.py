"""SQLite storage: a shared book catalog + the user's own shelf."""

import sqlite3
from contextlib import closing
from datetime import date
from pathlib import Path

DB_PATH = Path(__file__).resolve().parent.parent / "data" / "bookshelf.db"
STATUSES = ["Want to read", "Reading", "Read", "Not for me"]

SHELF_SELECT = """
    SELECT s.id, s.status, s.pages, s.pages_read, s.rating, s.notes,
           s.added_on, s.started_on, s.finished_on,
           c.olid, c.title, c.author, c.cover_url, c.year
    FROM shelf s JOIN catalog c ON c.id = s.catalog_id
"""


def _connect():
    DB_PATH.parent.mkdir(exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def _run(sql, params=(), fetch=False):
    with closing(_connect()) as conn:
        cur = conn.execute(sql, params)
        conn.commit()
        return [dict(r) for r in cur.fetchall()] if fetch else cur.lastrowid


def init_db():
    with closing(_connect()) as conn:
        conn.executescript("""
            -- Every book people can find when searching
            CREATE TABLE IF NOT EXISTS catalog (
                id        INTEGER PRIMARY KEY AUTOINCREMENT,
                olid      TEXT UNIQUE NOT NULL,   -- Open Library work id
                title     TEXT NOT NULL,
                author    TEXT DEFAULT '',
                cover_url TEXT DEFAULT '',
                pages     INTEGER DEFAULT 0,
                year      INTEGER
            );

            -- Only the books the user put on their shelf
            CREATE TABLE IF NOT EXISTS shelf (
                id          INTEGER PRIMARY KEY AUTOINCREMENT,
                catalog_id  INTEGER UNIQUE NOT NULL REFERENCES catalog(id),
                status      TEXT NOT NULL DEFAULT 'Want to read',
                pages       INTEGER DEFAULT 0,
                pages_read  INTEGER DEFAULT 0,
                rating      INTEGER DEFAULT 0,    -- 0 = not rated
                notes       TEXT DEFAULT '',
                added_on    TEXT,
                started_on  TEXT,
                finished_on TEXT
            );

            -- One row per progress change: feeds the dashboard heatmap
            CREATE TABLE IF NOT EXISTS reading_log (
                id       INTEGER PRIMARY KEY AUTOINCREMENT,
                shelf_id INTEGER NOT NULL,
                day      TEXT NOT NULL,
                pages    INTEGER NOT NULL
            );
        """)

        # One-time: give books that already have progress a starting entry
        if conn.execute("PRAGMA user_version").fetchone()[0] < 1:
            conn.execute("""
                INSERT INTO reading_log (shelf_id, day, pages)
                SELECT id, COALESCE(finished_on, started_on, added_on), pages_read
                FROM shelf
                WHERE pages_read > 0
            """)
            conn.execute("PRAGMA user_version = 1")

        # v2: book descriptions (NULL = not fetched yet, '' = none found)
        if conn.execute("PRAGMA user_version").fetchone()[0] < 2:
            cols = {r[1] for r in conn.execute("PRAGMA table_info(catalog)")}
            if "description" not in cols:
                conn.execute("ALTER TABLE catalog ADD COLUMN description TEXT")
            conn.execute("PRAGMA user_version = 2")
        conn.commit()


# ---------- Catalog ----------

def catalog_insert_many(books):
    """Insert books into the cataloge and fill missing page counts."""
    rows = [
        (b["olid"], 
         b["title"], 
         b.get("author", ""), 
         b.get("cover_url", ""),
         b.get("pages") or 0, 
         b.get("year"),
         b.get("description") or None,
         )
        for b in books if b.get("olid")
    ]
    with closing(_connect()) as conn:
        conn.executemany(
            """
            INSERT INTO catalog
                (olid, title, author, cover_url, pages, year, description)
            VALUES (?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(olid) DO UPDATE SET
                description = COALESCE(catalog.description, excluded.description),
                pages = CASE
                    WHEN catalog.pages = 0 AND excluded.pages > 0
                    THEN excluded.pages
                    ELSE catalog.pages
                END
            """,
            rows,
        )
        conn.commit()
        return conn.total_changes


def get_description(olid):
    """None if never fetched, '' if fetched but none found."""
    rows = _run("SELECT description FROM catalog WHERE olid = ?", (olid,), fetch=True)
    return rows[0]["description"] if rows else None


def set_description(olid, description):
    _run("UPDATE catalog SET description = ? WHERE olid = ?", (description, olid))


def catalog_count():
    return _run("SELECT COUNT(*) AS n FROM catalog", fetch=True)[0]["n"]


_PUNCT = ".,:;'’!?()\"-"


def _strip_sql(expr):
    expr = f"lower({expr})"
    for ch in _PUNCT:
        escaped = ch.replace(chr(39), chr(39) * 2)
        expr = f"REPLACE({expr}, '{escaped}', '')"
    return expr


def _strip(text):
    return "".join(ch for ch in text.lower() if ch not in _PUNCT)


def search_catalog(query, limit=12):
    words = _strip(query).split()
    if not words:
        return []
    haystack = _strip_sql("title || ' ' || author")
    where = " AND ".join(f"{haystack} LIKE ?" for _ in words)
    params = [f"%{word}%" for word in words] + [" ".join(words) + "%", limit]
    return _run(
        f"""SELECT olid, title, author, cover_url, pages, year FROM catalog
            WHERE {where}
            ORDER BY ({_strip_sql("title")} LIKE ?) DESC, id
            LIMIT ?""",
        params,
        fetch=True,
    )


# ---------- Shelf ----------

def list_books():
    return _run(SHELF_SELECT + " ORDER BY s.added_on DESC, s.id DESC", fetch=True)


def get_book(shelf_id):
    rows = _run(SHELF_SELECT + " WHERE s.id = ?", (shelf_id,), fetch=True)
    return rows[0] if rows else None


def add_book(book, status):
    """Put a catalog book on the shelf. Returns None if already there."""
    catalog_insert_many([book])
    cat = _run(
        "SELECT id, pages FROM catalog WHERE olid = ?", (book["olid"],), fetch=True
    )[0]

    if _run("SELECT id FROM shelf WHERE catalog_id = ?", (cat["id"],), fetch=True):
        return None

    today = date.today().isoformat()
    pages = cat["pages"] or 0

    return _run(
        """INSERT INTO shelf
           (catalog_id, status, pages, pages_read, added_on, started_on, finished_on)
           VALUES (?,?,?,?,?,?,?)""",
        (
            cat["id"], status, pages,
            pages if status == "Read" else 0,
            today,
            today if status in ("Reading", "Read") else None,
            today if status == "Read" else None,
        ),
    )


def update_book(shelf_id, status, pages, pages_read, rating, notes):
    row = get_book(shelf_id)
    today = date.today().isoformat()
    old_pages_read = row["pages_read"] or 0

    if status == "Read" and pages:
        pages_read = pages
    if status == "Want to read":
        pages_read = 0

    if status == "Want to read":
        started = None
    elif status == "Not for me":
        started = row["started_on"]
    else:
        started = row["started_on"] or today
    finished = (row["finished_on"] or today) if status == "Read" else None

    _run(
        """UPDATE shelf SET status=?, pages=?, pages_read=?, rating=?, notes=?,
           started_on=?, finished_on=? WHERE id=?""",
        (status, pages, pages_read, rating, notes, started, finished, shelf_id),
    )

    log_reading(shelf_id, (pages_read or 0) - old_pages_read)


def delete_book(shelf_id):
    _run("DELETE FROM reading_log WHERE shelf_id = ?", (shelf_id,))
    _run("DELETE FROM shelf WHERE id = ?", (shelf_id,))


# ---------- Reading log ----------

def log_reading(shelf_id, delta):
    """Record pages read today (negative if the page number was corrected down)."""
    if delta:
        _run(
            "INSERT INTO reading_log (shelf_id, day, pages) VALUES (?, ?, ?)",
            (shelf_id, date.today().isoformat(), delta),
        )


def reading_by_day():
    """{'2026-12-05': 42, ...}: pages read per day."""
    rows = _run(
        "SELECT day, SUM(pages) AS pages FROM reading_log GROUP BY day",
        fetch=True,
    )
    return {r["day"]: max(r["pages"], 0) for r in rows}