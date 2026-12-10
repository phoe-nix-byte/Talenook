
import streamlit as st

from services import db
from services.i18n import t

from components.common import cover, stars
from components.star_input import star_input
from components.book_page import open_book


def book_card(book):
    """Display a book on the user's bookshelf."""

    with st.container(border=True, key=f"bookcard_{book['id']}"):
        # Cover + title area: clicking anywhere on it opens the book page
        head = st.container(key=f"bookhead_{book['id']}")
        head.button(" ", key=f"bookbtn_{book['id']}", on_click=open_book, args=(book,))
        c1, c2 = head.columns([1, 3])

        with c1:
            cover(book["cover_url"])

        with c2:
            st.markdown(f"**{book['title']}**")
            st.caption(book["author"] or t("Unknown author"))

            # -----------------------------------
            # READING STATUS
            # -----------------------------------

            if book["status"] == "Reading":

                total_pages = book["pages"] or 0

                current_page = (
                    min(book["pages_read"], total_pages)
                    if total_pages else 0
                )

                if total_pages > 0:

                    progress = round(
                        (current_page / total_pages) * 100
                    )

                    st.progress(progress / 100)

                    st.caption(
                        t("📖 {cur} / {total} pages · {pct}% complete",
                          cur=current_page, total=total_pages, pct=progress)
                    )

                    st.caption(
                        t("{n} pages remaining", n=total_pages - current_page)
                    )

                    # UPDATE READING PROGRESS
                    with st.form(f"progress_{book['id']}"):

                        new_page = st.number_input(
                            t("Currently on page"),
                            min_value=0,
                            max_value=total_pages,
                            value=current_page,
                            step=1,
                        )

                        update = st.form_submit_button(
                            t("Update progress"),
                            # use_container_width=True,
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

                            st.toast(t("Reading progress updated! 📚"))
                            st.rerun()

                else:
                    st.info(
                        t("Add the total page count to track your progress.")
                    )

            # -----------------------------------
            # FINISHED BOOK
            # -----------------------------------

            elif book["status"] == "Read":

                st.markdown(
                    stars(book["rating"]),
                    unsafe_allow_html=True,
                )

                if book["finished_on"]:
                    st.caption(t("Finished {date}", date=book["finished_on"]))

            # -----------------------------------
            # WANT TO READ
            # -----------------------------------

            elif book["pages"]:
                st.caption(t("{n} pages", n=book["pages"]))

                # -----------------------------------
        # EDIT BOOK DETAILS
        # -----------------------------------

        expander_key = f"expander_open_{book['id']}"

        if expander_key not in st.session_state:
            st.session_state[expander_key] = False

        # Toggle editor visibility
        def toggle_editor(key):
            st.session_state[key] = not st.session_state.get(key, False)

        st.button(
            t("Close update / rate / notes")
            if st.session_state[expander_key]
            else t("Update / rate / notes"),
            key=f"toggle_editor_{book['id']}",
            on_click=toggle_editor,
            args=(expander_key,),
            # use_container_width=True,
        )

        if st.session_state[expander_key]:

            with st.container(border=True):

                rating_key = f"rating_{book['id']}"
                widget_key = f"rating_widget_{book['id']}"

                # INITIALIZE RATING
                if rating_key not in st.session_state:
                    st.session_state[rating_key] = float(
                        book["rating"] or 0
                    )

                # STAR RATING
                st.caption(t("Your rating"))
                picked = star_input(
                    st.session_state[rating_key], key=widget_key, size=26, align="left"
                )
                if picked is not None:
                    st.session_state[rating_key] = float(picked)
                    st.rerun()

                # OTHER BOOK DETAILS
                with st.form(f"book_edit_form_{book['id']}"):

                    status = st.selectbox(
                        t("Shelf"),
                        db.STATUSES,
                        format_func=t,
                        index=db.STATUSES.index(book["status"]),
                    )

                    st.caption(
                        t("Total pages: {n}", n=book["pages"] or t("Unavailable"))
                    )

                    notes = st.text_area(
                        t("Notes"),
                        value=book["notes"] or "",
                    )

                    save, remove = st.columns(2)

                    # SAVE
                    if save.form_submit_button(
                        t("Save"),
                        use_container_width=True,
                    ):

                        db.update_book(
                            book["id"],
                            status,
                            book["pages"],
                            book["pages_read"],
                            st.session_state[rating_key],
                            notes,
                        )

                        # CLOSE EDITOR IMMEDIATELY
                        st.session_state[expander_key] = False

                        st.toast(t("Book updated!"))
                        st.rerun()

                    # REMOVE
                    if remove.form_submit_button(
                        t("Remove"),
                        use_container_width=True,
                    ):

                        db.delete_book(book["id"])

                        st.session_state.pop(rating_key, None)
                        st.session_state.pop(widget_key, None)
                        st.session_state.pop(expander_key, None)

                        st.rerun()