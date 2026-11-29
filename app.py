# app.py  —  Book Tracker (Streamlit)

import json
import uuid
from datetime import date
from pathlib import Path

import pandas as pd
import streamlit as st

# -----------------------------------
# 1. CONFIG
# -----------------------------------

st.set_page_config(page_title="Book Tracker", page_icon="📚", layout="wide")

DATA_FILE = Path(__file__).parent / "books.json"
STATUSES = ["Want to read", "Reading", "Finished"]
STATUS_ICONS = {"Want to read": "🔖", "Reading": "📖", "Finished": "✅"}


# -----------------------------------
# 2. DATA LAYER
# -----------------------------------

def load_books():
    if DATA_FILE.exists():
        try:
            return json.loads(DATA_FILE.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            return []
    return []


def save_books():
    DATA_FILE.write_text(
        json.dumps(st.session_state.books, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )


def add_book(title, author, genre, pages, status):
    book = {
        "id": uuid.uuid4().hex[:8],
        "title": title.strip(),
        "author": author.strip(),
        "genre": genre.strip(),
        "pages": int(pages),
        "pages_read": int(pages) if status == "Finished" and pages else 0,
        "status": status,
        "rating": 0,  # 0 = not rated
        "notes": "",
        "added_on": date.today().isoformat(),
        "finished_on": date.today().isoformat() if status == "Finished" else None,
    }
    st.session_state.books.append(book)
    save_books()


def update_book(book, status, pages_read, rating, notes):
    book["status"] = status
    book["pages_read"] = pages_read
    book["rating"] = rating
    book["notes"] = notes

    if status == "Finished":
        if book["pages"] > 0:
            book["pages_read"] = book["pages"]
        if not book["finished_on"]:
            book["finished_on"] = date.today().isoformat()
    else:
        book["finished_on"] = None

    save_books()


def delete_book(book_id):
    st.session_state.books = [
        b for b in st.session_state.books if b["id"] != book_id
    ]
    save_books()


if "books" not in st.session_state:
    st.session_state.books = load_books()


# -----------------------------------
# 3. UI PIECES
# -----------------------------------

def add_book_tab():
    st.subheader("Add a book")

    with st.form("add_book_form", clear_on_submit=True):
        c1, c2 = st.columns(2)
        title = c1.text_input("Title *")
        author = c2.text_input("Author")

        c3, c4, c5 = st.columns(3)
        genre = c3.text_input("Genre")
        pages = c4.number_input("Total pages", min_value=0, step=10)
        status = c5.selectbox("Status", STATUSES)

        if st.form_submit_button("Add book", use_container_width=True):
            if not title.strip():
                st.error("Please enter a title.")
            else:
                add_book(title, author, genre, pages, status)
                st.success(f"Added “{title.strip()}”.")


def book_card(book):
    icon = STATUS_ICONS[book["status"]]
    stars = "⭐" * book["rating"] if book["rating"] else "unrated"

    with st.container(border=True):
        st.markdown(f"### {icon} {book['title']}")
        meta = " · ".join(
            x for x in [book["author"], book["genre"], stars] if x
        )
        st.caption(meta)

        if book["pages"] > 0:
            pct = min(book["pages_read"] / book["pages"], 1.0)
            st.progress(pct, text=f"{book['pages_read']} / {book['pages']} pages")

        with st.expander("Update / notes"):
            with st.form(f"edit_{book['id']}"):
                c1, c2, c3 = st.columns(3)

                status = c1.selectbox(
                    "Status", STATUSES, index=STATUSES.index(book["status"])
                )
                pages_read = c2.number_input(
                    "Pages read",
                    min_value=0,
                    max_value=book["pages"] if book["pages"] > 0 else None,
                    value=book["pages_read"],
                )
                rating = c3.slider("Rating (0 = none)", 0, 5, book["rating"])
                notes = st.text_area("Notes", value=book["notes"])

                save_col, delete_col = st.columns(2)
                saved = save_col.form_submit_button(
                    "Save", use_container_width=True
                )
                deleted = delete_col.form_submit_button(
                    "Delete book", use_container_width=True
                )

                if saved:
                    update_book(book, status, pages_read, rating, notes)
                    st.rerun()
                if deleted:
                    delete_book(book["id"])
                    st.rerun()


def library_tab():
    books = st.session_state.books

    if not books:
        st.info("Your library is empty. Add your first book in the next tab.")
        return

    f1, f2, f3 = st.columns([2, 2, 1])
    query = f1.text_input("Search title, author, or genre")
    statuses = f2.multiselect("Status", STATUSES, default=STATUSES)
    sort_by = f3.selectbox("Sort by", ["Recently added", "Title", "Rating"])

    q = query.lower().strip()
    shown = [
        b for b in books
        if b["status"] in statuses
        and (q in f"{b['title']} {b['author']} {b['genre']}".lower())
    ]

    if sort_by == "Title":
        shown.sort(key=lambda b: b["title"].lower())
    elif sort_by == "Rating":
        shown.sort(key=lambda b: b["rating"], reverse=True)
    else:
        shown.reverse()

    st.caption(f"Showing {len(shown)} of {len(books)} books")

    for i in range(0, len(shown), 2):
        cols = st.columns(2)
        for col, book in zip(cols, shown[i:i + 2]):
            with col:
                book_card(book)


def stats_tab():
    books = st.session_state.books

    if not books:
        st.info("Add some books to see your stats.")
        return

    df = pd.DataFrame(books)
    finished = df[df["status"] == "Finished"]
    rated = df[df["rating"] > 0]

    m1, m2, m3, m4 = st.columns(4)
    m1.metric("Total books", len(df))
    m2.metric("Finished", len(finished))
    m3.metric("Pages read", int(df["pages_read"].sum()))
    m4.metric(
        "Average rating",
        f"{rated['rating'].mean():.1f} ⭐" if len(rated) else "–",
    )

    st.divider()

    left, right = st.columns(2)

    with left:
        st.subheader("By status")
        st.bar_chart(df["status"].value_counts().reindex(STATUSES, fill_value=0))

    with right:
        st.subheader("Finished per month")
        if len(finished):
            months = (
                pd.to_datetime(finished["finished_on"])
                .dt.to_period("M")
                .astype(str)
                .value_counts()
                .sort_index()
            )
            st.bar_chart(months)
        else:
            st.caption("Nothing finished yet.")

    st.divider()
    st.download_button(
        "Download library as CSV",
        df.to_csv(index=False).encode("utf-8"),
        file_name="my_books.csv",
        mime="text/csv",
    )


# -----------------------------------
# 4. PAGE
# -----------------------------------

st.title("📚 Book Tracker")

tab_library, tab_add, tab_stats = st.tabs(["Library", "Add book", "Stats"])

with tab_library:
    library_tab()

with tab_add:
    add_book_tab()

with tab_stats:
    stats_tab()