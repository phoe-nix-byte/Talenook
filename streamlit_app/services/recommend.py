"""Preference-based recommendations: Open Library subjects + TF-IDF cosine similarity."""

from functools import lru_cache

import numpy as np
import requests
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

from services.book_search import HEADERS, SEARCH_URL, _parse

WORK_URL = "https://openlibrary.org{key}.json"
FIELDS = "key,title,author_name,cover_i,number_of_pages_median,first_publish_year,subject"

# Subjects that say nothing about taste (TF-IDF down-weights these too)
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


def taste_profile(books):
    """(olid, weight, title) for the books that define the user's taste."""
    finished = [b for b in books if b["status"] in ("Read", "Reading")]
    chosen = [b for b in finished if (b["rating"] or 0) >= 4]

    if not chosen:  # nothing rated highly yet: use books read but not rated
        chosen = [b for b in finished if not b["rating"]]

    return tuple(
        (b["olid"], float(b["rating"] or 3), b["title"]) for b in chosen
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


def _search(query, limit):
    """Open Library search that also returns each book's subjects."""
    params = {"q": query, "limit": limit, "fields": FIELDS, "sort": "rating"}
    r = requests.get(SEARCH_URL, params=params, headers=HEADERS, timeout=20)
    r.raise_for_status()

    books = []
    for d in r.json().get("docs", []):
        if d.get("key"):
            b = _parse(d)
            b["subjects"] = tuple(d.get("subject", []))
            books.append(b)
    return books


def _doc(subjects):
    return " ".join(s.strip() for s in subjects if _usable(s))


def top_subjects(liked, n=3):
    """Most common subjects across liked books: used to gather candidates."""
    scores = {}
    for _, weight, _, subs in liked:
        for s in subs[:15]:
            if _usable(s):
                scores[s.strip()] = scores.get(s.strip(), 0) + weight
    return sorted(scores, key=scores.get, reverse=True)[:n]


def recommend(profile, per_subject=30, limit=24):
    # 1. Liked books with their subject text
    liked = []
    for olid, weight, title in profile:
        subs = _subjects(olid)
        if _doc(subs):
            liked.append((olid, weight, title, subs))
    if not liked:
        return []

    liked_ids = {l[0] for l in liked}

    # 2. Gather candidates from the user's top subjects
    candidates = {}
    for subject in top_subjects(liked):
        try:
            found = _search(f'subject:"{subject}"', per_subject)
        except requests.RequestException:
            continue
        for b in found:
            if (
                b["cover_url"]
                and b["olid"] not in liked_ids
                and b["olid"] not in candidates
                and _doc(b["subjects"])
            ):
                candidates[b["olid"]] = b

    cands = list(candidates.values())
    if not cands:
        return []

    # 3. TF-IDF over liked books + candidates
    texts = [_doc(l[3]) for l in liked] + [_doc(c["subjects"]) for c in cands]
    matrix = TfidfVectorizer(stop_words="english", sublinear_tf=True).fit_transform(texts)
    liked_m, cand_m = matrix[:len(liked)], matrix[len(liked):]

    # 4. Cosine similarity: each candidate vs each liked book, weighted by rating
    sims = cosine_similarity(cand_m, liked_m)
    weights = np.array([l[1] for l in liked]) / 5.0
    weighted = sims * weights

    best = weighted.argmax(axis=1)      # closest liked book per candidate
    scores = weighted.max(axis=1)

    # 5. Best first; the reason is the liked book it is closest to
    ranked = sorted(range(len(cands)), key=lambda i: scores[i], reverse=True)

    out = []
    for i in ranked[:limit]:
        if scores[i] <= 0:
            break
        b = cands[i]
        b["reason"] = liked[best[i]][2]
        out.append(b)
    return out