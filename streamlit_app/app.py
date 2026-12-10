import html
from st_keyup import st_keyup
from pathlib import Path
from PIL import Image
import base64

import streamlit as st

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
from services.book_search import search_books, deep_search
from services.recommend import taste_profile, recommend
from services.i18n import t, LANGUAGES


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
            st.caption(book["author"] or t("Unknown author"))
            st.markdown(
                f'<div class="pbar"><div style="width:{pct}%"></div></div>'
                f'<div class="meta">{t("{pct}% complete", pct=pct)}</div>',
                unsafe_allow_html=True,
            )
            st.button(
                t("Update progress / shelf"),
                key=f"upd_{book['olid']}",
                on_click=open_reading_editor,
                args=(book["id"],),
            )

def add_from_search(book, status, slug):
    st.session_state[f"full_{slug}"] = False
    db.add_book(book, status)
    counter = f"shelfadd_n_{slug}"
    st.session_state[counter] = st.session_state.get(counter, 0) + 1
    st.session_state["flash"] = t(
        "Added “{title}” to {shelf}", title=book["title"], shelf=t(status)
    )


def add_to_shelf(status, owned):
    slug = status.lower().replace(" ", "_")
    n = st.session_state.get(f"shelfadd_n_{slug}", 0)

    full_key = f"full_{slug}"
    term = st_keyup(
        "Add a book",
        placeholder=t("🔍 Add a book to {shelf}", shelf=t(status)),
        key=f"shelfadd_{slug}_{n}",
        debounce=350,
        label_visibility="collapsed",
        on_change=set_flag,
        args=(full_key, False),
        on_submit=set_flag,
        submit_args=(full_key, True),
    ).strip()
    if len(term) < 2:
        return

    full = st.session_state.get(full_key, False)
    try:
        with st.spinner(t("Searching...")):
            results = find_books(term, full)
    except Exception as e:
        st.caption(f"⚠️ Search error: {e}")
        return

    if not results:
        st.caption(t("No books found. Try another title or author."))
        return

    if full:
        st.caption(t("All results for “{term}” ({n})", term=term, n=len(results)))

    search_dropdown(
        results if full else results[:8], owned,
        f"full_shelf_{slug}" if full else f"shelf_{slug}",
        on_pick=add_from_search, extra_args=(status, slug),
        action=t("＋ Add"), owned_clickable=False,
    )
    if not full:
        st.caption(t("Can't find it? Press Enter to see all results."))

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
        st.button(t("← All shelves"), key="back_btn", on_click=close_shelf)
        st.subheader(f"{ICONS[current]} {t(current)}")
        add_to_shelf(current, {b["olid"] for b in books})

        items = [b for b in books if b["status"] == current]
        if not items:
            empty = EMPTY[current]
            if isinstance(empty, tuple):
                empty = f"{empty[1]}. {empty[2]}"
            st.info(t(empty))
        else:
            book_grid(items)
        return

    # ---- Overview ----
    query = st_keyup(
        "Search your shelves",
        placeholder=t("🔍  Search books on your shelves"),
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
                right_label=lambda b: f"{ICONS[b['status']]} {t(b['status'])}",
            )
        else:
            st.caption(t("No books on your shelves match that."))

    reading = [b for b in books if b["status"] == "Reading"]

    if reading:
        st.markdown(
            f'<div class="section-label">{t("Currently reading")}</div>',
            unsafe_allow_html=True,
        )
        for i in range(0, len(reading), 2):
            cols = st.columns(2)
            for col, book in zip(cols, reading[i:i + 2]):
                with col:
                    reading_card(book)

    st.markdown(
        f'<div class="section-label">{t("Shelves")}</div>',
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
                f'<div class="shelf-name">{ICONS[status]} {t(status)}</div>'
                f'<div class="shelf-count">{t("{n} books" if n != 1 else "{n} book", n=n)}</div>'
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
def _cached_search(term):
    results = search_books(term)
    if not results:
        raise LookupError  # don't remember "nothing found"
    return results


@st.cache_data(ttl=600, show_spinner=False)
def _cached_deep_search(term):
    results = deep_search(term)
    if not results:
        raise LookupError
    return results


def find_books(term, full):
    try:
        return _cached_deep_search(term) if full else _cached_search(term)
    except LookupError:
        return []


def set_flag(name, value):
    st.session_state[name] = value


def pick_book(book):
    st.session_state["selected_book"] = book

def close_preview():
    st.session_state.pop("selected_book", None)

def new_search():
    close_preview()
    st.session_state["full_search"] = False

def search_tab():
    owned = {b["olid"] for b in db.list_books()}

    term = st_keyup(
        "Search books",
        placeholder=t("🔍  Search by title or author"),
        key="search_term",
        debounce=350,
        label_visibility="collapsed",
        on_change=new_search,
        on_submit=set_flag,
        submit_args=("full_search", True),
    ).strip()

    selected = st.session_state.get("selected_book")
    if selected:
        st.button(t("← Back to results"), key="search_back", on_click=close_preview)
        book_preview(selected, selected["olid"] in owned)
        return

    if len(term) < 3:
        st.caption(t("Start typing a title or author (3+ letters)"))
        return

    full = st.session_state.get("full_search", False)
    with st.spinner(t("Searching...")):
        try:
            results = find_books(term, full)
        except Exception as e:
            st.caption(f"⚠️ Search error: {e}")
            return

    if not results:
        st.info(t("No books found. Try another title or author."))
        return

    if full:
        st.caption(t("All results for “{term}” ({n})", term=term, n=len(results)))
        search_dropdown(results, owned, "full_search", on_pick=pick_book)
    else:
        search_dropdown(results, owned, "search", on_pick=pick_book)
        st.caption(t("Can't find it? Press Enter to see all results."))

# -----------------------------------
# 3b. RECOMMENDATIONS
# -----------------------------------

@st.cache_data(ttl=3600, show_spinner=False)
def cached_recommendations(profile):
    return recommend(profile)

def recs_tab():
    books = db.list_books()
    profile = taste_profile(books)

    if not profile:
        st.info(t("Rate a few books you've read and picks for you will show up here."))
        return

    owned = {b["olid"] for b in books}
    with st.spinner(t("Finding books you might like...")):
        all_recs, info = cached_recommendations(profile)
    recs = [
        b for b in all_recs
        if b["olid"] not in owned
    ][:12]

    if not recs:
        st.info(t("No new recommendations right now."))
        st.button(t("Try again"), on_click=cached_recommendations.clear)
        return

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
        with st.expander(t("Model details")):
            st.caption(t(
                "Ridge regression on 384-dim text embeddings · {n} rated books · α = {alpha:.3g}",
                n=info["n_rated"], alpha=info["alpha"],
            ))
            st.caption(t(
                "Leave-one-out error: {mae:.2f}★ (always guessing your average: {base:.2f}★)",
                mae=info["loo_mae"], base=info["baseline_mae"],
            ))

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

with st.popover("", icon=":material/settings:", key="theme_btn"):
    st.markdown(f"**{t('Settings')}**")
    st.radio(
        t("Language"),
        list(LANGUAGES),
        format_func=LANGUAGES.get,
        key="lang",
        horizontal=True,
    )
    st.toggle(t("Dark mode"), key="dark_mode")

def go_home():
    for k in ("open_book", "open_shelf", "selected_book"):
        st.session_state.pop(k, None)
    st.session_state["main_tabs"] = t("📚 My Bookshelf")


with st.container(key="home_title"):
    st.button(" ", key="home_btn", on_click=go_home)
    st.markdown(
        f'<div class="app-title">'
        f'<img class="app-logo" src="{icon_uri("iconOnly_Transparent.png")}" alt="" '
        f'style="height:1em; width:auto;">'
        f"{APP_NAME}</div>",
        unsafe_allow_html=True,
    )

st.markdown(
    '<div class="app-subtitle">'
    + t("Track what you want to read, what you're reading, and what you've finished.")
    + "</div>",
    unsafe_allow_html=True,
)

tab_shelf, tab_search, tab_recs, tab_dash = st.tabs([
    t("📚 My Bookshelf"),
    t("🔎 Search books"),
    t("✨ For you"),
    t("📊 Dashboard"),
], key="main_tabs", on_change="rerun")

with tab_shelf:
    shelf_tab()

with tab_search:
    search_tab()

with tab_recs:
    recs_tab()

with tab_dash:
    dashboard(db.list_books(), db.reading_by_day())