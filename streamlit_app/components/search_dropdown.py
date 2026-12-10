import html
import streamlit as st

from services.i18n import t

def search_dropdown(results, owned, name, on_pick, extra_args=(),
                    action="", owned_clickable=True, right_label=None):
    """Search results as a dropdown list under a search bar."""
    with st.container(key=f"dropdown_{name}"):
        for n, book in enumerate(results):
            is_owned = book["olid"] in owned
            with st.container(key=f"ddrow_{name}_{n}"):
                if owned_clickable or not is_owned:
                    st.button(" ", key=f"ddpick_{name}_{n}",
                              on_click=on_pick, args=(book, *extra_args))

                c1, c2, c3 = st.columns([1, 8, 3], vertical_alignment="center")
                with c1:
                    if book["cover_url"]:
                        st.image(book["cover_url"], width=40)
                    else:
                        st.markdown('<div class="dd-nocover">📘</div>',
                                    unsafe_allow_html=True)
                with c2:
                    year = f' · {book["year"]}' if book.get("year") else ""
                    st.markdown(
                        f'<div class="dd-title">{html.escape(book["title"])}</div>'
                        f'<div class="dd-author">'
                        f'{html.escape(book["author"] or t("Unknown author"))}{year}</div>',
                        unsafe_allow_html=True,
                    )
                with c3:
                    if right_label:
                        label = right_label(book)
                    else:
                        label = t("✓ On your shelf") if is_owned else action
                    
                    if label:
                        st.markdown(f'<div class="dd-action">{label}</div>',
                                    unsafe_allow_html=True)
                
                