
from pathlib import Path

import streamlit as st

from services import db
from services.book_search import search_books
from components.book_card import book_card
from components.result_card import result_card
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
    css_path = BASE_DIR / "assets" / "styles.css"
    css = css_path.read_text(encoding="utf-8")
    st.markdown(f"<style>{css}</style>", unsafe_allow_html=True)


load_css()
db.init_db()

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

def search_tab():
    with st.form("search_form"):
        query = st.text_input(
            "Search by title or author",
            placeholder="e.g. Piranesi",
        )
        go = st.form_submit_button(
            "Search",
            use_container_width=True,
        )

    if go and query.strip():
        try:
            st.session_state["results"] = search_books(query.strip())
        except Exception as e:
            st.error(f"Search failed: {e}")

    results = st.session_state.get("results", [])
    owned = {b["olid"] for b in db.list_books()}

    if go and query.strip() and not results:
        st.info("No books found.")

    for i in range(0, len(results), 2):
        cols = st.columns(2)

        for col, book in zip(cols, results[i:i + 2]):
            with col:
                result_card(book, book["olid"] in owned)


# -----------------------------------
# 4. MAIN PAGE
# -----------------------------------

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
