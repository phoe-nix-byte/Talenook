"""For you: embedding-based recommendations with a personal rating model.

1. Your books -> text (title, author, subjects, description) -> embeddings.
2. Candidates: books sharing your top subjects/authors (Google Books first,
   Open Library as a fallback), minus anything already on your shelf.
3. Score each candidate:
   - cosine similarity to your rating-weighted taste vector, and
   - a predicted rating from a Ridge model trained on your own ratings
     (only when you have enough ratings for it to beat a simple baseline).
4. Rank by predicted rating (or by similarity when there's no model yet).

See services/taste_model.py for the modelling details.
"""

import re
from concurrent.futures import ThreadPoolExecutor
from functools import lru_cache

import numpy as np
import requests

from services import book_details, db, google_books
from services.book_search import HEADERS, SEARCH_URL, _parse
from services.embeddings import embed_books
from services.taste_model import MIN_RATINGS, fit_rating_model, labelled, taste_vector, taste_weights

WORK_URL = "https://openlibrary.org{key}.json"
DUPLICATE_SIM = 0.80  # same author + this cosine similarity = same book
FIELDS = "key,title,author_name,cover_i,number_of_pages_median,first_publish_year,subject"

# Subjects that say nothing about taste
SKIP = {
    "fiction", "accessible book", "protected daisy", "in library",
    "large type books", "open library staff picks", "general",
}


def _usable(subject):
    s = subject.strip()
    return (
        s.lower() not in SKIP
        and ":" not in s
        and '"' not in s
        and len(s) <= 40
    )


# ---------- Your shelf ----------

def taste_profile(books):
    """Hashable snapshot of the shelf books that say something about taste.

    Each entry: (olid, title, author, status, rating). Empty = nothing to go on.
    Used as the cache key for recommend(), so changing a rating refreshes it.
    """
    useful = {b["olid"] for b, _ in taste_weights(books) + labelled(books)}
    return tuple(
        (b["olid"], b["title"], b.get("author") or "", b["status"], float(b["rating"] or 0))
        for b in books if b["olid"] in useful
    )


@lru_cache(maxsize=512)
def _subjects(olid):
    if not olid.startswith("/works/"):
        return ()
    try:
        r = requests.get(WORK_URL.format(key=olid), headers=HEADERS, timeout=10)
        r.raise_for_status()
        return tuple(r.json().get("subjects", []))
    except requests.RequestException:
        return ()


@lru_cache(maxsize=512)
def _google_categories(olid):
    """Google Books categories, e.g. ("Fiction / Thrillers / Psychological",)."""
    if not google_books.is_google_id(olid):
        return ()
    try:
        r = requests.get(
            f"{google_books.VOLUMES_URL}/{olid[len(google_books.ID_PREFIX):]}",
            params=google_books._params(), timeout=10,
        )
        r.raise_for_status()
        cats = r.json().get("volumeInfo", {}).get("categories", [])
    except (requests.RequestException, ValueError):
        return ()
    # "Fiction / Thrillers / Psychological" -> "Psychological thrillers"-ish leaf
    return tuple(c.split("/")[-1].strip() for c in cats if c)


def _enrich(book):
    """Add subjects + description (both cached) to one of your books."""
    b = dict(book)
    b["subjects"] = _subjects(b["olid"]) or _google_categories(b["olid"])
    try:
        b["description"] = book_details.get_description(b)
    except Exception:  # network trouble: title/author/subjects still work
        b["description"] = ""
    return b


# ---------- Candidates ----------

# Words that mark an edition, not a different book
EDITION_WORDS = re.compile(
    r"\b(a novel|the novel|novel|edition|deluxe|anniversary|illustrated|annotated|"
    r"unabridged|abridged|paperback|hardcover|mass market|collector'?s|special|"
    r"revised|expanded|updated|classics?|penguin|vintage|movie tie-?in|tie-?in|"
    r"large print|ebook|\d+(st|nd|rd|th)|"
    r"spanish|french|german|italian|portuguese|english|version|translation)\b"
)
ARTICLES = re.compile(r"^(the|a|an)\s+")
NAME_SUFFIXES = {"md", "phd", "jr", "sr", "ii", "iii", "dr"}


