
from pathlib import Path

import streamlit as st
from streamlit_searchbox import st_searchbox

from services import db
from services.book_search import search_books
from components.book_card import book_card
# from components.result_card import result_card
from components.result_card import book_preview
from components.common import cover, stars


# -----------------------------------
# 1. SETUP
# -----------------------------------

st.set_page_config(
    page_title="My Bookshelf",
    page_icon="📚",
    layout="wide",
)

BASE_DIR = Path(__file__).parent

ICONS = {
    "Want to read": "🔖",
    "Reading": "📖",
    "Read": "✅",
}

EMPTY = {
    "Want to read": "Nothing here yet. Use the Search tab to find your next book.",
    "Reading": "You're not reading anything right now.",
    "Read": "Finished books will show up here.",
}


def load_css():
    css = (BASE_DIR / "assets" / "styles.css").read_text(encoding="utf-8")

    if st.session_state.get("dark_mode"):
        css += (BASE_DIR / "assets" / "dark.css").read_text(encoding="utf-8")

    st.markdown(f"<style>{css}</style>", unsafe_allow_html=True)


load_css()
db.init_db()

def toggle_theme():
    st.session_state["dark_mode"] = not st.session_state.get("dark_mode", False)

if "flash" in st.session_state:
    st.toast(st.session_state.pop("flash"))


# -----------------------------------
# 2. BOOKSHELF
# -----------------------------------

def shelf_tab():
    books = db.list_books()

    tabs = st.tabs([
        f"{ICONS[s]} {s} ({sum(b['status'] == s for b in books)})"
        for s in db.STATUSES
    ])

    for tab, status in zip(tabs, db.STATUSES):
        with tab:
            items = [b for b in books if b["status"] == status]

            if not items:
                st.info(EMPTY[status])
                continue

            for i in range(0, len(items), 2):
                cols = st.columns(2)

                for col, book in zip(cols, items[i:i + 2]):
                    with col:
                        book_card(book)


# -----------------------------------
# 3. SEARCH
# -----------------------------------

def suggest_books(term: str):
    """Called by the searchbox as the user types."""
    term = term.strip()
    if len(term) < 3:
        return []

    try:
        results = search_books(term)
    except Exception:
        return []

    # Remember results so we can look the full book up after selection
    cache = st.session_state.setdefault("suggestions", {})
    options = []
    for b in results:
        cache[b["olid"]] = b
        label = b["title"]
        if b["author"]:
            label += f" — {b['author']}"
        if b["year"]:
            label += f" ({b['year']})"
        options.append((label, b["olid"]))   # (what's shown, value returned)
    return options


def search_tab():
    owned = {b["olid"] for b in db.list_books()}

    selected_olid = st_searchbox(
        suggest_books,
        key="book_searchbox",
        label="Search by title or author",
        placeholder="Start typing a book title or author...",
        debounce=300,            # ms to wait after typing stops
        min_execution_time=300,
    )

    book = st.session_state.get("suggestions", {}).get(selected_olid)

    if book:
        book_preview(book, book["olid"] in owned)
    else:
        st.caption("Type at least 3 characters, then pick a book from the dropdown.")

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
    '<div class="app-title">📚 My Bookshelf</div>',
    unsafe_allow_html=True,
)

st.markdown(
    '<div class="app-subtitle">Track what you want to read, '
    "what you're reading, and what you've finished.</div>",
    unsafe_allow_html=True,
)

tab_shelf, tab_search = st.tabs([
    "My Bookshelf",
    "🔎 Search books",
])

with tab_shelf:
    shelf_tab()

with tab_search:
    search_tab()
