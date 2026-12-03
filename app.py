# app.py

from pathlib import Path

import streamlit as st

from services import db
from services.book_search import search_books
from streamlit_star_ratings import st_star_rating

# -----------------------------------
# 1. SETUP
# -----------------------------------

st.set_page_config(page_title="My Bookshelf", page_icon="📚", layout="wide")

BASE_DIR = Path(__file__).parent
ICONS = {"Want to read": "🔖", "Reading": "📖", "Read": "✅"}
EMPTY = {
    "Want to read": "Nothing here yet. Use the Search tab to find your next book.",
    "Reading": "You're not reading anything right now.",
    "Read": "Finished books will show up here.",
}


def load_css(path):
    css = Path(path).read_text(encoding="utf-8")
    st.markdown(f"<style>{css}</style>", unsafe_allow_html=True)


load_css(BASE_DIR / "assets" / "styles.css")
db.init_db()

if "flash" in st.session_state:
    st.toast(st.session_state.pop("flash"))


# -----------------------------------
# 2. HELPERS
# -----------------------------------

def stars(n):
    if not n:
        return '<span class="meta">Not rated</span>'
    return f'<span class="stars">{"★" * n}{"☆" * (5 - n)}</span>'


def cover(url):
    if url:
        st.image(url)
    else:
        st.markdown('<div class="no-cover">📘</div>', unsafe_allow_html=True)


# -----------------------------------
# 3. BOOKSHELF
# -----------------------------------

def book_card(book):
    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or "Unknown author")

            # READING STATUS
            if book["status"] == "Reading":
                total_pages = book["pages"]
                current_page = min(book["pages_read"], total_pages) if total_pages else 0

                if total_pages > 0:
                    progress = round((current_page / total_pages) * 100)

                    st.progress(progress / 100)
                    st.caption(
                        f"📖 {current_page} / {total_pages} pages · " 
                        f"{progress}% complete"
                    )
                    st.caption(f"{total_pages - current_page} pages remaining")

                    # UPDATE READING PROGRESS
                    with st.form(f"progress_{book['id']}"):
                        new_page = st.number_input(
                            "Currently on page",
                            min_value=0,
                            max_value=total_pages,
                            value=current_page,
                            step=1,
                        )

                        update = st.form_submit_button(
                            "Update progress",
                            use_container_width=True,
                        )

                        if update:
                            db.update_book(
                                book["id"],
                                book["status"],
                                total_pages,
                                int(new_page),
                                book["rating"],
                                book["notes"],
                            )
                            st.toast("Reading progress updated! 📚")
                            st.rerun()

                else:
                    st.info("Add the total page count to track your progress.")
         
            # FINISHED BOOK
            elif book["status"] == "Read":
                st.markdown(stars(book["rating"]), unsafe_allow_html=True)
                if book["finished_on"]:
                    st.caption(f"Finished {book['finished_on']}")

            # WANT TO READ
            elif book["pages"]:
                st.caption(f"{book['pages']} pages")

        # EDIT BOOK DETAILS
        with st.expander("Update / rate / notes"):
            with st.form(f"edit_{book['id']}"):

                a, b = st.columns(2)

                status = a.selectbox(
                    "Shelf",
                    db.STATUSES,
                    index=db.STATUSES.index(book["status"]),
                )

                rating = st_star_rating(
                    label="Your rating",
                    maxValue=5,
                    defaultValue=int(book["rating"]),
                    key=f"rating_{book['id']}",
                    size=24,
                )

                # Total pages come from Open Library.
                # Users cannot manually change the page count.
                st.caption(f"Total pages: {book['pages'] or 'Unavailable'}")

                notes = st.text_area(
                    "Notes",
                    value=book["notes"],
                )

                save, remove = st.columns(2)

                if save.form_submit_button(
                    "Save",
                    use_container_width=True,
                ):
                    db.update_book(
                        book["id"],
                        status,
                        book["pages"],
                        book["pages_read"],
                        rating,
                        notes,
                    )
                    st.rerun()

                if remove.form_submit_button(
                    "Remove",
                    use_container_width=True,
                ):
                    db.delete_book(book["id"])
                    st.rerun()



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
# 4. SEARCH
# -----------------------------------

def search_tab():
    with st.form("search_form"):
        query = st.text_input(
            "Search by title or author", placeholder="e.g. Piranesi"
        )
        go = st.form_submit_button("Search", use_container_width=True)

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


def result_card(book, owned):
    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or "Unknown author")
            meta = " · ".join(
                x for x in [
                    str(book["year"]) if book["year"] else "",
                    f"{book['pages']} pages" if book["pages"] else "",
                ] if x
            )
            if meta:
                st.caption(meta)

        if owned:
            st.caption("✓ Already on your shelf")
            return

        cols = st.columns(3)
        for col, status in zip(cols, db.STATUSES):
            if col.button(f"{ICONS[status]} {status}", key=f"add_{book['olid']}_{status}",
                          use_container_width=True):
                db.add_book(book, status)
                st.session_state["flash"] = f"Added “{book['title']}” to {status}"
                st.rerun()


# -----------------------------------
# 5. PAGE
# -----------------------------------

st.markdown('<div class="app-title">📚 My Bookshelf</div>', unsafe_allow_html=True)
st.markdown(
    '<div class="app-subtitle">Track what you want to read, what you\'re reading, '
    "and what you've finished.</div>",
    unsafe_allow_html=True,
)

tab_shelf, tab_search = st.tabs(["My Bookshelf", "🔎 Search books"])

with tab_shelf:
    shelf_tab()

with tab_search:
    search_tab()
    