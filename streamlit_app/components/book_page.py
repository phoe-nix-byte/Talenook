import streamlit as st

from components.common import cover, stars
from services.book_details import get_description
from services.ratings import public_rating


def open_book(book):
    """Button callback: show this book's page."""
    st.session_state["open_book"] = dict(book)


def close_book():
    st.session_state["open_book"] = None


def book_page(book):
    """Book introduction: title, author, public rating, description."""
    st.button("← Back", key="book_page_back", on_click=close_book)

    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"## {book['title']}")
            st.markdown(f"**{book['author'] or 'Unknown author'}**")

            meta = " · ".join(
                x for x in [
                    str(book["year"]) if book.get("year") else "",
                    f"{book['pages']} pages" if book.get("pages") else "",
                ]
                if x
            )
            if meta:
                st.caption(meta)

            with st.spinner("Loading ratings..."):
                rating = public_rating(book["olid"], book["title"], book["author"])
            if rating:
                st.markdown(
                    f"{stars(rating['average'])} **{rating['average']:.1f}** "
                    f'<span class="meta">· {rating["count"]:,} '
                    f'rating{"s" if rating["count"] != 1 else ""} '
                    f"on {rating['source']}</span>",
                    unsafe_allow_html=True,
                )
            else:
                st.caption("No public ratings yet.")

            if book.get("rating"):
                st.markdown(
                    f'<span class="meta">Your rating:</span> {stars(book["rating"])}',
                    unsafe_allow_html=True,
                )

        st.markdown("#### About this book")
        with st.spinner("Loading description..."):
            description = get_description(book)
        if description:
            st.markdown(description.replace("$", "\\$"))
        else:
            st.caption("No description available for this book.")
