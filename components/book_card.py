
import streamlit as st

from services import db
from components.common import cover, stars
from star_ratings import star_ratings


def book_card(book):
    """Display a book on the user's bookshelf."""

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
                        f"📖 {current_page} / {total_pages} pages · "
                        f"{progress}% complete"
                    )

                    st.caption(
                        f"{total_pages - current_page} pages remaining"
                    )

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
                    st.info(
                        "Add the total page count to track your progress."
                    )

            # FINISHED BOOK
            elif book["status"] == "Read":
                st.markdown(
                    stars(book["rating"]),
                    unsafe_allow_html=True,
                )

                if book["finished_on"]:
                    st.caption(f"Finished {book['finished_on']}")

            # WANT TO READ
            elif book["pages"]:
                st.caption(f"{book['pages']} pages")

        # EDIT BOOK DETAILS
        with st.expander("Update / rate / notes"):
            with st.form(f"edit_{book['id']}"):

                status = st.selectbox(
                    "Shelf",
                    db.STATUSES,
                    index=db.STATUSES.index(book["status"]),
                )

                rating = star_ratings(
                    # label="Your rating",
                    # maxValue=5,
                    defaultValue=float(book["rating"]),
                    key=f"rating_{book['id']}",
                    size=24,
                )

                st.caption(
                    f"Total pages: {book['pages'] or 'Unavailable'}"
                )

                notes = st.text_area(
                    "Notes",
                    value=book["notes"] or "",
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
