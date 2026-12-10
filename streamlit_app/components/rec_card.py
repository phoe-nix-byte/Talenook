import streamlit as st

from services import db
from components.common import cover
from services.i18n import t


def rec_card(book):
    """A recommended book with its predicted rating and a one-click add."""

    with st.container(border=True):
        c1, c2 = st.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or t("Unknown author"))

            if book.get("predicted") is not None:
                st.markdown(t("You'd rate it: **★ {stars:.1f}**", stars=book["predicted"]))
            st.caption(t("Similar to: {title}", title=book["reason"]))

            if st.button(f"＋ {t('Want to read')}", key=f"rec_add_{book['olid']}"):
                db.add_book(book, "Want to read")
                st.session_state["flash"] = (
                    t("Added “{title}” to {shelf}", title=book["title"], shelf=t("Want to read"))
                )
                st.rerun()