def _norm_title(title):
    """'The Body Keeps the Score: Brain, Mind...' -> 'body keeps the score'."""
    t = (title or "").lower()
    t = re.sub(r"[(\[].*?([)\]]|$)", " ", t)   # (Serie Azul), [Paperback]
    t = re.split(r":| - | – | — ", t)[0]       # subtitles
    t = EDITION_WORDS.sub(" ", t)
    t = re.sub(r"[^a-z0-9가-힣]+", " ", t).strip()
    return ARTICLES.sub("", t).strip()


def _author(book):
    """First author's last name: 'Bessel A. van der Kolk M.D.' -> 'kolk'.
    Handles 'Hoover, Colleen' style too (comma-separated = last name first
    only when the part before the comma is a single word)."""
    raw = (book.get("author") or "").lower()
    first = raw.split(",")[0]
    words = [w for w in re.sub(r"[^a-z가-힣 ]+", " ", first).split() if w not in NAME_SUFFIXES and len(w) > 1]
    if len(words) == 1:
        return words[0]        # "Hoover, Colleen" or a one-word name
    return words[-1] if words else ""


def _keys(book):
    """Keys that identify a book across editions and publishers.

    One (title, author) key per title part, so "El cuento número trece /
    The Thirteenth Tale" matches the English book, plus a title-only key
    for titles distinctive enough (2+ words) to match without the author.
    """
    parts = re.split(r"\s[/|=]\s", book.get("title") or "")
    titles = {_norm_title(p) for p in parts} - {""}
    keys = {(t, _author(book)) for t in titles}
    keys |= {(t, "*") for t in titles if len(t.split()) >= 2}
    return keys


def _search_ol(query, limit):
    params = {"q": query, "limit": limit, "fields": FIELDS, "sort": "rating", "lang": "en"}
    r = requests.get(SEARCH_URL, params=params, headers=HEADERS, timeout=20)
    r.raise_for_status()
    books = []
    for d in r.json().get("docs", []):
        if d.get("key"):
            b = _parse(d)
            b["subjects"] = tuple(d.get("subject", []))[:15]
            books.append(b)
    return books


def _google_en(query, limit):
    """Google Books search, English editions only."""
    params = google_books._params(
        q=query, maxResults=min(limit, 40), printType="books", langRestrict="en",
    )
    r = requests.get(google_books.VOLUMES_URL, params=params, timeout=10)
    r.raise_for_status()
    return [
        google_books.parse(i) for i in r.json().get("items", [])
        if i.get("id") and i.get("volumeInfo", {}).get("language") == "en"
    ]


def _search(google_query, ol_query, limit):
    """Google Books (comes with descriptions); Open Library if that fails."""
    try:
        found = _google_en(google_query, limit)
        if found:
            return found
    except (requests.RequestException, ValueError):
        pass
    try:
        return _search_ol(ol_query, limit)
    except requests.RequestException:
        return []


def top_subjects(mine, n=4):
    scores = {}
    for b, w in mine:
        if w <= 0:
            continue
        for s in b["subjects"][:15]:
            if _usable(s):
                scores[s.strip()] = scores.get(s.strip(), 0) + w
    return sorted(scores, key=scores.get, reverse=True)[:n]


def top_authors(mine, n=3):
    scores = {}
    for b, w in mine:
        a = (b.get("author") or "").split(",")[0].strip()
        if a and w >= 1:  # 4★ and up
            scores[a] = scores.get(a, 0) + w
    return sorted(scores, key=scores.get, reverse=True)[:n]


