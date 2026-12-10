import streamlit as st

from services import db
from services.book_details import get_description
from services.i18n import t

from components.common import cover


ICONS = {
    "Want to read": "🔖",
    "Reading": "📖",
    "Read": "✅",
}


def result_card(book, owned):
    """Display a search result with a preview option."""

    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or t("Unknown author"))

            meta = " · ".join(
                x for x in [
                    str(book["year"]) if book["year"] else "",
                    t("{n} pages", n=book["pages"]) if book["pages"] else "",
                ]
                if x
            )

            if meta:
                st.caption(meta)

            if owned:
                st.caption(t("✓ Already on your shelf"))

            if st.button(
                t("View preview"),
                key=f"preview_{book['olid']}",
                use_container_width=True,
            ):
                st.session_state["selected_book"] = book
                st.rerun()


def book_preview(book, owned):
    """Display detailed information about the selected book."""

    st.divider()
    st.subheader(t("Book Preview"))

    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"### {book['title']}")
            st.write(f"**{t('Author')}:** {book['author'] or t('Unknown author')}")

            if book["year"]:
                st.write(f"**{t('First published')}:** {book['year']}")

            if book["pages"]:
                st.write(f"**{t('Pages')}:** {book['pages']}")

            source = "Google Books" if book["olid"].startswith("gb:") else "Open Library"
            st.write(f"**{t('Source')}:** {source}")

        st.markdown(f"**{t('About this book')}**")
        with st.spinner(t("Loading description...")):
            description = get_description(book)
        if description:
            st.markdown(description.replace("$", "\\$"))
        else:
            st.caption(t("No description available for this book."))

        st.divider()

        if owned:
            # st.success("This book is already on your bookshelf.")
            st.success(t("Already on your shelf."))

        else:
            st.markdown(f"**{t('Add this book to:')}**")

            cols = st.columns(3)

            for col, status in zip(cols, db.STATUSES):
                with col:
                    if st.button(
                        f"{ICONS[status]} {t(status)}",
                        key=f"preview_add_{book['olid']}_{status}",
                        use_container_width=True,
                    ):
                        db.add_book(book, status)
                        st.session_state["flash"] = t(
                            "Added “{title}” to {shelf}",
                            title=book["title"],
                            shelf=t(status),
                        )
                        st.rerun()