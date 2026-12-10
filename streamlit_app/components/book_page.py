import html

import streamlit as st
from streamlit_star_rating import st_star_rating

from components.common import stars
from services import db
from services.book_details import get_description
from services.ratings import public_rating

ICONS = {"Want to read": "🔖", "Reading": "📖", "Read": "✅", "Not for me": "🚫"}


def open_book(book):
    """Button callback: show this book's page."""
    st.session_state["open_book"] = dict(book)


def close_book():
    st.session_state["open_book"] = None


STAR_CSS = """
html, body, #root { background: transparent !important; }
h3 { display: none; }
div[style*="flex-direction"] { align-items: center !important; }
"""


@st.dialog("Choose a shelf")
def shelf_dialog(book):
    """Pop-up listing every shelf; the current one is marked."""
    for status in db.STATUSES:
        current = status == book["status"]
        if st.button(
            f"{ICONS.get(status, '')} {status}" + ("  ✓" if current else ""),
            key=f"dlg_{status}",
            use_container_width=True,
            disabled=current,
        ):
            _save(book, status=status)
            st.session_state["flash"] = f"Moved to {status}"
            st.rerun()


def _save(book, **changes):
    """Save new shelf/rating for a book on the shelf, keeping everything else."""
    b = {**book, **changes}
    db.update_book(b["id"], b["status"], b["pages"], b["pages_read"],
                   b["rating"], b["notes"])


def book_page(book):
    """Book introduction: cover banner, title, ratings, shelf, description."""
    # Reload from the database so shelf/rating changes show right away
    if book.get("id"):
        book = db.get_book(book["id"])
        if book is None:  # removed from the shelf meanwhile
            close_book()
            st.rerun()

    st.button("← Back", key="book_page_back", on_click=close_book)

    # ---- Cover banner ----
    if book["cover_url"]:
        cover_html = f'<img src="{html.escape(book["cover_url"])}" alt="">'
    else:
        cover_html = '<div class="bp-nocover">📘</div>'
    st.markdown(f'<div class="bp-hero">{cover_html}</div>', unsafe_allow_html=True)

    # ---- Title, author, meta ----
    meta = " · ".join(
        x for x in [
            str(book["year"]) if book.get("year") else "",
            f"{book['pages']} pages" if book.get("pages") else "",
        ] if x
    )
    st.markdown(
        f'<div class="bp-title">{html.escape(book["title"])}</div>'
        f'<div class="bp-author">by {html.escape(book["author"] or "Unknown author")}</div>'
        + (f'<div class="bp-meta">{meta}</div>' if meta else ""),
        unsafe_allow_html=True,
    )

    # ---- Public rating ----
    with st.spinner("Loading ratings..."):
        rating = public_rating(book["olid"], book["title"], book["author"])
    if rating:
        n = rating["count"]
        line = (
            f'{stars(rating["average"])} <b>{rating["average"]:.2f}</b> · '
            f'{n:,} rating{"s" if n != 1 else ""} on {rating["source"]}'
        )
    else:
        line = "No public ratings yet"
    st.markdown(f'<div class="bp-rating">{line}</div>', unsafe_allow_html=True)

    st.markdown('<hr class="bp-rule">', unsafe_allow_html=True)

    if book.get("id"):
        # ---- Shelf button (opens a pop-up) ----
        _, mid, _ = st.columns([1, 2, 1])
        with mid:
            if st.button(
                f"{ICONS.get(book['status'], '')} {book['status']}  ▾",
                key="bp_shelf_btn",
                use_container_width=True,
            ):
                shelf_dialog(book)

        # ---- Your rating (centered) ----
        current = int(float(book["rating"] or 0))
        picked = st_star_rating(
            label="",
            maxValue=5,
            defaultValue=current,
            size=32,
            dark_theme=st.session_state.get("dark_mode", False),
            customCSS=STAR_CSS,
            key=f"bp_rating_{book['id']}",
        )
        if picked is not None and int(picked) != current:
            _save(book, rating=float(picked))
            st.rerun()
        st.markdown(
            f'<div class="bp-yours">Your rating: {current if current else "not rated yet"}</div>',
            unsafe_allow_html=True,
        )
        st.markdown('<hr class="bp-rule">', unsafe_allow_html=True)

    # ---- Description ----
    st.markdown("#### About this book")
    with st.spinner("Loading description..."):
        description = get_description(book)
    if description:
        st.markdown(description.replace("$", "\\$"))
    else:
        st.caption("No description available for this book.")