def gather_candidates(mine, owned_keys, per_query=30):
    subjects, authors = top_subjects(mine), top_authors(mine)
    queries = [(f'subject:"{s}"', f'subject:"{s}"') for s in subjects]
    queries += [(f'inauthor:"{a}"', f'author:"{a}"') for a in authors]
    sources = [("subject", s) for s in subjects] + [("author", a) for a in authors]

    with ThreadPoolExecutor(max_workers=6) as pool:
        results = list(pool.map(lambda q: _search(q[0], q[1], per_query), queries))

    candidates, seen = [], set(owned_keys)
    for source, found in zip(sources, results):
        for b in found:
            keys = _keys(b)
            if b.get("cover_url") and keys and not keys & seen:
                seen |= keys
                b["source"] = source  # which query found it, for the feed's section titles
                candidates.append(b)
    return candidates


# ---------- Recommend ----------

def recommend(profile, limit=24):
    """(recommendations, info) for a taste_profile() snapshot.

    Each recommendation is a book dict plus:
      reason     - title of your liked book it is closest to
      similarity - cosine similarity to your taste vector (-1..1)
      predicted  - predicted rating 0.5-5, or None without a model
      source     - ("subject", name) or ("author", name): the query that found it
    info: mode ("model" | "cosine"), n_rated, min_ratings and, when a model
    was trained, alpha / loo_mae / baseline_mae.
    """
    info = {"mode": "cosine", "n_rated": 0, "min_ratings": MIN_RATINGS}
    shelf = [
        dict(olid=o, title=t, author=a, status=s, rating=r)
        for o, t, a, s, r in profile
    ]
    if not shelf:
        return [], info

    with ThreadPoolExecutor(max_workers=6) as pool:
        shelf = list(pool.map(_enrich, shelf))

    weighted = taste_weights(shelf)
    rated = labelled(shelf)
    info["n_rated"] = len(rated)

    # Everything you own (all shelves), so it's never recommended
    owned_keys = set().union(*(_keys(b) for b in db.list_books()))
    cands = gather_candidates(weighted, owned_keys)
    if not cands:
        return [], info
    db.catalog_insert_many(cands)  # keeps descriptions for the book page

    # Embeddings (cached in the DB after the first run)
    emb = embed_books(shelf + cands)
    idx = {b["olid"]: i for i, b in enumerate(shelf)}
    cand_emb = emb[len(shelf):]

    # 1. Cosine similarity to the taste vector
    w_emb = np.array([emb[idx[b["olid"]]] for b, _ in weighted])
    taste = taste_vector(w_emb, [w for _, w in weighted])
    if taste is None:
        return [], info
    similarity = cand_emb @ taste

    liked = [b for b, w in weighted if w > 0]
    liked_emb = np.array([emb[idx[b["olid"]]] for b in liked])
    closest = (cand_emb @ liked_emb.T).argmax(axis=1)

    # 2. Personal rating model
    predicted = None
    rated_emb = np.array([emb[idx[b["olid"]]] for b, _ in rated]) if rated else None
    model = fit_rating_model(rated_emb, [r for _, r in rated]) if rated else None
    if model:
        info.update(alpha=model.alpha, loo_mae=model.loo_mae,
                    baseline_mae=model.baseline_mae)
        if model.useful:
            info["mode"] = "model"
            predicted = model.predict(cand_emb)

    # 3. Rank: predicted rating first, similarity breaks ties
    score = predicted + 0.01 * similarity if predicted is not None else similarity
    order = np.argsort(-score)

    # Drop other editions/translations: same author + nearly the same text,
    # either as a book you own or as a better-ranked candidate
    mine_by_author = {}
    for b in shelf:
        mine_by_author.setdefault(_author(b), []).append(emb[idx[b["olid"]]])
    kept = []
    for i in order:
        a = _author(cands[i])
        same_author = mine_by_author.get(a, []) + [cand_emb[j] for j in kept if _author(cands[j]) == a]
        if any(float(cand_emb[i] @ v) >= DUPLICATE_SIM for v in same_author):
            continue
        kept.append(i)
        if len(kept) == limit:
            break

    out = []
    for i in kept:
        b = dict(cands[i])
        b["reason"] = liked[closest[i]]["title"]
        b["similarity"] = float(similarity[i])
        b["predicted"] = float(predicted[i]) if predicted is not None else None
        out.append(b)
    return out, info
