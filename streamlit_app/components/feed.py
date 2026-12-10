"""For you, as a feed: grouped sections of recommended books.

Sections:
  "Because you read <book>"  recs closest to a book you rated highly
  "More in <subject>"        extra picks from one of your top subjects
  "More by <author>"         extra picks from an author you love

Each card: cover, title (click for the preview), author, your predicted
rating, a shelf button (Want to read, ▾ for the other shelves) and stars.

The feed is kept in session_state, so adding or rating a book updates its
card in place instead of reshuffling the whole feed. "Refresh picks" builds
a new feed from your latest shelf and ratings.
"""

import html
import re
import hashlib

import streamlit as st

from components.common import cover
from components.result_card import book_preview
from components.star_input import star_input
from services import db
from services.i18n import t
from services.recommend import recommend, taste_profile

ICONS = {"Want to read": "🔖", "Reading": "📖", "Read": "✅", "Not for me": "🚫"}
PER_SECTION = 2      # cards per section
MAX_SECTIONS = 10


@st.cache_data(ttl=3600, show_spinner=False)
def cached_recommendations(profile):
    return recommend(profile)


def _slug(book):
    return hashlib.md5(book["olid"].encode()).hexdigest()[:12]


# ---------- Building the feed ----------

def build_sections(recs):
    """[(kind, label, books)] in feed order.

    Recs are grouped by the liked book they're closest to. Each group keeps
    its best PER_SECTION; the rest go to subject/author sections, so the feed
    mixes "Because you read" with "More in" / "More by".
    """
    by_reason = {}
    for b in recs:  # recs are ranked, so dict order = best section first
        by_reason.setdefault(b["reason"], []).append(b)

    because = [("because", r, books[:PER_SECTION]) for r, books in by_reason.items()]

    extra = {}
    for books in by_reason.values():
        for b in books[PER_SECTION:]:
            kind, label = b.get("source") or ("other", "")
            extra.setdefault((kind, label), []).append(b)
    more = [(k, label, books[:PER_SECTION]) for (k, label), books in extra.items() if k != "other"]
    if ("other", "") in extra:
        more.append(("other", "", extra[("other", "")][:PER_SECTION]))

    # Alternate: because, more, because, more, ...
    out = []
    while because or more:
        if because:
            out.append(because.pop(0))
        if more:
            out.append(more.pop(0))
    return out[:MAX_SECTIONS]


def _load_feed():
    """(sections, info), built once and kept until Refresh picks."""
    if "feed" not in st.session_state:
        books = db.list_books()
        profile = taste_profile(books)
        if not profile:
            return None, None
        owned = {b["olid"] for b in books}
        with st.spinner(t("Finding books you might like...")):
            recs, info = cached_recommendations(profile)
        recs = [b for b in recs if b["olid"] not in owned]
        st.session_state["feed"] = (build_sections(recs), info)
    return st.session_state["feed"]


def refresh_feed():
    cached_recommendations.clear()
    st.session_state.pop("feed", None)


def open_feed_book(book):
    st.session_state["feed_open"] = book


def close_feed_book():
    st.session_state.pop("feed_open", None)


# ---------- Shelf actions ----------

def _shelf_row(book):
    for b in db.list_books():
        if b["olid"] == book["olid"]:
            return b
    return None


def _set_shelf(book, status):
    row = _shelf_row(book)
    if row is None:
        db.add_book(book, status)
        st.session_state["flash"] = t("Added “{title}” to {shelf}", title=book["title"], shelf=t(status))
    elif row["status"] != status:
        db.update_book(row["id"], status, row["pages"], row["pages_read"], row["rating"], row["notes"])
        st.session_state["flash"] = t("Moved to {shelf}", shelf=t(status))


def _rate(book, rating):
    """Rating a book you haven't finished puts it on Read (like marking it read)."""
    row = _shelf_row(book)
    if row is None:
        db.add_book(book, "Read")
        row = _shelf_row(book)
    status = row["status"]
    if rating and status in ("Want to read", "To be read", "Reading"):
        status = "Read"
    db.update_book(row["id"], status, row["pages"], row["pages_read"], rating or None, row["notes"])


# ---------- UI ----------

def _header(kind, label):
    hl = f'<span class="feed-hl">{html.escape(label)}</span>'
    text = {
        "because": t("Because you read {title}", title=hl),
        "subject": t("More in {subject}", subject=hl),
        "author": t("More by {author}", author=hl),
    }.get(kind, t("More picks for you"))
    st.markdown(f'<div class="feed-head">{text}</div>', unsafe_allow_html=True)


