import streamlit as st

from services import db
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
            st.caption(book["author"] or "Unknown author")

            meta = " · ".join(
                x for x in [
                    str(book["year"]) if book["year"] else "",
                    f"{book['pages']} pages" if book["pages"] else "",
                ]
                if x
            )

            if meta:
                st.caption(meta)

            if owned:
                st.caption("✓ Already on your shelf")

            if st.button(
                "View preview",
                key=f"preview_{book['olid']}",
                use_container_width=True,
            ):
                st.session_state["selected_book"] = book
                st.rerun()


def book_preview(book, owned):
    """Display detailed information about the selected book."""

    st.divider()
    st.subheader("Book Preview")

    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"### {book['title']}")
            st.write(f"**Author:** {book['author'] or 'Unknown author'}")

            if book["year"]:
                st.write(f"**First published:** {book['year']}")

            if book["pages"]:
                st.write(f"**Pages:** {book['pages']}")

            st.write(f"**Open Library ID:** {book['olid']}")

        st.divider()

        if owned:
            # st.success("This book is already on your bookshelf.")
            st.success("Success!")

        else:
            st.markdown("**Add this book to:**")

            cols = st.columns(3)

            for col, status in zip(cols, db.STATUSES):
                with col:
                    if st.button(
                        f"{ICONS[status]} {status}",
                        key=f"preview_add_{book['olid']}_{status}",
                        use_container_width=True,
                    ):
                        db.add_book(book, status)
                        st.session_state["flash"] = (
                            f"Added “{book['title']}” to {status}"
                        )
                        st.rerun()