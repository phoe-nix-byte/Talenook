import streamlit as st

from services import db
from components.common import cover


def rec_card(book):
    """A recommended book with a one-click add."""

    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or "Unknown author")
            st.caption(f"Similar to: {book['reason']}")

            if st.button("＋ Want to read", key=f"rec_add_{book['olid']}"):
                db.add_book(book, "Want to read")
                st.session_state["flash"] = (
                    f"Added “{book['title']}” to Want to read"
                )
                st.rerun()