import html
from st_keyup import st_keyup
from pathlib import Path
from PIL import Image
import base64

import streamlit as st
# from streamlit_searchbox import st_searchbox

from config import APP_NAME

from components.splash import show_splash
from components.dashboard import dashboard
from components.book_card import book_card
from components.result_card import book_preview, result_card
from components.book_page import book_page, open_book
from components.search_dropdown import search_dropdown
from components.common import cover, stars
from components.rec_card import rec_card
from components.favicon import set_favicon

from services import db
from services.book_search import search_books
from services.recommend import taste_profile, recommend


# -----------------------------------
# 1. SETUP
# -----------------------------------

BASE_DIR = Path(__file__).parent

st.set_page_config(
    page_title=APP_NAME,
    page_icon=Image.open(BASE_DIR / "assets" / "images" / "iconOnly_transparent.png"),
    layout="wide",
)

ICONS = {
    "Want to read": "🔖",
    "Reading": "📖",
    "Read": "✅",
    "Not for me": "🚫",
}

EMPTY = {
    "Want to read": "Nothing here yet. Use the Search tab to find your next book.",
    "Reading": "You're not reading anything right now.",
    "Read": "Finished books will show up here.",
    "Not for me": "Books you decided aren't for you will show up here.",
}


def load_css():
    css = (BASE_DIR / "assets" / "styles.css").read_text(encoding="utf-8")

    if st.session_state.get("dark_mode"):
        css += (BASE_DIR / "assets" / "dark.css").read_text(encoding="utf-8")

    st.markdown(f"<style>{css}</style>", unsafe_allow_html=True)


load_css()
set_favicon()
show_splash()
db.init_db()

def toggle_theme():
    st.session_state["dark_mode"] = not st.session_state.get("dark_mode", False)

if "flash" in st.session_state:
    st.toast(st.session_state.pop("flash"))


# -----------------------------------
# 2. BOOKSHELF
# -----------------------------------

def open_shelf(status):
    st.session_state["open_shelf"] = status


def close_shelf():
    st.session_state["open_shelf"] = None


def progress_pct(book):
    pages = book.get("pages") or 0
    current = book.get("pages_read") or 0  # check this key name in book_card.py
    return min(100, int(current / pages * 100)) if pages else 0

def shelf_stack(items):
    """Overlapping cover thumbnails, like Goodreads."""
    html = ""
    for i, b in enumerate(items[:3]):
        if b.get("cover_url"):
            html += f'<img src="{b["cover_url"]}" style="--i:{i}">'
        else:
            html += f'<div class="stack-ph" style="--i:{i}">📖</div>'
    if not html:
        html = '<div class="stack-empty">＋</div>'
    return f'<div class="stack">{html}</div>'


def open_reading_editor(shelf_id):
    st.session_state["open_shelf"] = "Reading"
    st.session_state[f"expander_open_{shelf_id}"] = True

def reading_card(book):
    with st.container(border=True, key=f"bookcard_{book['id']}"):
        head = st.container(key=f"bookhead_r{book['id']}")
        head.button(" ", key=f"bookbtn_r{book['id']}", on_click=open_book, args=(book,))
        c1, c2 = head.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            pct = progress_pct(book)
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or "Unknown author")
            st.markdown(
                f'<div class="pbar"><div style="width:{pct}%"></div></div>'
                f'<div class="meta">{pct}% complete</div>',
                unsafe_allow_html=True,
            )
            st.button(
                "Update progress / shelf",
                key=f"upd_{book['olid']}",
                on_click=open_reading_editor,
                args=(book["id"],),
            )

def add_from_search(book, status, slug):
    db.add_book(book, status)
    counter = f"shelfadd_n_{slug}"
    st.session_state[counter] = st.session_state.get(counter, 0) + 1
    st.session_state["flash"] = f"Added “{book['title']}” to {status}"


def add_to_shelf(status, owned):
    slug = status.lower().replace(" ", "_")
    n = st.session_state.get(f"shelfadd_n_{slug}", 0)

    term = st_keyup(
        "Add a book",
        placeholder=f"🔍  Add a book to {status}",
        key=f"shelfadd_{slug}_{n}",
        debounce=350,
        label_visibility="collapsed",
    ).strip()
    if len(term) < 2:
        return

    try:
        results = cached_search(term)[:8]
    except Exception:
        results = []

    if not results:
        st.caption("No books found. Try another title or author.")
        return

    search_dropdown(
        results, owned, f"shelf_{slug}",
        on_pick=add_from_search, extra_args=(status, slug),
        action="＋ Add", owned_clickable=False,
    )

def book_grid(items):
    for i in range(0, len(items), 2):
        cols = st.columns(2)
        for col, book in zip(cols, items[i:i + 2]):
            with col:
                book_card(book)