def feed_card(book, row):
    """One book: cover | title, author, predicted rating, shelf button, stars."""
    slug = _slug(book)
    c1, c2 = st.columns([1, 3], gap="medium")

    with c1:
        cover(book.get("cover_url"))

    with c2:
        st.button(book["title"], key=f"feedtitle_{slug}", on_click=open_feed_book, args=(book,))
        st.markdown(
            f'<div class="feed-author">{html.escape(t("by {author}", author=book.get("author") or t("Unknown author")))}</div>',
            unsafe_allow_html=True,
        )
        if book.get("predicted") is not None:
            st.markdown(
                f'<div class="feed-predicted">{t("You might rate it ★ {stars:.1f}", stars=book["predicted"])}</div>',
                unsafe_allow_html=True,
            )

        # Shelf button: main part adds to Want to read, ▾ lists the other shelves
        status = row["status"] if row else None
        with st.container(horizontal=True, gap=None, key=f"feedshelf_{slug}"):
            if status:
                st.button(f"✓ {t(status)}", key=f"feedon_{slug}")
            else:
                st.button(t("Want to read"), key=f"feedadd_{slug}",
                          on_click=_set_shelf, args=(book, "Want to read"))
            with st.popover(" ", key=f"feedmore_{slug}"):
                for s in db.STATUSES:
                    st.button(
                        f"{ICONS.get(s, '')} {t(s)}" + ("  ✓" if s == status else ""),
                        key=f"feedpick_{s}_{slug}",
                        on_click=_set_shelf, args=(book, s),
                        disabled=s == status,
                        use_container_width=True,
                    )

        # Inline rating
        current = float((row or {}).get("rating") or 0)
        with st.container(horizontal=True, vertical_alignment="center", key=f"feedrate_{slug}"):
            st.markdown(f'<span class="feed-rate-label">{t("Rate this book:")}</span>', unsafe_allow_html=True)
            picked = star_input(current, key=f"feedstars_{slug}", size=22, align="left")
        if picked is not None and picked != current:
            _rate(book, float(picked))
            st.session_state["flash"] = (
                t("Rated “{title}” {stars} ★", title=book["title"], stars=f"{picked:g}") if picked
                else t("Rating cleared")
            )
            st.rerun()


def _how_picked(info):
    with st.expander(t("How these are picked")):
        if info["mode"] == "model":
            st.caption(t(
                "Ranked by a model trained on your {n} ratings (typical error ±{mae:.1f}★).",
                n=info["n_rated"], mae=info["loo_mae"],
            ))
        elif info["n_rated"] < info["min_ratings"]:
            st.caption(t(
                "Ranked by similarity to books you've rated. Rate {k} more to see predicted ratings.",
                k=info["min_ratings"] - info["n_rated"],
            ))
        else:
            st.caption(t("Ranked by similarity. Predicted ratings appear once they beat a simple guess."))
        if "loo_mae" in info:
            st.caption(t(
                "Ridge regression on 384-dim text embeddings · {n} rated books · α = {alpha:.3g}",
                n=info["n_rated"], alpha=info["alpha"],
            ))
            st.caption(t(
                "Leave-one-out error: {mae:.2f}★ (always guessing your average: {base:.2f}★)",
                mae=info["loo_mae"], base=info["baseline_mae"],
            ))


def recs_tab():
    with st.container(key="feed"):
        shelf = {b["olid"]: b for b in db.list_books()}

        # A title was clicked: show its preview
        opened = st.session_state.get("feed_open")
        if opened:
            st.button(t("← Back to For you"), key="feed_back", on_click=close_feed_book)
            book_preview(opened, opened["olid"] in shelf)
            return

        sections, info = _load_feed()
        if sections is None:
            st.info(t("Rate a few books you've read and picks for you will show up here."))
            return
        if not sections:
            st.info(t("No new recommendations right now."))
            st.button(t("Try again"), key="feed_retry", on_click=refresh_feed)
            return

        for i, (kind, label, books) in enumerate(sections):
            with st.container(border=True, key=f"feedsec_{i}"):
                _header(kind, label)
                for j, book in enumerate(books):
                    if j:
                        st.markdown('<hr class="feed-rule">', unsafe_allow_html=True)
                    feed_card(book, shelf.get(book["olid"]))

        with st.container(horizontal=True, horizontal_alignment="center", key="feed_foot"):
            st.button(t("↻ Refresh picks"), key="feed_refresh", on_click=refresh_feed)
        _how_picked(info)
