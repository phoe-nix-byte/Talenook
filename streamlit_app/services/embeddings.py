"""Sentence embeddings for books, cached in the SQLite DB.

Each book becomes one 384-number vector (all-MiniLM-L6-v2, runs locally on
CPU). The text embedded is "title. by author. subjects. description".
Vectors are L2-normalised, so cosine similarity is just a dot product.

Embeddings are stored in their own table (book_embedding) and re-computed
only when the book's text or the model changes.
"""

import hashlib
from contextlib import closing
from functools import lru_cache

import numpy as np

from services import db

MODEL_NAME = "sentence-transformers/all-MiniLM-L6-v2"
DIM = 384
MAX_DESC_CHARS = 1500  # the model only reads ~256 tokens anyway


def _init_table():
    with closing(db._connect()) as conn:
        conn.execute("""
            CREATE TABLE IF NOT EXISTS book_embedding (
                olid      TEXT PRIMARY KEY,   -- same id as catalog.olid
                model     TEXT NOT NULL,
                text_hash TEXT NOT NULL,      -- re-embed when the text changes
                vec       BLOB NOT NULL       -- float32 bytes, length DIM
            )
        """)
        conn.commit()


@lru_cache(maxsize=1)
def _model():
    # Imported here so the app starts fast; first call downloads ~90 MB once
    from sentence_transformers import SentenceTransformer
    return SentenceTransformer(MODEL_NAME, device="cpu")


def book_text(book):
    """The text that represents a book for the embedding model."""
    parts = [book.get("title") or ""]
    if book.get("author"):
        parts.append(f"by {book['author']}")
    subjects = book.get("subjects") or ()
    if subjects:
        parts.append(", ".join(list(subjects)[:12]))
    desc = (book.get("description") or "").strip()
    if desc:
        parts.append(desc[:MAX_DESC_CHARS])
    return ". ".join(p for p in parts if p)


def _hash(text):
    return hashlib.sha1(f"{MODEL_NAME}|{text}".encode()).hexdigest()


def embed_books(books):
    """Matrix (len(books), DIM), one normalised row per book, in order.

    Uses cached vectors where the text is unchanged; embeds the rest in
    one batch and saves them.
    """
    if not books:
        return np.zeros((0, DIM), dtype=np.float32)
    _init_table()

    texts = [book_text(b) for b in books]
    hashes = [_hash(x) for x in texts]
    ids = [b["olid"] for b in books]

    with closing(db._connect()) as conn:
        marks = ",".join("?" * len(ids))
        rows = conn.execute(
            f"SELECT olid, text_hash, vec FROM book_embedding WHERE olid IN ({marks})",
            ids,
        ).fetchall()
    cached = {r["olid"]: (r["text_hash"], r["vec"]) for r in rows}

    out = np.zeros((len(books), DIM), dtype=np.float32)
    todo = []
    for i, (olid, h) in enumerate(zip(ids, hashes)):
        hit = cached.get(olid)
        if hit and hit[0] == h:
            out[i] = np.frombuffer(hit[1], dtype=np.float32)
        else:
            todo.append(i)

    if todo:
        vecs = _model().encode(
            [texts[i] for i in todo],
            batch_size=32,
            normalize_embeddings=True,
            show_progress_bar=False,
        ).astype(np.float32)
        with closing(db._connect()) as conn:
            conn.executemany(
                """INSERT INTO book_embedding (olid, model, text_hash, vec)
                   VALUES (?, ?, ?, ?)
                   ON CONFLICT(olid) DO UPDATE SET
                       model = excluded.model,
                       text_hash = excluded.text_hash,
                       vec = excluded.vec""",
                [(ids[i], MODEL_NAME, hashes[i], v.tobytes()) for i, v in zip(todo, vecs)],
            )
            conn.commit()
        out[todo] = vecs

    return out