def shelf_tab():
    books = db.list_books()
    current = st.session_state.get("open_shelf")

    if st.session_state.get("open_book"):
        book_page(st.session_state["open_book"])
        return

    # ---- A single shelf is open ----
    if current:
        st.button("← All shelves", key="back_btn", on_click=close_shelf)
        st.subheader(f"{ICONS[current]} {current}")
        add_to_shelf(current, {b["olid"] for b in books})

        items = [b for b in books if b["status"] == current]
        if not items:
            empty = EMPTY[current]
            if isinstance(empty, tuple):
                empty = f"{empty[1]}. {empty[2]}"
            st.info(empty)
        else:
            book_grid(items)
        return

    # ---- Overview ----
    query = st_keyup(
        "Search your shelves",
        placeholder="🔍  Search books on your shelves",
        key="shelf_search",
        debounce=250,
        label_visibility="collapsed",
    ).strip().lower()
   
    if query:
        matches = [
            b for b in books
            if query in b["title"].lower()
            or query in (b["author"] or "").lower()
        ]
        if matches:
            search_dropdown(
                matches, set(), "myshelf", on_pick=open_book,
                right_label=lambda b: f"{ICONS[b['status']]} {b['status']}",
            )
        else:
            st.caption("No books on your shelves match that.")

    reading = [b for b in books if b["status"] == "Reading"]

    if reading:
        st.markdown(
            '<div class="section-label">Currently reading</div>',
            unsafe_allow_html=True,
        )
        for i in range(0, len(reading), 2):
            cols = st.columns(2)
            for col, book in zip(cols, reading[i:i + 2]):
                with col:
                    reading_card(book)

    st.markdown(
        '<div class="section-label">Shelves</div>',
        unsafe_allow_html=True,
    )

    for status in db.STATUSES:
        items = [b for b in books if b["status"] == status]
        n = len(items)
        slug = status.lower().replace(" ", "_")

        if status != db.STATUSES[0]:
            st.markdown('<div class="shelf-sep"></div>', unsafe_allow_html=True)

        with st.container(key=f"shelfrow_{slug}"):
            st.markdown(
                '<div class="shelf-row">'
                f"{shelf_stack(items)}"
                '<div class="shelf-info">'
                f'<div class="shelf-name">{ICONS[status]} {status}</div>'
                f'<div class="shelf-count">{n} book{"s" if n != 1 else ""}</div>'
                "</div>"
                '<div class="shelf-chev">›</div>'
                "</div>",
                unsafe_allow_html=True,
            )
            st.button(
                " ",
                key=f"open_{slug}",
                on_click=open_shelf,
                args=(status,),
            )

# -----------------------------------
# 3. SEARCH
# -----------------------------------

@st.cache_data(ttl=600, show_spinner=False)
def cached_search(term):
    return search_books(term)

def pick_book(book):
    st.session_state["selected_book"] = book

def close_preview():
    st.session_state.pop("selected_book", None)


def search_tab():
    owned = {b["olid"] for b in db.list_books()}

    term = st_keyup(
        "Search books",
        placeholder="🔍  Search by title or author",
        key="search_term",
        debounce=350,
        label_visibility="collapsed",
        on_change=close_preview,
    ).strip()

    selected = st.session_state.get("selected_book")
    if selected:
        st.button("← Back to results", key="search_back", on_click=close_preview)
        book_preview(selected, selected["olid"] in owned)
        return

    if len(term) < 3:
        st.caption("Start typing a title or author (3+ letters)")
        return

    with st.spinner("Searching..."):
        try:
            results = cached_search(term)
        except Exception:
            results = []

    if not results:
        st.info("No books found. Try another title or author.")
        return

    search_dropdown(results, owned, "search", on_pick=pick_book)

# -----------------------------------
# 3b. RECOMMENDATIONS
# -----------------------------------

@st.cache_data(ttl=3600, show_spinner="Finding books you might like...")
def cached_recommendations(profile):
    return recommend(profile)


def recs_tab():
    books = db.list_books()
    profile = taste_profile(books)

    if not profile:
        st.info(
            "Rate a few books you've read (4★ or higher) "
            "and picks for you will show up here."
        )
        return

    owned = {b["olid"] for b in books}
    recs = [
        b for b in cached_recommendations(profile)
        if b["olid"] not in owned
    ][:12]

    if not recs:
        st.info("No new recommendations right now.")
        st.button("Try again", on_click=cached_recommendations.clear)
        return

    st.caption("Picked from the subjects of books you've enjoyed.")

    for i in range(0, len(recs), 2):
        cols = st.columns(2)
        for col, book in zip(cols, recs[i:i + 2]):
            with col:
                rec_card(book)

@st.cache_data
def icon_uri(filename):
    data = base64.b64encode((BASE_DIR / "assets" / "images" / filename).read_bytes()).decode()
    return f"data:image/png;base64,{data}"

# -----------------------------------
# 4. MAIN PAGE
# -----------------------------------

is_dark = st.session_state.get("dark_mode", False)

st.button(
    " ",
    key="theme_btn",
    icon=":material/light_mode:" if is_dark else ":material/dark_mode:",
    on_click=toggle_theme,
)

st.markdown(
    f'<div class="app-title">'
    f'<img class="app-logo" src="{icon_uri("iconOnly_Transparent.png")}" alt="" '
    f'style="height:1em; width:auto;">'
    f"{APP_NAME}</div>",
    unsafe_allow_html=True,
)

st.markdown(
    '<div class="app-subtitle">Track what you want to read, '
    "what you're reading, and what you've finished.</div>",
    unsafe_allow_html=True,
)

tab_shelf, tab_search, tab_recs, tab_dash = st.tabs([
    "📚My Bookshelf",
    "🔎 Search books",
    "✨ For you",
    "📊 Dashboard",
])

with tab_shelf:
    shelf_tab()

with tab_search:
    search_tab()

with tab_recs:
    recs_tab()

with tab_dash:
    dashboard(db.list_books(), db.reading_by_day())